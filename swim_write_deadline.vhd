library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental relative-deadline scheduler. One queued future transition.
-- Tick is an effective half-FCLK enable; width and spacing are in ticks.
entity swim_write_deadline is
 generic(COUNTER_BITS : positive := 32);
 port(clk,rst,action,tick,request : in std_logic;
      spacing : in natural range 0 to 807;
      width_ticks : in natural range 1 to 255;
      ready,pulse,missed : out std_logic;
      idle : out std_logic := '0';
      elapsed_ticks : out natural range 0 to 807 := 0);
end;
architecture rtl of swim_write_deadline is
 -- Relative scheduler: age saturates rather than aliasing after a long pause.
 signal age : natural range 0 to 807 := 0;
 signal age_next : natural range 0 to 807 := 1;
 signal countdown : natural range 0 to 807 := 0;
 signal pending,anchored : std_logic := '0';
 signal remaining : natural range 0 to 255 := 0;
 signal queued_width : natural range 1 to 255 := 1;
begin
 assert COUNTER_BITS>=11 report "Counter must accommodate spacing within half range" severity failure;
 -- Feedback is the registered age since the preceding emitted transition.
 -- Consumers must account for tick and request preparation latency.
 elapsed_ticks <= age;
 ready <= not pending when action='1' and rst='0' else '0';
 idle <= '1' when pending='0' and remaining=0 else '0';
 pulse <= '1' when remaining>0 and action='1' and rst='0' else '0';
 process(clk)
 variable a : natural range 0 to 807;
 variable r : natural range 0 to 255;
 begin
 if rising_edge(clk) then
 missed<='0';
 if rst='1' or action='0' then
 age<=0; age_next<=1; countdown<=0; pending<='0'; remaining<=0; anchored<='0';
 else
 a:=age; r:=remaining;
 if tick='1' then
 if r>0 then r:=r-1; end if;
 if pending='1' then
 if countdown=1 then
 countdown<=0; pending<='0'; a:=0; age_next<=1;
 if r>0 then missed<='1'; else r:=queued_width; end if;
 else countdown<=countdown-1; end if;
 else a:=age_next;
 if age_next<807 then age_next<=age_next+1; end if;
 end if;
 end if;
 if request='1' and pending='0' then
 if anchored='0' then a:=0; age_next<=1; end if;
 if spacing<=a then missed<='1';
 else countdown<=spacing-a; pending<='1'; anchored<='1'; queued_width<=width_ticks; end if;
 end if;
 age<=a; remaining<=r;
 end if;
 end if;
 end process;
end;
