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

-- Describe directed packets and map accepted flits to coverage bins.
package peripheral_noc_model_pkg is

  -- Define fabric sizes and reserve a range of IDs for the routing sweep.
  constant NODE_COUNTS    : integer_vector(0 to 3) := (4, 4, 8, 16);
  constant ROUTE_COUNT    : positive               := 2 * (4 ** 2 + 4 ** 2 + 8 ** 2 + 16 ** 2);
  constant FIRST_ROUTE_ID : positive               := 1000;

  -- Specify the selected fabric, endpoints, channel, length and initial backpressure.

  type packet_t is record
    -- Fabric and lane selection followed by traffic and stall lengths.
    network     : natural range 0 to 3;
    source      : natural range 0 to 15;
    destination : natural range 0 to 15;
    channel     : natural range 0 to 1;
    length      : positive;
    stall       : natural;
  end record;

  -- Keep packet IDs positive so zero can mark the initial state.

  type packet_array_t is array (positive range <>) of packet_t;

  -- Cover short and long packets across the router and mesh configurations.
  constant PACKETS : packet_array_t := ((0, 0, 3, 0, 8, 24), (0, 3, 0, 1, 8, 20), (0, 1, 2, 0, 1, 0), (1, 0, 3, 0, 8, 24), (1, 3, 0, 1, 3, 12), (2, 0, 2, 0, 3, 12), (2, 3, 2, 1, 3, 0), (3, 0, 8, 0, 8, 24), (3, 8, 0, 1, 3, 12));

  -- Index two virtual channels per node across up to sixteen nodes.

  subtype lane_t is natural range 0 to 31;

  -- Number the source, destination and channel combinations across all fabrics.

  subtype route_index_t is positive range 1 to ROUTE_COUNT;

  -- Record whether each route has delivered a complete packet.

  type route_hits_t is array (route_index_t) of boolean;

  -- Carry a 32-bit payload and the packet boundary flag.

  type flit_t is record
    -- Group each data word with its end-of-packet marker.
    data : std_logic_vector(31 downto 0);
    last : std_logic;
  end record;

  -- Capture the accepted output together with its source and transfer progress.

  type flit_sample_t is record
    -- Packet identity, lane indices and the captured flit.
    packet_id   : natural;
    request     : packet_t;
    source_lane : lane_t;
    output_lane : lane_t;
    flit_index  : natural;
    sent        : natural;
    payload     : flit_t;
  end record;

  -- Flatten the network, source, destination and channel into a coverage index.

  function route_bin (
    -- Captured flit and routing metadata.
    constant SAMPLE : flit_sample_t
  ) return route_index_t;
  -- Encode the destination in the header and the beat index in subsequent words.

  function flit (
    -- Identify the beat, packet parameters and sequence number.
    constant INDEX : natural;
    constant PACKET : packet_t;
    constant PACKET_ID : positive
  ) return flit_t;

end package peripheral_noc_model_pkg;

-- Implement the packet construction and route indexing functions.

package body peripheral_noc_model_pkg is

  -- Flatten the network, source, destination and channel into a coverage index.

  function route_bin (
    -- Captured flit and routing metadata.
    constant SAMPLE : flit_sample_t
  ) return route_index_t is

    -- Select the node count for the sampled network.
    constant FABRIC : natural  := SAMPLE.request.network;
    constant NODES  : positive := NODE_COUNTS(FABRIC);

    -- Count the route bins assigned to preceding fabrics.
    variable offset : natural := 0;

  begin

    for index in NODE_COUNTS'low to FABRIC - 1 loop

      offset := offset + 2 * NODE_COUNTS(index) ** 2;

    end loop;

    return offset + 2 * ((SAMPLE.source_lane / 2) * NODES + SAMPLE.output_lane / 2) + SAMPLE.output_lane mod 2 + 1;

  end function route_bin;

  -- Encode the destination in the header and the beat index in subsequent words.

  function flit (
    -- Identify the beat, packet parameters and sequence number.
    constant INDEX : natural;
    constant PACKET : packet_t;
    constant PACKET_ID : positive
  ) return flit_t is

    -- Assemble the header or data word and mark the final flit.
    variable result : flit_t;

  begin

    if INDEX = 0 then
      result.data := std_logic_vector(to_unsigned(PACKET.destination, 5)) &
                     std_logic_vector(to_unsigned(PACKET_ID, 27));
    else
      result.data := x"5a" & std_logic_vector(to_unsigned(PACKET_ID, 16)) &
                     std_logic_vector(to_unsigned(INDEX, 8));
    end if;

    result.last := '1' when INDEX = PACKET.length - 1 else '0';
    return result;

  end function flit;

end package body peripheral_noc_model_pkg;
