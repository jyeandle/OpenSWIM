library ieee;
use ieee.std_logic_1164.all;
entity tb_write_pulse is end;
architecture test of tb_write_pulse is
 signal clk : std_logic := '0';
 signal reset, en, tr, pulse, busy, collision : std_logic := '0';
 signal delay_cycles : natural range 0 to 8 := 3;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns;
 dut: entity work.swim_write_pulse generic map(8,2) port map(clk,reset,en,tr,delay_cycles,pulse,busy,collision);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 reset<='1'; step; reset<='0'; en<='1'; tr<='1'; step; tr<='0';
 assert busy='1' and pulse='0' severity failure;
 step; step; assert pulse='0' severity failure;
 step; assert pulse='1' severity failure;
 step; assert pulse='1' severity failure;
 step; assert pulse='0' and busy='0' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
