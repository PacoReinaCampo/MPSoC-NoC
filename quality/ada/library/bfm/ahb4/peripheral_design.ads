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
      Wait_States : Natural := 0;

   end record;

   type Bus_Input is record
      Hsel, Hwrite, Hmastlock : Boolean := False;
      Hready, Hresetn : Boolean := True;
      Haddr, Hwdata : Word := 0;
      Htrans, Hburst, Hprot : Natural := 0;
      Hsize : Natural := 2;
   end record;

   type Bus_Output is record
      Hreadyout : Boolean := True;
      Hresp : Boolean := False;
      Hrdata : Word := 0;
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

   type Port_State is record
      Saved : Bus_Input;
      Pending, Error_Phase : Boolean := False;
      Delay_Left : Natural := 0;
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
