library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_stream is end;
architecture test of tb_transition_stream is
 signal clk : std_logic := '0';
 signal en : std_logic := '1';
 signal rst, tr, bt, valid, value, narrow, wide, overrun : std_logic := '0';
 signal p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
begin
 timeout_equivalence: process
 variable measured, preceding_deadline : natural;
 begin
 for d in 0 to 1038 loop
 for e in 0 to 2047 loop
 for h in 0 to 1 loop
 measured := e+h;
 if measured>2047 then measured:=2047; end if;
 if d=0 then preceding_deadline:=0; else preceding_deadline:=d-1; end if;
 assert (measured>=d) = ((e>=d) or (h=1 and e>=preceding_deadline)) report "Timeout predicate mismatch" severity failure;
 end loop;
 end loop;
 end loop;
 report "Timeout arithmetic: 4255744 comparisons passed" severity note;
 wait;
 end process;
 clk<=not clk after 5 ns;
 dut: entity work.swim_transition_stream port map(clk,rst,en,'1',tr,bt,p,valid,value,narrow,wide,overrun);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure pulse is begin tr<='1'; step; tr<='0'; end;
 procedure gap(n:natural) is begin for i in 1 to n-1 loop step; end loop; pulse; end;
 procedure check_bits(n:natural) is begin
 step; step; bt<='1'; for i in 1 to n loop step; assert valid='1' severity failure;
 if i=n then assert value='1' severity failure; else assert value='0' severity failure; end if;
 end loop; bt<='0'; end;
 begin
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(94); check_bits(2);
 -- Four output clock steps are included in the next measured interval only as elapsed time.
 gap(121); check_bits(3);
 gap(58); check_bits(4);
 -- Reset while selection is pending; no stale output may escape.
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(94);
 rst<='1'; step; rst<='0'; bt<='1';
 for i in 1 to 8 loop step; assert valid='0' and narrow='0' and wide='0' and overrun='0' report "stale output after reset" severity failure; end loop;
 bt<='0';
 -- Disable while classification is pending.
 pulse; gap(63); gap(94); step;
 en<='0'; step; en<='1'; bt<='1';
 for i in 1 to 8 loop step; assert valid='0' and narrow='0' and wide='0' and overrun='0' report "stale output after disable" severity failure; end loop;
 bt<='0';
 -- Reacquire cleanly after disable.
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(94); check_bits(2);
 -- Consecutive sampled transitions: first pair must retain its 63-tick
 -- current interval even when the next pair is captured during selection.
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(1); gap(1);
 step;
 assert narrow='0' and wide='0' and overrun='0'
   report "valid interval corrupted by adjacent capture" severity failure;
 bt<='1'; step;
 assert narrow='1' and wide='0' and valid='1' and value='0'
   report "adjacent narrow interval or first serialized bit lost" severity failure;
 step;
 assert valid='1' and value='1' and narrow='0' and wide='0'
   report "valid interval serialization corrupted" severity failure;
 step;
 assert valid='0' and narrow='0' and wide='0' and overrun='0'
   report "unexpected extra output after adjacent captures" severity failure;
 bt<='0';
 -- No following transition: an unclassified interval must not be
 -- fabricated by the experimental lookahead pipeline.
 rst<='1'; step; rst<='0'; pulse; gap(63);
 bt<='1';
 for i in 1 to 256 loop
  step;
  assert valid='0' and narrow='0' and overrun='0'
    report "unexpected classification without following interval" severity failure;
  if i=141 then assert wide='1' report "missing timeout" severity failure;
  else assert wide='0' report "premature or repeated timeout" severity failure; end if;
 end loop;
 bt<='0';
 -- Disable discards the unresolved interval; reacquisition starts fresh.
 en<='0'; step; en<='1'; pulse; gap(63); gap(94); check_bits(2);
 -- Distinct history banks: SS b=50, SL b=70, LS b=90, LL b=110.
 -- L widths are 64 in every bank, keeping these probes in range.
 p(31 downto 24)<=x"10"; p(23 downto 16)<=x"24";
 p(79 downto 72)<=x"38"; p(71 downto 64)<=x"4C";
 p(47 downto 40)<=x"40"; p(39 downto 32)<=x"40";
 p(95 downto 88)<=x"40"; p(87 downto 80)<=x"40";
 rst<='1'; step; rst<='0'; pulse; gap(60); gap(40); check_bits(3);
 -- Previous long, current 40, following short: LS -> two cells.
 gap(35); check_bits(2);
 -- Previous short, current 40, following long: SL -> two cells.
 gap(56); check_bits(2);
 -- Current 60 with following long selects SL, not SS.
 gap(56); check_bits(2);
 -- Separate LL discriminator: previous long, current 100, following long.
 rst<='1'; step; rst<='0'; pulse; gap(80); gap(100); check_bits(3);
 gap(55); check_bits(2);
 -- Restore nominal thresholds and exercise independent error pulses.
 p<=x"3B571B9719192F2F1B1B18182E2E4118";
 rst<='1'; step; rst<='0'; pulse; gap(29); gap(40);
 step; step;
 assert narrow='1' and wide='0' and overrun='0' and valid='0'
   report "narrow error classification mismatch" severity failure;
 step;
 assert narrow='0' and wide='0' and overrun='0' severity failure;
 rst<='1'; step; rst<='0'; pulse;
 for i in 1 to 140 loop step; assert wide='0' severity failure; end loop;
 step;
 assert narrow='0' and wide='1' and overrun='0' and valid='0'
   report "wide error classification mismatch" severity failure;
 step;
 assert narrow='0' and wide='0' and overrun='0' severity failure;
 -- A transition at the inclusive maximum must time out once and
 -- establish a fresh reference without queuing the expired interval.
 rst<='1'; step; rst<='0'; pulse; gap(141);
 assert wide='1' and valid='0' severity failure;
 gap(63); assert wide='0' severity failure;
 gap(94); check_bits(2);
 -- Reprogram RPT while disabled, allowing the parameter pipeline to settle.
 en<='0'; p(55 downto 48)<=x"3B";
 for i in 1 to 5 loop step; end loop;
 en<='1'; pulse;
 for i in 1 to 172 loop step; assert wide='0' report "updated RPT premature timeout" severity failure; end loop;
 step; assert wide='1' report "updated RPT timeout missing" severity failure;
 step; assert wide='0' severity failure;
 en<='0'; p<=x"3B571B9719192F2F1B1B18182E2E4118";
 for i in 1 to 5 loop step; end loop;
 en<='1';
 -- Deliberately withhold bit ticks so a second valid interval overruns.
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(63);
 step; step;
 gap(61); step; step;
 assert overrun='1' and narrow='0' and wide='0'
   report "serializer overrun not distinguished from interval error" severity failure;
 step; assert overrun='0' severity failure;
 bt<='1'; step; assert valid='1' and value='0' severity failure;
 step; assert valid='1' and value='1' severity failure;
 step; assert valid='0' severity failure; bt<='0';
 report "transition stream PASS"; report "REGRESSION_PASS" severity note; std.env.finish;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
