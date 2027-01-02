library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_mfm_write_pipeline is end;
architecture test of tb_mfm_write_pipeline is
 signal clk,rst,action,v,finish,br,pulse,done,fault : std_logic := '0';
 signal data_in : std_logic_vector(7 downto 0) := x"00";
 signal time0_reg : std_logic_vector(7 downto 0) := x"1B";
 signal time1_reg : std_logic_vector(7 downto 0) := x"3B";
 signal early_normal : std_logic_vector(7 downto 0) := x"57";
 signal late_normal : std_logic_vector(7 downto 0) := x"97";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_mfm_write_pipeline port map(clk,rst,action,'1',v,'0',finish,data_in,late_normal,time0_reg,early_normal,time1_reg,2,br,pulse,done,fault);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 type interval_array is array(natural range <>) of natural;
 constant mixed_expected : interval_array := (63,59,98,94,94,94,94,94,94,94,94,98,59,63,63,63,63,63);
 constant mixed4_expected : interval_array := (63,59,98,94,94,98,59,59,102,55,133,55,102,59,63,63,63,63,63);
 constant mixed_lfr_expected : interval_array := (63,63,63,63,59,102,59,125,94,94,94,94);
 constant repeat_expected : interval_array := (63,63,63,63,59,102,59,125,94,94,94,94,98,59,63,63,59,102,59,125,94,94,94,94);
 constant zero_expected : interval_array := (63,63,94,94,94,94,63,63,94,63,125,63,94,63,63,63,63,63,63);
 constant asym_expected : interval_array := (63,51,106,94,94,100,57,51,112,45,143,45,112,57,63,63,63,63,63);
 constant max_expected : interval_array := (259,245,532,518,518,534,243,245,548,229,807,229,548,243,259,259,259,259,259);
 variable count,cycles,last : natural := 0;
 variable refill_at,boundary_interval : natural := 0;
 variable old : std_logic := '0';
 begin
 rst<='1'; step; rst<='0'; action<='1'; v<='1'; step; v<='0'; finish<='1';
 while done='0' loop
 step; cycles:=cycles+1;
 assert fault='0' severity failure;
 if pulse='1' and old='0' then
 if count>0 then assert cycles-last=63 report "transition spacing" severity failure; end if;
 count:=count+1; last:=cycles;
 end if;
 old:=pulse;
 end loop;
 assert count=8 and pulse='0' severity failure;
 action<='0'; step; assert pulse='0' and done='0' severity failure;
 -- Inject inconsistent NORMAL nibbles, then recover without reset.
 finish<='0'; late_normal<=x"96"; step;
 action<='1'; v<='1'; step; v<='0';
 for i in 0 to 100 loop
  step; exit when fault='1';
  assert pulse='0' severity failure;
 end loop;
 assert fault='1' report "Invalid timing did not fault" severity failure;
 for i in 0 to 15 loop
  step; assert fault='1' and br='0' and pulse='0' severity failure;
 end loop;
 action<='0'; step; step;
 assert fault='0' and pulse='0' severity failure;
 late_normal<=x"97"; step;
 action<='1'; v<='1'; step; v<='0'; finish<='1';
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 0 to 2000 loop
  step; cycles:=cycles+1;
  assert fault='0' severity failure;
  if pulse='1' and old='0' then
   if count>0 then assert cycles-last=63 severity failure; end if;
   count:=count+1; last:=cycles;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=8 and pulse='0' report "Fault recovery failed" severity failure;
 action<='0'; step;
 -- Sweep second-byte arrival relative to the seventh emitted transition.
 for delay_ticks in 41 to 65 loop
  finish<='0'; v<='0'; action<='0'; step; step;
  action<='1'; v<='1'; step; v<='0';
  count:=0; cycles:=0; last:=0; old:='0';
  for i in 1 to 2000 loop
   step; cycles:=cycles+1;
   assert fault='0' report "LFR fault delay=" & integer'image(delay_ticks) severity failure;
   if pulse='1' and old='0' then
    if count>0 then
     assert cycles-last=63 report "LFR spacing delay=" & integer'image(delay_ticks) severity failure;
    end if;
    count:=count+1; last:=cycles;
   elsif pulse='0' and old='1' then
    assert cycles-last=2 report "LFR width delay=" & integer'image(delay_ticks) severity failure;
   end if;
   old:=pulse;
   exit when count=7;
  end loop;
  assert count=7 report "LFR missing initial transitions" severity failure;
  for i in 1 to delay_ticks loop
   step; cycles:=cycles+1;
   assert fault='0' severity failure;
   if pulse='1' and old='0' then
    assert cycles-last=63 severity failure;
    count:=count+1; last:=cycles;
   elsif pulse='0' and old='1' then
    assert cycles-last=2 severity failure;
   end if;
   old:=pulse;
  end loop;
  assert br='1' report "LFR byte not ready" severity failure;
  v<='1';
  for i in 1 to 2000 loop
   step; cycles:=cycles+1;
   if i=1 then v<='0'; finish<='1'; end if;
   assert fault='0' report "LFR fault after refill delay=" & integer'image(delay_ticks) severity failure;
   if pulse='1' and old='0' then
    assert cycles-last=63 report "LFR spacing after refill delay=" & integer'image(delay_ticks) severity failure;
    count:=count+1; last:=cycles;
   elsif pulse='0' and old='1' then
    assert cycles-last=2 report "LFR width after refill" severity failure;
   end if;
   old:=pulse;
   exit when done='1';
  end loop;
  assert done='1' and count=16 and pulse='0' report "LFR incomplete sequence delay=" & integer'image(delay_ticks) severity failure;
  report "LFR_PASS delay=" & integer'image(delay_ticks);
 end loop;
 action<='0'; step;
 -- Continuous mixed MFM stream: independent fixed interval oracle.
 finish<='0'; action<='1'; data_in<=x"12"; v<='0';
 step; assert br='1' report "MIXED initial byte not ready" severity failure;
 v<='1'; wait for 1 ns;
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 4000 loop
  if v='1' and br='1' then
   step; cycles:=cycles+1;
   if data_in=x"12" then data_in<=x"49";
   elsif data_in=x"49" then data_in<=x"00";
   else v<='0'; finish<='1'; end if;
  else step; cycles:=cycles+1; end if;
  assert fault='0' report "MIXED unexpected fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=mixed_expected'length report "MIXED extra transition" severity failure;
    assert cycles-last=mixed_expected(count-1) report "MIXED spacing index=" & integer'image(count) & " expected=" & integer'image(mixed_expected(count-1)) & " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "MIXED pulse width" severity failure;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=mixed_expected'length+1 and pulse='0' report "MIXED incomplete" severity failure;
 report "MIXED_PASS transitions=" & integer'image(count);
 action<='0'; step;
 -- Continuous mixed MFM stream including four-cell intervals: independent fixed interval oracle.
 finish<='0'; action<='1'; data_in<=x"12"; v<='0';
 step; assert br='1' report "MIXED initial byte not ready" severity failure;
 v<='1'; wait for 1 ns;
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 4000 loop
  if v='1' and br='1' then
   step; cycles:=cycles+1;
   if data_in=x"12" then data_in<=x"1B";
   elsif data_in=x"1B" then data_in<=x"00";
   else v<='0'; finish<='1'; end if;
  else step; cycles:=cycles+1; end if;
  assert fault='0' report "MIXED4 unexpected fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=mixed4_expected'length report "MIXED4 extra transition" severity failure;
    assert cycles-last=mixed4_expected(count-1) report "MIXED4 spacing index=" & integer'image(count) & " expected=" & integer'image(mixed4_expected(count-1)) & " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "MIXED4 pulse width" severity failure;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=mixed4_expected'length+1 and pulse='0' report "MIXED4 incomplete" severity failure;
 report "MIXED4_PASS transitions=" & integer'image(count);
 action<='0'; step;
 -- Force normal fallback at the final transition of 03 before supplying 49.
 finish<='0'; action<='1'; data_in<=x"03"; v<='0'; step;
 assert br='1' severity failure;
 v<='1'; step; v<='0';
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 4000 loop
  step; cycles:=cycles+1;
  assert fault='0' report "MIXED_LFR fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=mixed_lfr_expected'length report "MIXED_LFR extra transition" severity failure;
    assert cycles-last=mixed_lfr_expected(count-1)
     report "MIXED_LFR spacing index=" & integer'image(count) &
      " expected=" & integer'image(mixed_lfr_expected(count-1)) &
      " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
   if count=8 then
    assert br='1' report "MIXED_LFR not ready" severity failure;
    data_in<=x"49"; v<='1';
   end if;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "MIXED_LFR width" severity failure;
  end if;
  if v='1' and br='0' then v<='0'; finish<='1'; end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=13 and pulse='0' report "MIXED_LFR incomplete" severity failure;
 report "MIXED_LFR_PASS transitions=" & integer'image(count);
 action<='0'; step;
 -- Sweep mixed refill deadline, allowing only the two coherent compensation outcomes.
 for delay_ticks in 35 to 65 loop
  finish<='0'; action<='1'; data_in<=x"03"; v<='0'; step;
  assert br='1' severity failure;
  v<='1'; step; v<='0';
  count:=0; cycles:=0; last:=0; old:='0'; refill_at:=0; boundary_interval:=0;
  for i in 1 to 4000 loop
   step; cycles:=cycles+1;
   assert fault='0' report "MIXED_SWEEP fault delay=" & integer'image(delay_ticks) severity failure;
   if pulse='1' and old='0' then
    if count>0 then
     assert count<=mixed_lfr_expected'length severity failure;
     if count=7 then
      boundary_interval:=cycles-last;
      assert boundary_interval=55 or boundary_interval=59 report "MIXED_SWEEP boundary compensation" severity failure;
     elsif count=8 then
      assert boundary_interval+cycles-last=184 report "MIXED_SWEEP accumulated timing" severity failure;
     else
      assert cycles-last=mixed_lfr_expected(count-1) report "MIXED_SWEEP spacing" severity failure;
     end if;
    end if;
    count:=count+1; last:=cycles;
    if count=7 then refill_at:=cycles+delay_ticks; end if;
   elsif pulse='0' and old='1' then
    assert cycles-last=2 report "MIXED_SWEEP width" severity failure;
   end if;
   if cycles=refill_at then
    assert br='1' report "MIXED_SWEEP not ready" severity failure;
    data_in<=x"49"; v<='1';
   end if;
   if v='1' and br='0' then v<='0'; finish<='1'; end if;
   old:=pulse;
   exit when done='1';
  end loop;
  assert done='1' and count=13 and pulse='0' report "MIXED_SWEEP incomplete" severity failure;
  report "MIXED_SWEEP_PASS delay=" & integer'image(delay_ticks) & " boundary=" & integer'image(boundary_interval);
  action<='0'; step;
 end loop;
 -- Three forced refills without resetting ACTION or MFM history.
 finish<='0'; action<='1'; data_in<=x"03"; v<='0'; step;
 assert br='1' severity failure;
 v<='1'; step; v<='0';
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 6000 loop
  step; cycles:=cycles+1;
  assert fault='0' report "REPEAT_LFR fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=repeat_expected'length severity failure;
    assert cycles-last=repeat_expected(count-1)
     report "REPEAT_LFR spacing index=" & integer'image(count) &
      " expected=" & integer'image(repeat_expected(count-1)) &
      " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
   if count=8 or count=13 or count=20 then
    assert br='1' report "REPEAT_LFR not ready" severity failure;
    if count=13 then data_in<=x"03"; else data_in<=x"49"; end if;
    v<='1';
   end if;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "REPEAT_LFR width" severity failure;
  end if;
  if v='1' and br='0' then
   v<='0';
   if count>=20 then finish<='1'; end if;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=25 and pulse='0' report "REPEAT_LFR incomplete" severity failure;
 report "REPEAT_LFR_PASS transitions=" & integer'image(count);
 action<='0'; step;
 late_normal<=x"00"; early_normal<=x"00"; step; step; step; step;
 -- Continuous mixed MFM stream including four-cell intervals: independent fixed interval oracle.
 finish<='0'; action<='1'; data_in<=x"12"; v<='0';
 step; assert br='1' report "ZERO initial byte not ready" severity failure;
 v<='1'; wait for 1 ns;
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 4000 loop
  if v='1' and br='1' then
   step; cycles:=cycles+1;
   if data_in=x"12" then data_in<=x"1B";
   elsif data_in=x"1B" then data_in<=x"00";
   else v<='0'; finish<='1'; end if;
  else step; cycles:=cycles+1; end if;
  assert fault='0' report "ZERO unexpected fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=zero_expected'length report "ZERO extra transition" severity failure;
    assert cycles-last=zero_expected(count-1) report "ZERO spacing index=" & integer'image(count) & " expected=" & integer'image(zero_expected(count-1)) & " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "ZERO pulse width" severity failure;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=zero_expected'length+1 and pulse='0' report "ZERO incomplete" severity failure;
 report "ZERO_PASS transitions=" & integer'image(count);
 action<='0'; step;

 late_normal<=x"A7"; early_normal<=x"17"; step; step; step; step;
 -- Continuous mixed MFM stream including four-cell intervals: independent fixed interval oracle.
 finish<='0'; action<='1'; data_in<=x"12"; v<='0';
 step; assert br='1' report "ASYM initial byte not ready" severity failure;
 v<='1'; wait for 1 ns;
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 4000 loop
  if v='1' and br='1' then
   step; cycles:=cycles+1;
   if data_in=x"12" then data_in<=x"1B";
   elsif data_in=x"1B" then data_in<=x"00";
   else v<='0'; finish<='1'; end if;
  else step; cycles:=cycles+1; end if;
  assert fault='0' report "ASYM unexpected fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=asym_expected'length report "ASYM extra transition" severity failure;
    assert cycles-last=asym_expected(count-1) report "ASYM spacing index=" & integer'image(count) & " expected=" & integer'image(asym_expected(count-1)) & " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "ASYM pulse width" severity failure;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=asym_expected'length+1 and pulse='0' report "ASYM incomplete" severity failure;
 report "ASYM_PASS transitions=" & integer'image(count);
 action<='0'; step;
 time0_reg<=x"FF"; time1_reg<=x"FF"; late_normal<=x"F7"; early_normal<=x"07"; step; step; step; step;
 -- Continuous mixed MFM stream including four-cell intervals: independent fixed interval oracle.
 finish<='0'; action<='1'; data_in<=x"12"; v<='0';
 step; assert br='1' report "MIXED initial byte not ready" severity failure;
 v<='1'; wait for 1 ns;
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 1 to 16000 loop
  if v='1' and br='1' then
   step; cycles:=cycles+1;
   if data_in=x"12" then data_in<=x"1B";
   elsif data_in=x"1B" then data_in<=x"00";
   else v<='0'; finish<='1'; end if;
  else step; cycles:=cycles+1; end if;
  assert fault='0' report "MAX_TIMING unexpected fault" severity failure;
  if pulse='1' and old='0' then
   if count>0 then
    assert count<=max_expected'length report "MAX_TIMING extra transition" severity failure;
    assert cycles-last=max_expected(count-1) report "MAX_TIMING spacing index=" & integer'image(count) & " expected=" & integer'image(max_expected(count-1)) & " observed=" & integer'image(cycles-last) severity failure;
   end if;
   count:=count+1; last:=cycles;
  elsif pulse='0' and old='1' then
   assert cycles-last=2 report "MAX_TIMING pulse width" severity failure;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=max_expected'length+1 and pulse='0' report "MAX_TIMING incomplete" severity failure;
 report "MAX_TIMING_PASS transitions=" & integer'image(count);
 action<='0'; step;
 -- Characterize throughput without treating unsupported stress settings as qualified.
 late_normal<=x"00"; early_normal<=x"00";
 for reg_value in 0 to 28 loop
  time0_reg<=std_logic_vector(to_unsigned(reg_value,8));
  time1_reg<=std_logic_vector(to_unsigned(reg_value,8));
  finish<='0'; action<='0'; v<='0'; step; step; step; step;
  action<='1'; data_in<=x"00"; step;
  assert br='1' severity failure;
  v<='1'; step; v<='0'; finish<='1';
  count:=0; cycles:=0; last:=0; old:='0';
  for i in 1 to 1000 loop
   step; cycles:=cycles+1;
   exit when fault='1';
   if pulse='1' and old='0' then
    if count>0 then assert cycles-last=reg_value+4 report "MIN_TIMING spacing" severity failure; end if;
    count:=count+1; last:=cycles;
   elsif pulse='0' and old='1' then
    assert cycles-last=2 report "MIN_TIMING width" severity failure;
   end if;
   old:=pulse;
   exit when done='1';
  end loop;
  if fault='1' then
   report "MIN_TIMING_FAULT reg=" & integer'image(reg_value) & " transitions=" & integer'image(count);
  else
   assert done='1' and count=8 and pulse='0' report "MIN_TIMING incomplete" severity failure;
   report "MIN_TIMING_PASS reg=" & integer'image(reg_value);
  end if;
  if reg_value>=12 then assert fault='0' report "MIN_TIMING baseline throughput" severity failure; end if;
  action<='0'; step;
 end loop;
 report "pipeline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
