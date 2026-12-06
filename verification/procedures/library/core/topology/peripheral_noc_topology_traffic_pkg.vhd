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

  constant node_counts : integer_vector(0 to 3) := (4, 4, 8, 16);
  constant route_count : positive := 2*(4**2 + 4**2 + 8**2 + 16**2);
  constant first_route_id : positive := 1000;
  subtype lane_t is natural range 0 to 31;
  subtype route_index_t is positive range 1 to route_count;
  type route_hits_t is array (route_index_t) of boolean;

  type flit_t is record
    data : std_logic_vector(31 downto 0);
    last : std_logic;
  end record;

  type flit_sample_t is record
    packet_id   : natural;
    request     : packet_t;
    source_lane : lane_t;
    output_lane : lane_t;
    flit_index  : natural;
    sent        : natural;
    payload     : flit_t;
  end record;

  function route_bin(sample : flit_sample_t) return route_index_t;
  function flit(index : natural; packet : packet_t; packet_id : positive) return flit_t;
end package peripheral_noc_model_pkg;

package body peripheral_noc_model_pkg is
  function route_bin(sample : flit_sample_t) return route_index_t is
    variable offset : natural := 0;
    constant fabric : natural := sample.request.network;
    constant nodes : positive := node_counts(fabric);
  begin
    for index in node_counts'low to fabric-1 loop
      offset := offset + 2*node_counts(index)**2;
    end loop;
    return offset + 2*((sample.source_lane/2)*nodes + sample.output_lane/2) + sample.output_lane mod 2 + 1;
  end function;

  function flit(index : natural; packet : packet_t; packet_id : positive) return flit_t is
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
