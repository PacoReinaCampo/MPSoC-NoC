--------------------------------------------------------------------------------
--                                            __ _      _     _               --
--                                           / _(_)    | |   | |              --
--                __ _ _   _  ___  ___ _ __ | |_ _  ___| | __| |              --
--               / _` | | | |/ _ \/ _ \ '_ \|  _| |/ _ \ |/ _` |              --
--              | (_| | |_| |  __/  __/ | | | | | |  __/ | (_| |              --
--               \__, |\__,_|\___|\___|_| |_|_| |_|\___|_|\__,_|              --
--                  | |                                                       --
--                  |_|                                                       --
--                                                                            --
--                                                                            --
--              Peripheral-NTM for MPSoC                                      --
--              Neural Turing Machine for MPSoC                               --
--                                                                            --
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package peripheral_noc_model_pkg is
  type packet_t is record
    network     : natural range 0 to 3;
    source      : natural range 0 to 15;
    destination : natural range 0 to 15;
    channel     : natural range 0 to 1;
    length      : positive;
    stall       : natural;
  end record;

  type packet_array is array (positive range <>) of packet_t;

  constant packets : packet_array := (
    (0, 0, 3, 0, 8, 24),
    (0, 3, 0, 1, 8, 20),
    (0, 1, 2, 0, 1, 0),
    (1, 0, 3, 0, 8, 24),
    (1, 3, 0, 1, 3, 12),
    (2, 0, 2, 0, 3, 12),
    (2, 3, 2, 1, 3, 0),
    (3, 0, 8, 0, 8, 24),
    (3, 8, 0, 1, 3, 12)
    );

  type flit_t is record
    data : std_logic_vector(31 downto 0);
    last : std_logic;
  end record;

  function flit(index : natural; packet_id : positive) return flit_t;
end package peripheral_noc_model_pkg;

package body peripheral_noc_model_pkg is
  function flit(index : natural; packet_id : positive) return flit_t is
    constant packet : packet_t := packets(packet_id);
    variable result : flit_t;
  begin
    if index = 0 then
      result.data := std_logic_vector(to_unsigned(packet.destination, 5)) &
                     std_logic_vector(to_unsigned(packet_id, 27));
    else
      result.data := x"5a" & std_logic_vector(to_unsigned(packet_id, 16)) &
                     std_logic_vector(to_unsigned(index, 8));
    end if;
    result.last := '1' when index = packet.length-1 else '0';
    return result;
  end function;
end package body peripheral_noc_model_pkg;
