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

with Interfaces;

package Peripheral_Design is
   subtype Word is Interfaces.Unsigned_32;
   use type Word;

   Reg_TX_Data : constant Word := 0;
   Reg_TX_Destination : constant Word := 4;
   Reg_Command : constant Word := 8;
   Reg_RX_Data : constant Word := 12;
   Reg_RX_Source : constant Word := 16;
   Reg_Status : constant Word := 20;
   Reg_IRQ_Enable : constant Word := 24;
   Reg_Node_Info : constant Word := 28;

   Decode_Error : exception;
   Access_Error : exception;

   type Configuration is record
      Base_Address : Word := 0;
      Id_Width : Positive range 1 .. 16 := 4;

      Mesh_X, Mesh_Y : Positive range 1 .. 16 := 2;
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

   type Core_Output is record
      IRQ : Boolean := False;
   end record;

   type Model is private;

   --  Configure a fresh device and validate the address window.
   procedure Initialize (Device : in out Model; Config : Configuration := (others => <>));

   --  Return sampled bus and peripheral outputs, then advance one clock edge.
   procedure Tick
     (Device  : in out Model;
      Signals : Bus_Input;
      Reply   : out Bus_Output;
      Outputs : out Core_Output);

private
   subtype Tile_Index is Natural range 0 .. 255;
   type Direction is (Local, East, West, North, South);
   type Packet is record
      Valid : Boolean := False;
      Source, Destination : Tile_Index := 0;
      Data : Word := 0;
   end record;
   type Router_Inputs is array (Direction) of Packet;
   type Tile_State is record
      Inputs : Router_Inputs;
      Inbox : Packet;
      Staged_Data, RX_High : Word := 0;
      Staged_Destination : Tile_Index := 0;
      IRQ_Enabled : Boolean := False;
      First_Grant : Direction := Local;
   end record;
   type Tile_Array is array (Tile_Index) of Tile_State;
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
      Tiles : Tile_Array;
   end record;

   type Model is record
      Config : Configuration;
      Window : Interfaces.Unsigned_64 := 0;
      Port : Port_State;
      Core : Core_State;
   end record;
end Peripheral_Design;
