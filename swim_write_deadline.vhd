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
 variable t,d : unsigned(COUNTER_BITS-1 downto 0);
 variable r : natural range 0 to 255;
 begin
 if rising_edge(clk) then
 missed<='0';
 if rst='1' or action='0' then
 now_tick<=(others=>'0'); anchor<=(others=>'0'); pending<='0'; remaining<=0; anchored<='0';
 else
 t:=now_tick; r:=remaining;
 if tick='1' then
 t:=t+1; now_tick<=t;
 if r>0 then r:=r-1; end if;
 -- A queued deadline is strictly future at acceptance; time advances
 -- by exactly one tick, so equality detects its first arrival, including wrap.
 if pending='1' and t=deadline then
 pending<='0';
 if r>0 then missed<='1'; else r:=queued_width; end if;
 end if;
 end if;
 if request='1' and pending='0' then
 if anchored='0' then d:=t+to_unsigned(spacing,COUNTER_BITS);
 else d:=anchor+to_unsigned(spacing,COUNTER_BITS); end if;
 if spacing=0 or signed(d-t)<=0 then missed<='1';
 else deadline<=d; anchor<=d; anchored<='1'; pending<='1'; queued_width<=width_ticks; end if;
 end if;
 remaining<=r;
 end if;
 end if;
 end process;
end;
