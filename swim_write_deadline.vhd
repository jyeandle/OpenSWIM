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
      idle : out std_logic := '0');
end;
architecture rtl of swim_write_deadline is
 signal now_tick,anchor,deadline : unsigned(COUNTER_BITS-1 downto 0) := (others=>'0');
 -- Age is valid whenever an anchored deadline has been serviced.
 signal age : unsigned(COUNTER_BITS-1 downto 0) := (others=>'0');
 -- Registered lookahead removes tick increment from acceptance path.
 signal age_next, time_next : unsigned(COUNTER_BITS-1 downto 0) := to_unsigned(1,COUNTER_BITS);
 signal pending : std_logic := '0';
 signal remaining : natural range 0 to 255 := 0;
 signal queued_width : natural range 1 to 255 := 1;
 signal anchored : std_logic := '0';
begin
 assert COUNTER_BITS>=11 report "Counter must accommodate spacing within half range" severity failure;
 ready <= not pending when action='1' and rst='0' else '0';
 idle <= '1' when pending='0' and remaining=0 else '0';
 pulse <= '1' when remaining>0 and action='1' and rst='0' else '0';
 process(clk)
 variable t,d,elapsed,a : unsigned(COUNTER_BITS-1 downto 0);
 variable r : natural range 0 to 255;
 begin
 if rising_edge(clk) then
 missed<='0';
 if rst='1' or action='0' then
 age_next<=to_unsigned(1,COUNTER_BITS); time_next<=to_unsigned(1,COUNTER_BITS);
 age<=(others=>'0'); now_tick<=(others=>'0'); anchor<=(others=>'0'); pending<='0'; remaining<=0; anchored<='0';
 else
 t:=now_tick; r:=remaining; a:=age;
 if tick='1' then
 t:=time_next; now_tick<=t; time_next<=time_next+1;
 a:=age_next; age_next<=age_next+1;
 if r>0 then r:=r-1; end if;
 -- A queued deadline is strictly future at acceptance; time advances
 -- by exactly one tick, so equality detects its first arrival, including wrap.
 if pending='1' and t=deadline then
 pending<='0'; a:=(others=>'0'); age_next<=to_unsigned(1,COUNTER_BITS);
 if r>0 then missed<='1'; else r:=queued_width; end if;
 end if;
 end if;
 if request='1' and pending='0' then
 if anchored='0' then
 d:=t+to_unsigned(spacing,COUNTER_BITS);
 elapsed:=(others=>'0');
 else
 d:=anchor+to_unsigned(spacing,COUNTER_BITS);
 elapsed:=a;
 end if;
 -- Modular identity: d-t = spacing-elapsed. Compare the modular
 -- elapsed value against the two boundaries of the valid half range.
 if spacing=0 or
 (elapsed(COUNTER_BITS-1)='0' and elapsed(COUNTER_BITS-2 downto 0)>=to_unsigned(spacing,COUNTER_BITS-1)) or
 (elapsed(COUNTER_BITS-1)='1' and elapsed(COUNTER_BITS-2 downto 0)<=to_unsigned(spacing,COUNTER_BITS-1)) then missed<='1';
 else deadline<=d; anchor<=d; anchored<='1'; pending<='1'; queued_width<=width_ticks; end if;
 end if;
 remaining<=r; age<=a;
 end if;
 end if;
 end process;
end;
