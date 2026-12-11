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

with Interfaces;
with Ada.Unchecked_Conversion;

package Peripheral_Design is
   subtype Word is Interfaces.Unsigned_32;
   use type Word;

   Reg_Operand_A : constant Word := 0;
   Reg_Operand_B : constant Word := 4;
   Reg_Command : constant Word := 8;
   Reg_Result : constant Word := 12;

   Decode_Error : exception;
   Access_Error : exception;

   type Configuration is record
      Base_Address : Word := 0;
      Id_Width : Positive range 1 .. 16 := 4;

   end record;

   type Bus_Input is record
      Aresetn : Boolean := True;
      Awvalid, Awlock, Wvalid, Bready, Arvalid, Arlock, Rready : Boolean := False;
      Wlast : Boolean := True;
      Awaddr, Araddr, Wdata : Word := 0;
      Wstrb : Word := 15;
      Awlen, Arlen, Awid, Arid : Natural := 0;
      Awsize, Arsize : Natural := 2;
      Awburst, Arburst : Natural := 1;
   end record;

   type Bus_Output is record
      Awready, Wready, Arready, Bvalid, Rvalid, Rlast : Boolean := False;
      Bid, Rid, Bresp, Rresp : Natural := 0;
      Rdata : Word := 0;
   end record;

   type Model is private;

   --  Configure a fresh device and validate the address window.
   procedure Initialize (Device : in out Model; Config : Configuration := (others => <>));

   --  Return sampled bus and peripheral outputs, then advance one clock edge.
   procedure Tick
     (Device : in out Model;
      Signals : Bus_Input;
      Reply : out Bus_Output);

   --  Drive a bounded, single-word bus transaction using the supplied clock.
   --  Clock must sample the target response and advance one rising edge.
   procedure Transfer
     (Clock : not null access procedure (Signals : Bus_Input; Reply : out Bus_Output);
      Address : Word; Writing : Boolean; Data, Byte_Enable : Word; Result : out Word;
      Timeout : Positive := 64);

   --  The scalar reference uses the native 32-bit Float representation on the bus.
   function Encode is new Ada.Unchecked_Conversion (Float, Word);
   function Decode_Result is new Ada.Unchecked_Conversion (Word, Float);

   --  Add the operands.
   procedure Peripheral_Scalar_Adder
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float);

   --  Subtract the second operand from the first.
   procedure Peripheral_Scalar_Substractor
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float);

   --  Multiply the operands.
   procedure Peripheral_Scalar_Multiplier
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float);

   --  Divide the first operand by the second.
   procedure Peripheral_Scalar_Divider
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float);

private

   type Burst_State is record
      Active, Valid : Boolean := False;
      Start : Word := 0;
      Count : Positive := 1;
      Index, Size, Kind, Id, Response : Natural := 0;
   end record;

   type Port_State is record
      AW, AR : Burst_State;
      W_Full, Wlast : Boolean := False;
      Wdata, Wstrb : Word := 0;
      Response : Bus_Output;
   end record;

   type Core_State is record
      Operand_A, Operand_B, Result : Word := 0;
   end record;

   type Model is record
      Config : Configuration;
      Window : Interfaces.Unsigned_64 := 0;
      Port : Port_State;
      Core : Core_State;
   end record;
end Peripheral_Design;
