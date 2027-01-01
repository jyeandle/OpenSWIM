library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental absolute-deadline scheduler. One queued future transition.
-- Tick is an effective half-FCLK enable; width and spacing are in ticks.
entity swim_write_deadline is
 generic(COUNTER_BITS : positive := 32);
 port(clk,rst,action,tick,request : in std_logic;
      spacing : in natural range 0 to 807;
      width_ticks : in natural range 1 to 255;
      ready,pulse,missed : out std_logic;
      idle : out std_logic := '0';
      capture_anchor : in std_logic := '0');
end;
architecture rtl of swim_write_deadline is
 -- Retain COUNTER_BITS for source compatibility. Elapsed time saturates
 -- at the largest legal interval, so stale anchors cannot wrap into validity.
 signal elapsed, countdown : natural range 0 to 807 := 0;
 signal fresh_anchor : std_logic := '0';
 signal saturated : std_logic := '0';
 signal pending, anchored : std_logic := '0';
 signal remaining : natural range 0 to 255 := 0;
 signal queued_width : natural range 1 to 255 := 1;
begin
 assert COUNTER_BITS>=11 severity failure;
 ready <= not pending when action='1' and rst='0' else '0';
 idle <= '1' when pending='0' and remaining=0 else '0';
 pulse <= '1' when remaining>0 and action='1' and rst='0' else '0';
 process(clk)
 variable age : natural range 0 to 807;
 variable r : natural range 0 to 255;
 begin
 if rising_edge(clk) then
 missed<='0';
 if rst='1' or action='0' then
 elapsed<=0; countdown<=0; pending<='0'; remaining<=0; anchored<='0'; fresh_anchor<='0'; saturated<='0';
 else
 age:=elapsed; r:=remaining;
 if tick='1' then
 if r>0 then r:=r-1; end if;
 if pending='1' then
 if countdown=1 then
 pending<='0'; countdown<=0; age:=0; saturated<='0';
 if remaining>1 then missed<='1'; else r:=queued_width; end if;
 else countdown<=countdown-1; end if;
 elsif anchored='1' then
 if age<807 then
 if age=806 then saturated<='1'; end if;
 age:=age+1;
 else fresh_anchor<='0'; end if;
 end if;
 end if;
 -- Capture the original first-descriptor acceptance edge independently.
 if capture_anchor='1' and anchored='0' and pending='0' then
 age:=0; anchored<='1'; fresh_anchor<='1'; saturated<='0';
 end if;
 if request='1' and pending='0' then
 fresh_anchor<='0';
 if anchored='0' then age:=0; end if;
 if fresh_anchor='1' and saturated='0' and spacing=age and tick='1' and spacing>0 then
 age:=0; saturated<='0';
 if remaining>1 then missed<='1'; else r:=width_ticks; end if;
 elsif spacing<=age then missed<='1';
 else countdown<=spacing-age; anchored<='1'; pending<='1'; queued_width<=width_ticks; end if;
 end if;
 elapsed<=age; remaining<=r;
 end if;
 end if;
 end process;
end;
