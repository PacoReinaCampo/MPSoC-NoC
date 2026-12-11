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

   --  Use wider arithmetic to detect overflow before truncating an address.
   function Beat_Address (Burst : Burst_State; Index : Natural) return Wide is
      Step : constant Wide := 2 ** Burst.Size;
      Span : constant Wide := Wide (Burst.Count) * Step;
      First : constant Wide := Wide (Burst.Start);
      Boundary : constant Wide := First / Span * Span;
   begin
      case Burst.Kind is
         when 0 =>
            return First;
         when 2 =>
            return Boundary + (First - Boundary + Wide (Index) * Step) mod Span;
         when others =>
            return First + Wide (Index) * Step;
      end case;
   end Beat_Address;

   --  Reject invalid sizes, burst encodings, and 4 KiB crossings.
   function Start_Burst
     (Address : Word; Length, Size, Kind, Id, Id_Width : Natural;
      Locked : Boolean) return Burst_State
   is
      Result : Burst_State :=
        (Active => True, Start => Address, Count => Natural'Min (Length, 255) + 1,
         Size => Size, Kind => Kind, Id => Id, Response => 2, others => <>);
      Last : Wide;
   begin
      if Length > 255 or else Size > 2 or else Kind > 2 or else Locked
        or else Id >= 2 ** Id_Width
        or else Address mod (2 ** Size) /= 0
        or else (Kind = 0 and Result.Count > 16)
        or else (Kind = 2 and Result.Count not in 2 | 4 | 8 | 16)
      then
         return Result;
      end if;

      for Index in 0 .. Result.Count - 1 loop
         Last := Beat_Address (Result, Index) + (2 ** Size) - 1;
         if Last / 4096 /= Wide (Address) / 4096 then
            return Result;
         end if;
      end loop;
      Result.Valid := True;
      Result.Response := 0;
      return Result;
   end Start_Burst;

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
     (Device : in out Model; Address, Lanes : Word) return Word
   is
      Offset : constant Word := Decode (Device, Address);
   begin
      if Lanes = 0 then
         return 0;
      end if;
      return Read_Register (Device, Offset, Lanes, True) and Byte_Mask (Lanes);
   end Access_Read;

   procedure Access_Write
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Address, Data, Lanes : Word)
   is
      pragma Unreferenced (Port_State);
      Offset : constant Word := Decode (Device, Address);
      Mask : constant Word := Byte_Mask (Lanes);
   begin
      if Mask /= 0 then
         Write_Register (Device, Offset, Data, Mask);
      end if;
   end Access_Write;

   procedure Tick_Bus
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Signals : Bus_Input; Reply : out Bus_Output)
   is
      Address, Lanes : Word;
      Expected_Last : Boolean;
   begin
      --  Ready is sampled before any buffers are consumed or filled.
      Reply := Port_State.Response;
      if not Reply.Bvalid then
         Reply.Bid := 0;
         Reply.Bresp := 0;
      end if;
      if not Reply.Rvalid then
         Reply.Rid := 0;
         Reply.Rresp := 0;
         Reply.Rdata := 0;
         Reply.Rlast := False;
      end if;
      Reply.Awready := not (Port_State.AW.Active or Reply.Bvalid);
      Reply.Wready := not (Port_State.W_Full or Reply.Bvalid);
      Reply.Arready := not (Port_State.AR.Active or Reply.Rvalid);

      if Reply.Bvalid and Signals.Bready then
         Port_State.Response.Bvalid := False;
      end if;
      if Reply.Rvalid and Signals.Rready then
         Port_State.Response.Rvalid := False;
         if Reply.Rlast then
            Port_State.AR.Active := False;
         end if;
      end if;

      if Reply.Awready and Signals.Awvalid then
         Port_State.AW := Start_Burst
           (Signals.Awaddr, Signals.Awlen, Signals.Awsize, Signals.Awburst,
            Signals.Awid, Device.Config.Id_Width, Signals.Awlock);
      end if;
      if Reply.Wready and Signals.Wvalid then
         Port_State.W_Full := True;
         Port_State.Wdata := Signals.Wdata;
         Port_State.Wstrb := Signals.Wstrb;
         Port_State.Wlast := Signals.Wlast;
      end if;
      if Reply.Arready and Signals.Arvalid then
         Port_State.AR := Start_Burst
           (Signals.Araddr, Signals.Arlen, Signals.Arsize, Signals.Arburst,
            Signals.Arid, Device.Config.Id_Width, Signals.Arlock);
      end if;

      --  A W beat can arrive before AW. Retire it only once its address is known.
      if Port_State.AW.Active and Port_State.W_Full then
         Expected_Last := Port_State.AW.Index + 1 = Port_State.AW.Count;
         if Port_State.Wlast /= Expected_Last then
            Port_State.AW.Response := Natural'Max (2, Port_State.AW.Response);
         elsif Port_State.AW.Valid then
            begin
               Address := Word (Beat_Address (Port_State.AW, Port_State.AW.Index));
               Lanes := Transfer_Lanes (Address, Port_State.AW.Size);
               if (Port_State.Wstrb and not Lanes) /= 0 then
                  raise Access_Error;
               end if;
               Access_Write (Device, Port_State, Address,
                             Port_State.Wdata, Port_State.Wstrb);
            exception
               when Decode_Error =>
                  Port_State.AW.Response := 3;
               when Access_Error =>
                  Port_State.AW.Response := Natural'Max (2, Port_State.AW.Response);
            end;
         end if;
         Port_State.W_Full := False;
         Port_State.AW.Index := Port_State.AW.Index + 1;
         if Expected_Last or Port_State.Wlast then
            Port_State.Response.Bvalid := True;
            Port_State.Response.Bid := Port_State.AW.Id;
            Port_State.Response.Bresp := Port_State.AW.Response;
            Port_State.AW.Active := False;
         end if;
      elsif Port_State.AR.Active and not Port_State.Response.Rvalid then
         Port_State.Response.Rdata := 0;
         Port_State.Response.Rresp := Port_State.AR.Response;
         if Port_State.AR.Valid then
            begin
               Address := Word (Beat_Address (Port_State.AR, Port_State.AR.Index));
               Lanes := Transfer_Lanes (Address, Port_State.AR.Size);
               Port_State.Response.Rdata := Access_Read (Device, Address, Lanes);
            exception
               when Decode_Error =>
                  Port_State.Response.Rresp := 3;
               when Access_Error =>
                  Port_State.Response.Rresp := 2;
            end;
         end if;
         Port_State.AR.Index := Port_State.AR.Index + 1;
         Port_State.Response.Rlast := Port_State.AR.Index = Port_State.AR.Count;
         Port_State.Response.Rvalid := True;
         Port_State.Response.Rid := Port_State.AR.Id;
      end if;
   end Tick_Bus;

   procedure Tick
     (Device : in out Model;
      Signals : Bus_Input;
      Reply : out Bus_Output)
   is
      Port_Copy : Port_State := Device.Port;
   begin
      if not Signals.Aresetn then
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
      if Address mod 4 /= 0 or Byte_Enable > 15 then
         raise Access_Error with "unsupported word access";
      end if;

      if Writing then
         --  Offer W first, then hold each pending channel until its own handshake.
         Signals := (Wvalid => True, Wdata => Data, Wstrb => Byte_Enable, others => <>);
         Step (Signals);
         Signals.Wvalid := not Reply.Wready;
         Signals.Awvalid := True;
         Signals.Awaddr := Address;
         loop
            Step (Signals);
            Signals.Wvalid := Signals.Wvalid and not Reply.Wready;
            Signals.Awvalid := Signals.Awvalid and not Reply.Awready;
            exit when not Signals.Wvalid and not Signals.Awvalid;
         end loop;
         loop
            Step ((Bready => True, others => <>));
            exit when Reply.Bvalid;
         end loop;
         if Reply.Bresp /= 0 then
            raise Access_Error;
         end if;
         Result := 0;
      else
         loop
            Step ((Arvalid => True, Araddr => Address, others => <>));
            exit when Reply.Arready;
         end loop;
         loop
            Step ((Rready => True, others => <>));
            exit when Reply.Rvalid;
         end loop;
         if not Reply.Rlast or Reply.Rresp /= 0 then
            raise Access_Error;
         end if;
         Result := Reply.Rdata;
      end if;
   end Transfer;
end Peripheral_Design;
