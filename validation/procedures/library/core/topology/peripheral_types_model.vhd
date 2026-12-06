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

use work.peripheral_noc_model_pkg.all;

entity peripheral_noc_traffic is
  port (
    packet_checked : out natural range 0 to packets'high := 0
    );
end peripheral_noc_traffic;

architecture rtl of peripheral_noc_traffic is

  signal clk       : std_logic := '0';
  signal rst       : std_logic := '1';
  signal network   : std_logic_vector(1 downto 0) := (others => '0');
  signal in_flit   : std_logic_vector(1023 downto 0) := (others => '0');
  signal in_last   : std_logic_vector(31 downto 0) := (others => '0');
  signal in_valid  : std_logic_vector(31 downto 0) := (others => '0');
  signal in_ready  : std_logic_vector(31 downto 0);
  signal out_flit  : std_logic_vector(1023 downto 0);
  signal out_last  : std_logic_vector(31 downto 0);
  signal out_valid : std_logic_vector(31 downto 0);
  signal out_ready : std_logic_vector(31 downto 0) := (others => '0');

begin
  clk <= not clk after 5 ns;

  dut : entity work.peripheral_template_design
    port map (
      clk       => clk,
      rst       => rst,
      network   => network,
      in_flit   => in_flit,
      in_last   => in_last,
      in_valid  => in_valid,
      in_ready  => in_ready,
      out_flit  => out_flit,
      out_last  => out_last,
      out_valid => out_valid,
      out_ready => out_ready
      );

  stimulus : process
    procedure transfer(packet_id : positive) is
      constant packet           : packet_t := packets(packet_id);
      constant source_lane      : natural := 2*packet.source+packet.channel;
      constant destination_lane : natural := 2*packet.destination+packet.channel;
      variable mask             : std_logic_vector(31 downto 0);
      variable sent, received   : natural := 0;
      variable current          : flit_t;
    begin
      mask := (others => '0');
      mask(destination_lane) := '1';

      wait until falling_edge(clk);
      network <= std_logic_vector(to_unsigned(packet.network, network'length));
      rst <= '0';

      for cycle in 0 to 159 loop
        exit when received = packet.length;
        current := flit(sent, packet_id);
        in_valid(source_lane) <= '1' when sent < packet.length and cycle mod 4 /= 2 else '0';
        in_flit(32*source_lane+31 downto 32*source_lane) <= current.data;
        in_last(source_lane) <= current.last;
        out_ready <= (others => '1');
        if cycle < packet.stall then
          out_ready(destination_lane) <= '0';
        end if;

        wait until rising_edge(clk);
        assert (out_valid and not mask) = x"00000000"
          report "Unexpected destination or virtual channel for packet " & integer'image(packet_id) &
                 " with valid mask " & to_hstring(out_valid) severity failure;

        if in_valid(source_lane) = '1' and in_ready(source_lane) = '1' then
          sent := sent+1;
        end if;

        if out_valid(destination_lane) = '1' and out_ready(destination_lane) = '1' then
          current := flit(received, packet_id);
          assert received < sent and out_flit(32*destination_lane+31 downto 32*destination_lane) = current.data
            and out_last(destination_lane) = current.last
            report "Wrong data or last for packet " & integer'image(packet_id) & " flit " & integer'image(received) &
                   " with data " & to_hstring(out_flit(32*destination_lane+31 downto 32*destination_lane)) severity failure;
          received := received+1;
        end if;

        wait until falling_edge(clk);
      end loop;

      in_valid <= (others => '0');
      in_last <= (others => '0');
      out_ready <= (others => '1');
      assert sent = packet.length and received = packet.length
        report "Timeout for packet " & integer'image(packet_id) & " with " & integer'image(received) & " flits received" severity failure;

      for cycle in 1 to 8 loop
        wait until rising_edge(clk);
        assert out_valid = x"00000000"
          report "Duplicate flit for packet " & integer'image(packet_id) severity failure;
      end loop;
    end procedure;
  begin
    for cycle in 1 to 3 loop
      wait until rising_edge(clk);
    end loop;

    for packet_id in packets'range loop
      transfer(packet_id);
      packet_checked <= packet_id;
    end loop;
    wait;
  end process;
end rtl;
