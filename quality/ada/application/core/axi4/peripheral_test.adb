-- Copyright (c) 2020-2024 by the author(s)                                      --
--                                                                               --
-- Permission is hereby granted, free of charge, to any person obtaining a copy  --
-- of this software and associated documentation files (the "Software"), to deal --
-- in the Software without restriction, including without limitation the rights  --
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     --
-- copies of the Software, and to permit persons to whom the Software is         --
-- furnished to do so, subject to the following conditions:                      --
--                                                                               --
-- The above copyright notice and this permission notice shall be included in    --
-- all copies or substantial portions of the Software.                           --
--                                                                               --
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    --
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      --
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   --
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        --
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, --
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     --
-- THE SOFTWARE.                                                                 --
--                                                                               --
-- ============================================================================= --
-- Author(s):                                                                    --
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           --
--                                                                               --

with Ada.Text_IO;
with Peripheral_Design; use Peripheral_Design;

procedure Peripheral_Test is
   use type Word;

   Base : constant Word := 16#180#;
   Device : Model;
   Reply : Bus_Output;
   Peer : Core_Output;
   Cycles : Natural := 0;

   procedure Require (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Require;

   --  A finite cycle budget makes deadlocked handshakes fail the test.
   procedure Step (Signals : Bus_Input) is
   begin
      Cycles := Cycles + 1;
      Require (Cycles <= 4096, "cycle budget exceeded");
      Tick (Device, Signals, Reply, Peer);
   end Step;

   procedure Reset_Bus is
   begin
      Step ((Aresetn => False, others => <>));
   end Reset_Bus;

   --  Drive a complete transaction through this protocol's public tick API.
   procedure Exchange
     (Offset : Word; Writing : Boolean; Data, Strobe : Word; Result : out Word)
   is
      Address : constant Word := Base + Offset;
      Signals : Bus_Input;
   begin

      if Writing then
         --  Supply W before AW to exercise the independent channel buffers.
         Signals := (Wvalid => True, Wdata => Data, Wstrb => Strobe, others => <>);
         Step (Signals);
         Require (Reply.Wready, "AXI write data accepted");
         Signals := (Awvalid => True, Awaddr => Address, others => <>);
         Step (Signals);
         Require (Reply.Awready, "AXI write address accepted");
         Step ((Bready => True, others => <>));
         Require (Reply.Bvalid and Reply.Bresp = 0, "AXI write response");
         Result := 0;
      else
         Step ((Arvalid => True, Araddr => Address, others => <>));
         Require (Reply.Arready, "AXI read address accepted");
         Step ((Rready => True, others => <>));
         Require (Reply.Rvalid and Reply.Rlast and Reply.Rresp = 0, "AXI read response");
         Result := Reply.Rdata;
      end if;
   end Exchange;

   procedure Write_Word (Offset, Data : Word; Strobe : Word := 15) is
      Ignored : Word;
   begin
      Exchange (Offset, True, Data, Strobe, Ignored);
   end Write_Word;

   procedure Verify_Read (Offset, Expected : Word) is
      Data : Word;
   begin
      Exchange (Offset, False, 0, 15, Data);
      Require (Data = Expected, "unexpected value at offset" & Word'Image (Offset) &
        ": expected" & Word'Image (Expected) & ", observed" & Word'Image (Data));
   end Verify_Read;

begin
   Initialize (Device, (Base_Address => Base, others => <>));
   Reset_Bus;

   Verify_Read (Reg_Node_Info, 16#0002_0200#);
   Write_Word (96 + Reg_IRQ_Enable, 1);
   Write_Word (Reg_TX_Data, 16#C0DE_0123#);
   Write_Word (Reg_TX_Destination, 3);
   Write_Word (Reg_Command, 1);
   for Cycle in 1 .. 6 loop
      Step ((others => <>));
   end loop;
   Require (Peer.IRQ, "packet arrived at the enabled tile");
   Verify_Read (96 + Reg_RX_Source, 0);
   Verify_Read (96 + Reg_RX_Data, 16#C0DE_0123#);
   Verify_Read (96 + Reg_Status, 1);
   Require (not Peer.IRQ, "mailbox read deasserts interrupt");
   Ada.Text_IO.Put_Line ("NoC AXI4 tests passed");
end Peripheral_Test;
