library ieee;
use ieee.std_logic_1164.all;
entity tb_crc_vectors is end;
architecture test of tb_crc_vectors is
 signal clk : std_logic := '0';
 signal rst,load,valid : std_logic := '0';
 signal seed,crc : std_logic_vector(15 downto 0) := x"FFFF";
 signal d : std_logic_vector(7 downto 0) := x"00";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_crc port map(clk,rst,load,valid,seed,d,crc);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure put(b: std_logic_vector(7 downto 0)) is begin d<=b; valid<='1'; step; valid<='0'; end;
 procedure reseed(s: std_logic_vector(15 downto 0)) is begin seed<=s; load<='1'; step; load<='0'; end;
 begin
 rst<='1'; step; rst<='0';
 assert crc=x"FFFF" severity failure;
 put(x"A1"); put(x"A1"); put(x"A1");
 assert crc=x"CDB4" report "A1 seed" severity failure;
 put(x"FE"); put(x"00"); put(x"00"); put(x"01"); put(x"02");
 assert crc=x"CA6F" report "ID field" severity failure;
 put(x"CA"); put(x"6F"); assert crc=x"0000" report "residue" severity failure;
 reseed(x"FFFF"); put(x"C2"); put(x"C2"); put(x"C2");
 assert crc=x"0D33" report "C2 seed" severity failure;
 reseed(x"0000"); put(x"00"); assert crc=x"0000" severity failure;
 seed<=x"1234"; load<='1'; valid<='1'; d<=x"FF"; step;
 assert crc=x"1234" report "seed priority" severity failure;
 rst<='1'; step; assert crc=x"FFFF" report "reset priority" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
