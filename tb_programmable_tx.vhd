library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_programmable_tx is end;
architecture test of tb_programmable_tx is
 signal clk,rst,action,fclk,valid,req,finish,pop,pulse,fault,under,ok,done : std_logic := '0';
 signal half_period : time := 32 ns;
 signal divider : std_logic := '0';
 signal params : std_logic_vector(127 downto 0) := x"3B571B97000000000000000000000000";
 signal pops,pulses : natural := 0;
 signal old : std_logic := '0';
begin
 clk<=not clk after 5208 ps;
 process begin wait for half_period; fclk<=not fclk; end process;
 dut: entity work.swim_programmable_tx port map(clk,rst,action,fclk,divider,x"00",valid,'0',req,params,pop,pulse,fault,under,ok,finish,done);
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' then pops<=0; pulses<=0; old<='0';
 else
 if pop='1' then pops<=pops+1; end if;
 if pulse='1' and old='0' then pulses<=pulses+1; end if;
 old<=pulse;
 end if;
 end if;
 end process;
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable interval_time,last_rise : time;
 variable count : natural;
 variable prior : std_logic;
 begin
 rst<='1'; step; rst<='0'; action<='1'; valid<='1';
 while pops=0 loop step; end loop;
 valid<='0'; finish<='1';
 while done='0' loop step; assert fault='0' and under='0' severity failure; end loop;
 step;
 assert pops=1 and pulses=8 and pulse='0' report "single-byte drain" severity failure;
 action<='0'; step; assert done='0' and pulse='0' severity failure;
 rst<='1'; step; rst<='0'; finish<='0'; action<='1'; valid<='1'; req<='1'; step; req<='0';
 while pops=0 loop step; end loop;
 valid<='0'; finish<='1';
 while done='0' loop step; assert fault='0' and under='0' severity failure; end loop;
 step;
 assert pops=1 and pulses>8 and pulse='0' report "CRC drain smoke test" severity failure;
 action<='0'; step; assert pulse='0' and done='0' severity failure;
 -- Starvation recovery without global reset.
 finish<='0'; valid<='0'; action<='1';
 for i in 0 to 20000 loop
  step; exit when under='1';
  assert fault='0' and pop='0' and pulse='0' severity failure;
 end loop;
 assert under='1' report "Starvation watchdog did not expire" severity failure;
 valid<='1';
 for i in 0 to 15 loop
  step; assert under='1' and pop='0' and pulse='0' severity failure;
 end loop;
 action<='0'; step; assert under='0' and fault='0' severity failure;
 action<='1';
 block_restart: for i in 0 to 100 loop
  step; exit block_restart when pops=2;
 end loop block_restart;
 assert pops=2 report "Restart failed to accept byte" severity failure;
 valid<='0'; finish<='1';
 for i in 0 to 20000 loop
  step; assert fault='0' and under='0' severity failure;
  exit when done='1';
 end loop;
 assert done='1' and pulse='0' report "Restart failed to drain" severity failure;
 action<='0'; step;
 -- Actual platform FCLK ratios at approximately 96 MHz system clock.
 for platform in 0 to 1 loop
  if platform=0 then half_period<=31914 ps; else half_period<=34921 ps; end if;
  for div in 0 to 1 loop
   for setting in 0 to 1 loop
    action<='0'; finish<='0'; valid<='0'; rst<='1'; step; rst<='0';
    if div=0 then divider<='0'; else divider<='1'; end if;
    if setting=0 then params<=x"00000000000000000000000000000000"; interval_time:=4*half_period*(div+1);
    else params<=x"3B571B97000000000000000000000000"; interval_time:=63*half_period*(div+1); end if;
    step; step; action<='1'; valid<='1';
    count:=0; prior:='0'; last_rise:=0 ns;
    for i in 1 to 20000 loop
     step;
     assert fault='0' and under='0' report "PLATFORM_TX fault" severity failure;
     if pops=1 then valid<='0'; finish<='1'; end if;
     if pulse='1' and prior='0' then
      if count>0 then assert abs(now-last_rise-interval_time)<=11 ns report "PLATFORM_TX spacing" severity failure; end if;
      last_rise:=now; count:=count+1;
     elsif pulse='0' and prior='1' then
      assert abs(now-last_rise-2*half_period*(div+1))<=11 ns report "PLATFORM_TX width" severity failure;
     end if;
     prior:=pulse;
     exit when done='1';
    end loop;
    assert done='1' and count=8 and pops=1 and pulse='0' report "PLATFORM_TX drain" severity failure;
    report "PLATFORM_TX_PASS platform=" & integer'image(platform) & " divide=" & integer'image(div) & " setting=" & integer'image(setting);
   end loop;
  end loop;
 end loop;
 action<='0'; step;
 report "programmable transmitter smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
