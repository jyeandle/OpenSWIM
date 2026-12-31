library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_timing_params is end;
architecture test of tb_timing_params is
 signal clk : std_logic := '0';
 signal reset, st : std_logic := '0';
 signal addr : std_logic_vector(3 downto 0) := x"0";
 signal din,dout : std_logic_vector(7 downto 0);
 signal params, decoded : std_logic_vector(127 downto 0);
 constant fixture : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
begin
 clk<=not clk after 5 ns;
 ram: entity work.swim_ism_params port map(clk,reset,st,'1',addr,din,dout,params);
 decoder: entity work.swim_timing_params port map(params,
 decoded(7 downto 0),decoded(15 downto 8),decoded(23 downto 16),decoded(31 downto 24),
 decoded(39 downto 32),decoded(47 downto 40),decoded(55 downto 48),decoded(63 downto 56),
 decoded(71 downto 64),decoded(79 downto 72),decoded(87 downto 80),decoded(95 downto 88),
 decoded(103 downto 96),decoded(111 downto 104),decoded(119 downto 112),decoded(127 downto 120));
 process begin
 reset<='1'; wait until falling_edge(clk); reset<='0';
 addr<=x"3"; st<='1';
 for i in 0 to 15 loop
 din<=fixture(i*8+7 downto i*8); wait until falling_edge(clk);
 end loop;
 st<='0'; wait for 1 ns;
 assert decoded=fixture report "parameter mapping mismatch" severity failure;
 addr<=x"6"; st<='1'; wait until falling_edge(clk);
 addr<=x"B";
 for i in 0 to 15 loop
 wait for 1 ns;
 assert dout=fixture(i*8+7 downto i*8) report "parameter readback mismatch" severity failure;
 wait until falling_edge(clk);
 end loop;
 report "tb_timing_params passed" severity note;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
