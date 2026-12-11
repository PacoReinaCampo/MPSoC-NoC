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

with Ada.Text_IO;
with Peripheral_Design; use Peripheral_Design;

procedure Peripheral_Test is
   use type Word;

   Base : constant Word := 16#180#;
   Device : Model;
   Reply : Bus_Output;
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
      Tick (Device, Signals, Reply);
   end Step;

   procedure Reset_Bus is
   begin
      Step ((Presetn => False, others => <>));
   end Reset_Bus;

   procedure Clock (Signals : Bus_Input; Reply : out Bus_Output) is
   begin
      Tick (Device, Signals, Reply);
   end Clock;

   procedure Exchange
     (Offset : Word; Writing : Boolean; Data, Strobe : Word; Result : out Word)
   is
   begin
      Transfer (Clock'Access, Base + Offset, Writing, Data, Strobe, Result);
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

   Write_Word (Reg_Operand_A, Encode (-3.5));
   Write_Word (Reg_Operand_B, Encode (2.0));
   Write_Word (Reg_Command, 1);
   Verify_Read (Reg_Result, Encode (-1.5));
   Write_Word (Reg_Command, 2);
   Verify_Read (Reg_Result, Encode (-5.5));
   Write_Word (Reg_Command, 3);
   Verify_Read (Reg_Result, Encode (-7.0));
   Write_Word (Reg_Command, 4);
   Verify_Read (Reg_Result, Encode (-1.75));

   --  Reject a zero divisor through the original direct scalar API as well.
   declare
      Ignored : Float;
   begin
      Peripheral_Scalar_Divider (1.0, 0.0, Ignored);
      raise Program_Error with "zero divisor was accepted";
   exception
      when Constraint_Error =>
         null;
   end;
   Ada.Text_IO.Put_Line ("BFM APB4 tests passed");
end Peripheral_Test;
