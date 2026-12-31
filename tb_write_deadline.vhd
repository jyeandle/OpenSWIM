library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_deadline is end;
architecture test of tb_write_deadline is
 signal clk,rst,action,tick,request,ready,pulse,missed : std_logic := '0';
 signal spacing : natural range 0 to 807 := 4;
 signal width_ticks : natural range 1 to 255 := 2;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_deadline generic map(11) port map(clk,rst,action,tick,request,spacing,width_ticks,ready,pulse,missed);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; action<='1'; tick<='1'; request<='1'; step; request<='0';
 for i in 1 to 3 loop step; assert pulse='0' severity failure; end loop;
 step; assert pulse='1' and ready='1' severity failure;
 request<='1'; step; request<='0'; assert pulse='1' severity failure;
 step; assert pulse='0' severity failure;
 step; assert pulse='0' severity failure;
 step; assert pulse='1' severity failure;
 action<='0'; step; assert pulse='0' and ready='0' severity failure;
 report "deadline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
