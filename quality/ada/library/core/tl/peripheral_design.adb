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

   function Bit (Enabled : Boolean; Position : Natural := 0) return Word is
     (Shift_Left (Word (Boolean'Pos (Enabled)), Position));

   --  Dimension-order routing completes X before Y.
   procedure Route
     (Source, Destination : Tile_Index; Mesh_X : Positive;
      Output : out Direction; Neighbor : out Tile_Index)
   is
   begin
      if Destination mod Mesh_X > Source mod Mesh_X then
         Output := East;
         Neighbor := Source + 1;
      elsif Destination mod Mesh_X < Source mod Mesh_X then
         Output := West;
         Neighbor := Source - 1;
      elsif Destination > Source then
         Output := North;
         Neighbor := Source + Mesh_X;
      elsif Destination < Source then
         Output := South;
         Neighbor := Source - Mesh_X;
      else
         Output := Local;
         Neighbor := Source;
      end if;
   end Route;

   procedure Reset_Core (Device : in out Model) is
   begin
      Device.Core := (others => <>);
   end Reset_Core;

   procedure Initialize (Device : in out Model; Config : Configuration := (others => <>))
   is
      Window : constant Wide := 32 * Wide (Config.Mesh_X * Config.Mesh_Y);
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

      Tile : constant Tile_Index := Tile_Index (Offset / 32);
      Register : constant Word := Offset mod 32;
      Node : Tile_State renames Device.Core.Tiles (Tile);
      Value : Word;
   begin
      case Register is
         when Reg_TX_Data        => return Node.Staged_Data;
         when Reg_TX_Destination => return Word (Node.Staged_Destination);
         when Reg_Command        => return 0;
         when Reg_RX_Data =>
            Value := (if Node.Inbox.Valid then Node.Inbox.Data else 0);
            if Commit then
               Node.Inbox.Valid := False;
            end if;
            return Value;
         when Reg_RX_Source => return Word (Node.Inbox.Source);
         when Reg_Status    => return Bit (not Node.Inputs (Local).Valid) or
                                      Bit (Node.Inbox.Valid, 1);
         when Reg_IRQ_Enable => return Bit (Node.IRQ_Enabled);
         when Reg_Node_Info  => return Word (Tile) or
           Shift_Left (Word (Device.Config.Mesh_X), 8) or
           Shift_Left (Word (Device.Config.Mesh_Y), 16);
         when others => raise Decode_Error;
      end case;
   end Read_Register;

   procedure Write_Register (Device : in out Model; Offset, Data, Mask : Word) is

      Tile : constant Tile_Index := Tile_Index (Offset / 32);
      Register : constant Word := Offset mod 32;
      Old_Value : constant Word := Read_Register (Device, Offset, 15, False);
      Value : constant Word := Merge (Old_Value, Data, Mask);
      Node : Tile_State renames Device.Core.Tiles (Tile);
   begin
      case Register is
         when Reg_TX_Data =>
            Node.Staged_Data := Value;
         when Reg_TX_Destination =>
            if Value >= Word (Device.Config.Mesh_X * Device.Config.Mesh_Y) then
               raise Access_Error;
            end if;
            Node.Staged_Destination := Tile_Index (Value);
         when Reg_Command =>
            if (Value and 1) /= 0 then
               if Node.Inputs (Local).Valid then
                  raise Access_Error;
               end if;
               Node.Inputs (Local) :=
                 (True, Tile, Node.Staged_Destination, Node.Staged_Data);
            end if;
         when Reg_IRQ_Enable =>
            Node.IRQ_Enabled := (Value and 1) /= 0;
         when others =>
            raise Access_Error;
      end case;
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
      Is_Get : Boolean;
   begin
      --  Sample the held D channel before accepting or retiring any request.
      Reply := Port_State.Response;
      Reply.A_Ready := not Reply.D_Valid;
      if Reply.D_Valid then
         if Signals.D_Ready then
            Port_State.Response := (others => <>);
         end if;
      elsif Signals.A_Valid then
         Is_Get := Signals.A_Opcode = 4;
         Port_State.Response :=
           (D_Valid => True, D_Opcode => Boolean'Pos (Is_Get),
            D_Size => Signals.A_Size, D_Source => Signals.A_Source, others => <>);
         begin
            Address := Signals.A_Address;
            Lanes := Transfer_Lanes (Address, Signals.A_Size);
            if Signals.A_Param /= 0 or Signals.A_Corrupt or
              Signals.A_Source >= 2 ** Device.Config.Id_Width or
              (Signals.A_Mask and not Lanes) /= 0
            then
               raise Access_Error;
            end if;

            case Signals.A_Opcode is
               when 0 | 4 =>
                  if Signals.A_Mask /= Lanes then
                     raise Access_Error;
                  end if;
                  if Is_Get then
                     Port_State.Response.D_Data := Access_Read (Device, Address, Lanes);
                  else
                     Access_Write (Device, Port_State, Address, Signals.A_Data, Lanes);
                  end if;
               when 1 =>
                  Access_Write (Device, Port_State, Address, Signals.A_Data, Signals.A_Mask);
               when others =>
                  raise Access_Error;
            end case;
         exception
            when Decode_Error | Access_Error =>
               Port_State.Response.D_Denied := True;
               Port_State.Response.D_Corrupt := Is_Get;
         end;
      end if;
   end Tick_Bus;

   procedure Advance_Core (Device : in out Model; Outputs : Core_Output) is

      Prior_Tiles : constant Tile_Array := Device.Core.Tiles;
      Input, Output : Direction;
      Neighbor : Tile_Index;
      Flit : Packet;
      pragma Unreferenced (Outputs);
   begin
      --  Arbitrate from a post-MMIO snapshot so a flit moves at most one hop.
      for Tile in 0 .. Device.Config.Mesh_X * Device.Config.Mesh_Y - 1 loop
         for Offset in 0 .. Direction'Pos (Direction'Last) loop
            Input := Direction'Val
              ((Direction'Pos (Prior_Tiles (Tile).First_Grant) + Offset) mod 5);
            Flit := Prior_Tiles (Tile).Inputs (Input);
            if Flit.Valid then
               Route (Tile, Flit.Destination, Device.Config.Mesh_X, Output, Neighbor);
               if (Output = Local and then not Prior_Tiles (Tile).Inbox.Valid) or else
                 (Output /= Local and then not Prior_Tiles (Neighbor).Inputs (Output).Valid)
               then
                  if Output = Local then
                     Device.Core.Tiles (Tile).Inbox := Flit;
                  else
                     Device.Core.Tiles (Neighbor).Inputs (Output) := Flit;
                  end if;
                  Device.Core.Tiles (Tile).Inputs (Input).Valid := False;
                  Device.Core.Tiles (Tile).First_Grant :=
                    Direction'Val ((Direction'Pos (Input) + 1) mod 5);
                  exit;
               end if;
            end if;
         end loop;
      end loop;
   end Advance_Core;
   procedure Tick
     (Device  : in out Model;
      Signals : Bus_Input;
      Reply   : out Bus_Output;
      Outputs : out Core_Output)
   is
      Port_Copy : Port_State := Device.Port;
   begin
      Outputs := (others => <>);
      if Signals.Reset then
         Device.Port := (others => <>);
         Reset_Core (Device);
         Reply := (others => <>);

         return;
      end if;

      Outputs.IRQ :=
        (for some Index in 0 .. Device.Config.Mesh_X * Device.Config.Mesh_Y - 1 =>
           Device.Core.Tiles (Index).IRQ_Enabled and Device.Core.Tiles (Index).Inbox.Valid);
      Tick_Bus (Device, Port_Copy, Signals, Reply);
      Device.Port := Port_Copy;
      Advance_Core (Device, Outputs);
   end Tick;

end Peripheral_Design;
