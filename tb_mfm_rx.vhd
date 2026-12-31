library ieee;
use ieee.std_logic_1164.all;
entity tb_mfm_rx is end;
architecture test of tb_mfm_rx is
 signal clk:std_logic:='0'; signal reset,enable,tick,b,valid,mark:std_logic:='0';
 signal d:std_logic_vector(7 downto 0);
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns;
 dut:entity work.swim_mfm_rx port map(clk,reset,enable,tick,b,d,valid,mark);
 process
 procedure send(w:std_logic_vector(15 downto 0)) is begin
 for i in 15 downto 0 loop wait until falling_edge(clk); b<=w(i); tick<='1'; wait until rising_edge(clk); wait for 1 ns; end loop;
 end;
 begin
 reset<='1'; wait until rising_edge(clk); wait until falling_edge(clk); reset<='0'; enable<='1';
 send(x"4489"); assert valid='1' and mark='1' and d=x"A1" severity failure;
 send(x"2AAA"); assert valid='1' and mark='0' and d=x"00" severity failure;
 send(x"5224"); assert valid='1' and mark='1' and d=x"C2" severity failure;
 report "MFM RX tests passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
