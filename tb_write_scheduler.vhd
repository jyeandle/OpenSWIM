library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_scheduler is end;
architecture test of tb_write_scheduler is
 signal clk,rst,action,tick,div2,req,ready,pulse,collision: std_logic := '0';
 signal delay: natural range 0 to 807 := 3;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_scheduler port map(clk,rst,action,tick,div2,req,delay,2,ready,pulse,collision);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; action<='1'; tick<='1'; req<='1'; step;
 assert ready='0' and pulse='0' severity failure;
 step; assert collision='1' severity failure; req<='0';
 step; assert pulse='0' severity failure;
 step; assert pulse='1' severity failure;
 step; assert pulse='1' severity failure;
 step; assert pulse='0' and ready='1' severity failure;
 delay<=0; req<='1'; step; req<='0'; assert pulse='1' severity failure;
 action<='0'; wait for 1 ns; assert pulse='0' severity failure; step;
 action<='1'; div2<='1'; delay<=2; req<='1'; step; req<='0';
 step; assert pulse='0' severity failure;
 step; assert pulse='0' severity failure;
 step; assert pulse='1' severity failure;
 report "scheduler tests passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
