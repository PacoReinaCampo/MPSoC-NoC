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

with Interfaces; use Interfaces;

package body Peripheral_Design is
   subtype Wide is Unsigned_64;

   --  Translate a byte address to its aligned register or RAM word offset.
   function Decode (Device : Model; Address : Word) return Word is
      Offset : Word;
   begin
      if Address < Device.Config.Base_Address or else
        Wide (Address - Device.Config.Base_Address) >= Device.Window
      then
         raise Decode_Error;
      end if;
      Offset := (Address - Device.Config.Base_Address) and not 3;

      return Offset;
   end Decode;

   --  Compute the lane enables for naturally aligned byte, halfword, or word access.
   function Transfer_Lanes (Address : Word; Size : Natural) return Word is
   begin
      if Size > 2 or else Address mod (2 ** Size) /= 0 then
         raise Access_Error;
      end if;
      return Shift_Left (2 ** (2 ** Size) - 1, Natural (Address and 3));
   end Transfer_Lanes;

   function Byte_Mask (Lanes : Word) return Word is
      Mask : Word := 0;
   begin
      if Lanes > 15 then
         raise Access_Error;
      end if;
      for Lane in 0 .. 3 loop
         if (Lanes and Shift_Left (1, Lane)) /= 0 then
            Mask := Mask or Shift_Left (255, 8 * Lane);
         end if;
      end loop;
      return Mask;
   end Byte_Mask;

   function Merge (Old_Value, Data, Mask : Word) return Word is
     ((Old_Value and not Mask) or (Data and Mask));

   procedure Reset_Core (Device : in out Model) is
   begin
      Device.Core := (others => <>);
   end Reset_Core;

   procedure Initialize (Device : in out Model; Config : Configuration := (others => <>))
   is
      Window : constant Wide := 16;
   begin
      if Config.Base_Address mod 4 /= 0 or Wide (Config.Base_Address) + Window > 2 ** 32 then
         raise Constraint_Error with "invalid peripheral address window";
      end if;

      Device := (Config => Config, Window => Window, others => <>);
      Device.Port := (others => <>);
      Reset_Core (Device);
   end Initialize;

   function Read_Register
     (Device : in out Model; Offset, Lanes : Word; Commit : Boolean) return Word
   is
      pragma Unreferenced (Lanes);
      pragma Unreferenced (Commit);

   begin
      case Offset is
         when Reg_Operand_A => return Device.Core.Operand_A;
         when Reg_Operand_B => return Device.Core.Operand_B;
         when Reg_Command   => return 0;
         when Reg_Result    => return Device.Core.Result;
         when others       => raise Decode_Error;
      end case;
   end Read_Register;

   procedure Write_Register (Device : in out Model; Offset, Data, Mask : Word) is

      Result : Float;
      A : constant Float := Decode_Result (Device.Core.Operand_A);
      B : constant Float := Decode_Result (Device.Core.Operand_B);
   begin
      --  Command values 1 through 4 select add, subtract, multiply, and divide.
      case Offset is
         when Reg_Operand_A =>
            Device.Core.Operand_A := Merge (Device.Core.Operand_A, Data, Mask);
         when Reg_Operand_B =>
            Device.Core.Operand_B := Merge (Device.Core.Operand_B, Data, Mask);
         when Reg_Command =>
            case Data and Mask is
               when 0 =>
                  return;
               when 1 =>
                  Peripheral_Scalar_Adder (A, B, Result);
               when 2 =>
                  Peripheral_Scalar_Substractor (A, B, Result);
               when 3 =>
                  Peripheral_Scalar_Multiplier (A, B, Result);
               when 4 =>
                  Peripheral_Scalar_Divider (A, B, Result);
               when others =>
                  raise Access_Error;
            end case;
            Device.Core.Result := Encode (Result);
         when Reg_Result =>
            raise Access_Error;
         when others =>
            raise Decode_Error;
      end case;
   exception
      when Constraint_Error =>
         raise Access_Error;
   end Write_Register;

   function Access_Read
     (Device : in out Model; Address, Lanes : Word; Commit : Boolean := True) return Word
   is
      Offset : constant Word := Decode (Device, Address);
   begin
      if Lanes = 0 then
         return 0;
      end if;
      return Read_Register (Device, Offset, Lanes, Commit) and Byte_Mask (Lanes);
   end Access_Read;

   procedure Access_Write
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Address, Data, Lanes : Word; Commit : Boolean := True)
   is
      pragma Unreferenced (Port_State);
      Offset : constant Word := Decode (Device, Address);
      Mask : constant Word := Byte_Mask (Lanes);
   begin
      if Mask /= 0 then
         if Commit then
            Write_Register (Device, Offset, Data, Mask);
         end if;
      end if;
   end Access_Write;

   procedure Tick_Bus
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Signals : Bus_Input; Reply : out Bus_Output)
   is
      Address, Lanes : Word;

   begin
      Reply := (others => <>);
      --  The saved address phase uses HWDATA from the current data phase.
      if Port_State.Pending then
         if Port_State.Error_Phase then
            Reply.Hresp := True;
         elsif Port_State.Delay_Left > 0 then
            Port_State.Delay_Left := Port_State.Delay_Left - 1;
            Reply.Hreadyout := False;
         else
            begin
               Address := Port_State.Saved.Haddr;
               Lanes := Transfer_Lanes (Address, Port_State.Saved.Hsize);
               if Port_State.Saved.Hwrite then
                  Access_Write (Device, Port_State, Address, Signals.Hwdata, Lanes,
                                Commit => Signals.Hready);
               else
                  Reply.Hrdata :=
                    Access_Read (Device, Address, Lanes, Commit => Signals.Hready);
               end if;
            exception
               when Decode_Error | Access_Error =>
                  Reply.Hresp := True;
                  Reply.Hreadyout := False;
                  Port_State.Error_Phase := True;
            end;
         end if;
      end if;

      --  A completed data phase may accept the next address on the same edge.
      if Reply.Hreadyout and Signals.Hready then
         Port_State.Pending := Signals.Hsel and Signals.Htrans in 2 .. 3;
         Port_State.Error_Phase := False;
         Port_State.Saved := Signals;
         Port_State.Delay_Left := Device.Config.Wait_States;
      end if;
   end Tick_Bus;

   procedure Tick
     (Device : in out Model;
      Signals : Bus_Input;
      Reply : out Bus_Output)
   is
      Port_Copy : Port_State := Device.Port;
   begin
      if not Signals.Hresetn then
         Device.Port := (others => <>);
         Reset_Core (Device);
         Reply := (others => <>);

         return;
      end if;

      Tick_Bus (Device, Port_Copy, Signals, Reply);
      Device.Port := Port_Copy;

   end Tick;

   procedure Peripheral_Scalar_Adder
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float)
   is
   begin
      Data_Out := Data_A_In + Data_B_In;
   end Peripheral_Scalar_Adder;

   procedure Peripheral_Scalar_Substractor
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float)
   is
   begin
      Data_Out := Data_A_In - Data_B_In;
   end Peripheral_Scalar_Substractor;

   procedure Peripheral_Scalar_Multiplier
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float)
   is
   begin
      Data_Out := Data_A_In * Data_B_In;
   end Peripheral_Scalar_Multiplier;

   procedure Peripheral_Scalar_Divider
     (Data_A_In : Float;
      Data_B_In : Float;
      Data_Out  : out Float)
   is
   begin
      if Data_B_In = 0.0 then
         raise Constraint_Error with "division by zero";
      end if;
      Data_Out := Data_A_In / Data_B_In;
   end Peripheral_Scalar_Divider;

   procedure Transfer
     (Clock : not null access procedure (Signals : Bus_Input; Reply : out Bus_Output);
      Address : Word; Writing : Boolean; Data, Byte_Enable : Word; Result : out Word;
      Timeout : Positive := 64)
   is
      Signals : Bus_Input;
      Reply : Bus_Output;
      Cycles : Natural := 0;

      --  Bound every transaction, including a target that never responds.
      procedure Step (Signals : Bus_Input) is
      begin
         if Cycles = Timeout then
            raise Access_Error with "bus transfer timed out";
         end if;
         Cycles := Cycles + 1;
         Clock (Signals, Reply);
      end Step;
   begin
      if Address mod 4 /= 0 or Byte_Enable > 15 or Byte_Enable /= 15 then
         raise Access_Error with "unsupported word access";
      end if;

      Signals.Hsel := True;
      Signals.Htrans := 2;
      Signals.Haddr := Address;
      Signals.Hwrite := Writing;
      Signals.Hwdata := Data;
      Signals.Hsize := 2;
      loop
         Step (Signals);
         exit when Reply.Hreadyout;
      end loop;
      Signals.Hsel := False;
      Signals.Htrans := 0;
      loop
         Step (Signals);
         exit when Reply.Hreadyout;
      end loop;
      if Reply.Hresp then
            raise Access_Error;
         end if;
      Result := Reply.Hrdata;
   end Transfer;
end Peripheral_Design;
