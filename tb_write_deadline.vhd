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
 -- Reset session and exercise a deadline crossing the 11-bit wrap.
 action<='1'; tick<='1'; spacing<=4; width_ticks<=1;
 for i in 1 to 2045 loop step; end loop;
 request<='1'; step; request<='0'; -- t=2046, deadline=2
 assert missed='0' and ready='0' severity failure;
 for i in 1 to 3 loop
 step; assert pulse='0' and missed='0' severity failure;
 end loop;
 step; assert pulse='1' and missed='0' and ready='1'
 report "wrapped deadline not serviced" severity failure;
 -- Accept a new interval exactly at its deadline: must reject.
 for i in 1 to 3 loop step; end loop;
 request<='1'; step; request<='0';
 assert missed='1' and ready='1' and pulse='0'
 report "zero remaining deadline accepted" severity failure;
 -- A zero spacing is invalid even on a fresh session.
 action<='0'; step; action<='1'; spacing<=0; request<='1'; step;
 request<='0';
 assert missed='1' and ready='1' and pulse='0'
 report "zero spacing accepted" severity failure;
 -- Intermittent effective ticks must not advance either counter.
 action<='0'; step; action<='1'; tick<='0'; spacing<=3; width_ticks<=2;
 request<='1'; step; request<='0';
 assert ready='0' and missed='0' severity failure;
 for i in 1 to 2 loop
 for j in 1 to 5 loop step; assert pulse='0' and missed='0' severity failure; end loop;
 tick<='1'; step; tick<='0'; assert pulse='0' severity failure;
 end loop;
 tick<='1'; step; tick<='0';
 assert pulse='1' and ready='1' severity failure;
 for i in 1 to 5 loop step; assert pulse='1' severity failure; end loop;
 tick<='1'; step; tick<='0'; assert pulse='1' severity failure;
 step; assert pulse='1' severity failure;
 tick<='1'; step; assert pulse='0' severity failure;
 -- A long idle gap must never alias into a valid future deadline.
 action<='0'; step; action<='1'; tick<='1'; spacing<=1; width_ticks<=1;
 request<='1'; step; request<='0'; step;
 assert pulse='1' and ready='1' severity failure;
 for i in 1 to 2048 loop step; assert pulse='0' severity failure; end loop;
 spacing<=807; request<='1'; step; request<='0';
 assert missed='1' and ready='1' and pulse='0'
 report "long idle gap incorrectly accepted" severity failure;
 -- Reset clears the saturated age and permits maximum spacing.
 action<='0'; step; action<='1'; request<='1'; step; request<='0';
 assert missed='0' and ready='0' severity failure;
 for i in 1 to 806 loop step; assert pulse='0' and missed='0' severity failure; end loop;
 step; assert pulse='1' and ready='1' and missed='0'
 report "maximum spacing deadline incorrect" severity failure;
 report "deadline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
