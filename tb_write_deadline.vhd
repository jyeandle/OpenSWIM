library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_deadline is end;
architecture test of tb_write_deadline is
 signal clk,rst,action,tick,request,ready,pulse,missed : std_logic := '0';
 signal capture_anchor : std_logic := '0';
 signal spacing : natural range 0 to 807 := 4;
 signal width_ticks : natural range 1 to 255 := 2;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_deadline generic map(11) port map(clk,rst,action,tick,request,spacing,width_ticks,ready,pulse,missed,open,capture_anchor);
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
 -- Late request: anchor at first pulse, then wait beyond next deadline.
 action<='1'; spacing<=4; width_ticks<=2; request<='1'; step; request<='0';
 for i in 1 to 4 loop step; end loop;
 assert pulse='1' severity failure;
 for i in 1 to 4 loop step; end loop;
 request<='1'; step; request<='0';
 assert missed='1' and pulse='0' report "late request not rejected" severity failure;
 action<='0'; step;
 -- Overlap: next deadline arrives before previous pulse ends.
 action<='1'; spacing<=2; width_ticks<=4; request<='1'; step; request<='0';
 step; step; assert pulse='1' severity failure;
 request<='1'; step; request<='0'; step;
 assert missed='1' report "overlap not detected" severity failure;
 action<='0'; step;
 -- Maximum spacing, across the 11-bit timestamp rollover.
 action<='1'; spacing<=807; width_ticks<=1; request<='1'; step; request<='0';
 for i in 1 to 806 loop step; assert pulse='0' and missed='0' severity failure; end loop;
 step; assert pulse='1' and missed='0' severity failure;
 for j in 1 to 2 loop
   request<='1'; step; request<='0';
   assert pulse='0' and missed='0' severity failure;
   for i in 1 to 805 loop step; assert pulse='0' and missed='0' severity failure; end loop;
   step; assert pulse='1' and missed='0' severity failure;
 end loop;
 -- A stale anchor must never become valid again after timestamp wrap.
 action<='0'; step;
 action<='1'; spacing<=4; width_ticks<=1; request<='1'; step; request<='0';
 for i in 1 to 4 loop step; end loop;
 assert pulse='1' severity failure;
 for i in 1 to 2048 loop step; assert pulse='0' severity failure; end loop;
 request<='1'; step; request<='0';
 assert missed='1' and pulse='0' report "stale anchor accepted after prolonged idle" severity failure;
 -- Delayed descriptor submission must preserve the anchored deadline.
 for delay in 0 to 5 loop
 action<='0'; step;
 action<='1'; spacing<=8; width_ticks<=1; tick<='1';
 request<='1'; step; request<='0';
 for i in 1 to 8 loop step; end loop;
 assert pulse='1' and missed='0' severity failure;
 for i in 1 to delay loop
 step; assert pulse='0' and missed='0' severity failure;
 end loop;
 -- A fabric cycle without an effective tick must not advance the deadline.
 tick<='0'; step; step;
 request<='1'; step; request<='0';
 assert missed='0' severity failure;
 tick<='1';
 for i in delay+1 to 7 loop
 step; assert pulse='0' and missed='0' severity failure;
 end loop;
 step; assert pulse='1' and missed='0' report "delayed descriptor shifted deadline" severity failure;
 end loop;
 -- A descriptor arriving exactly at its deadline is rejected, not shifted.
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=8; width_ticks<=1;
 request<='1'; step; request<='0';
 for i in 1 to 8 loop step; end loop;
 assert pulse='1' severity failure;
 for i in 1 to 7 loop step; end loop;
 request<='1'; step; request<='0';
 assert missed='1' and pulse='0' report "deadline-edge descriptor accepted" severity failure;
 -- First descriptor captured independently of its submission.
 for interval in 1 to 8 loop
 for stalled in 0 to 1 loop
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=interval; width_ticks<=1;
 capture_anchor<='1'; step; capture_anchor<='0';
 if stalled=1 then tick<='0'; step; step; end if;
 tick<='1'; request<='1'; step; request<='0';
 if interval>1 then
 assert pulse='0' and missed='0' severity failure;
 for i in 2 to interval-1 loop step; assert pulse='0' and missed='0' severity failure; end loop;
 step;
 end if;
 assert pulse='1' and missed='0' report "first anchor timing shifted" severity failure;
 end loop;
 end loop;
 -- Submit the first descriptor while the effective tick is stalled.
 for interval in 1 to 8 loop
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=interval; width_ticks<=1;
 capture_anchor<='1'; step; capture_anchor<='0';
 tick<='0'; request<='1'; step; request<='0';
 assert pulse='0' and missed='0' severity failure;
 step; step; assert pulse='0' and missed='0' severity failure;
 tick<='1';
 for i in 1 to interval-1 loop step; assert pulse='0' and missed='0' severity failure; end loop;
 step; assert pulse='1' and missed='0' report "stalled submission shifted first deadline" severity failure;
 end loop;
 -- First descriptor submitted after its deadline must fail.
 action<='0'; step; action<='1'; spacing<=1;
 capture_anchor<='1'; step; capture_anchor<='0'; step;
 request<='1'; step; request<='0';
 assert missed='1' and pulse='0' severity failure;
 -- Reset discards a captured but unsubmitted anchor.
 action<='0'; step; action<='1'; capture_anchor<='1'; step; capture_anchor<='0';
 rst<='1'; step; rst<='0'; spacing<=1; request<='1'; step; request<='0';
 assert pulse='0' and missed='0' severity failure;
 step; assert pulse='1' and missed='0' severity failure;
 -- Two fabric cycles of descriptor processing after a previous transition.
 for interval in 3 to 8 loop
 for stalled in 0 to 1 loop
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=interval; width_ticks<=1;
 request<='1'; step; request<='0';
 for i in 1 to interval loop step; end loop;
 assert pulse='1' and missed='0' severity failure;
 if stalled=1 then tick<='0'; end if;
 step;
 tick<='1'; request<='1'; step; request<='0';
 assert pulse='0' and missed='0' severity failure;
 for i in 3-stalled to interval-1 loop
 step; assert pulse='0' and missed='0' severity failure;
 end loop;
 step; assert pulse='1' and missed='0' report "two-stage descriptor shifted deadline" severity failure;
 end loop;
 end loop;
 -- Model a three-fabric-cycle effective tick cadence. Two processing
 -- cycles after the first anchor must not consume an effective tick.
 for interval in 1 to 8 loop
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=interval; width_ticks<=1;
 capture_anchor<='1'; step; capture_anchor<='0';
 tick<='0'; step; request<='1'; step; request<='0';
 assert pulse='0' and missed='0' severity failure;
 for i in 1 to interval loop
 tick<='1'; step;
 if i<interval then
 assert pulse='0' and missed='0' severity failure;
 tick<='0'; step; step;
 end if;
 end loop;
 assert pulse='1' and missed='0' report "three-cycle tick cadence shifted first deadline" severity failure;
 end loop;
 -- Sweep the next effective tick across a two-cycle processing window.
 for phase in 1 to 3 loop
 action<='0'; step;
 action<='1'; tick<='0'; spacing<=1; width_ticks<=1;
 capture_anchor<='1'; step; capture_anchor<='0';
 for cycle in 1 to 3 loop
 if cycle=phase then tick<='1'; else tick<='0'; end if;
 if cycle=2 then request<='1'; else request<='0'; end if;
 step;
 if phase=1 then
 if cycle=2 then assert missed='1' and pulse='0' report "late phase not inhibited" severity failure;
 else assert pulse='0' and missed='0' report "late phase notification or pulse persisted" severity failure; end if;
 elsif cycle=phase then
 assert pulse='1' and missed='0' report "phase sweep shifted deadline" severity failure;
 elsif cycle<phase then
 assert pulse='0' and missed='0' severity failure;
 end if;
 end loop;
 end loop;
 -- Maximum first-anchor deadline: exact arrival succeeds; stale arrival fails.
 for delay in 806 to 808 loop
 action<='0'; step;
 action<='1'; tick<='1'; spacing<=807; width_ticks<=1;
 capture_anchor<='1'; step; capture_anchor<='0';
 for i in 1 to delay loop
 step; assert pulse='0' and missed='0' severity failure;
 end loop;
 request<='1'; step; request<='0';
 if delay=806 then
 assert pulse='1' and missed='0' report "maximum exact first deadline rejected" severity failure;
 else
 assert pulse='0' and missed='1' report "stale maximum first deadline accepted" severity failure;
 end if;
 end loop;
 report "deadline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
