library ieee;
use ieee.std_logic_1164.all;
-- Experimental interval pipeline. Input pulses already synchronized.
entity swim_transition_stream is
 port(clk, reset, enable, half_tick, transition, bit_tick : in std_logic;
      params : in std_logic_vector(127 downto 0);
      bit_valid, bit_value, narrow_error, wide_error, overrun : out std_logic);
end;
architecture rtl of swim_transition_stream is
 signal elapsed, pending : natural range 0 to 2047 := 0;
 signal seen, have_pending, previous_long, next_long : std_logic := '0';
 signal cells : natural range 0 to 4;
 signal narrow, wide : std_logic;
 signal boundary23 : natural range 0 to 2047;
 signal remaining : natural range 0 to 4 := 0;
 signal measured : natural range 0 to 2047;
 signal seed_boundary : natural range 0 to 2047;
begin
 measured <= elapsed+1 when half_tick='1' and elapsed<2047 else elapsed;
 -- Seed lookahead classification with history-independent SS threshold.
 seed: entity work.swim_transition_bounds port map(params,'0','0',measured,open,seed_boundary,open,open,open,open,open);
 next_long <= '1' when measured>=seed_boundary else '0';
 classify: entity work.swim_transition_bounds port map(params,previous_long,next_long,pending,open,boundary23,open,open,cells,narrow,wide);
 process(clk)
 variable r : natural range 0 to 4;
 begin
 if rising_edge(clk) then
 bit_valid<='0'; bit_value<='0'; narrow_error<='0'; wide_error<='0'; overrun<='0';
 if reset='1' or enable='0' then
 elapsed<=0; pending<=0; seen<='0'; have_pending<='0'; previous_long<='0'; remaining<=0;
 else
 r:=remaining;
 if bit_tick='1' and r>0 then
 bit_valid<='1'; if r=1 then bit_value<='1'; end if; r:=r-1;
 end if;
 if half_tick='1' then elapsed<=measured; end if;
 if transition='1' then
 elapsed<=0;
 if seen='1' then
 if have_pending='1' then
 narrow_error<=narrow; wide_error<=wide;
 if cells>0 then
 if r=0 then r:=cells; else overrun<='1'; end if;
 if cells=2 then previous_long<='0'; else previous_long<='1'; end if;
 else previous_long<='0'; end if;
 end if;
 pending<=measured; have_pending<='1';
 end if;
 seen<='1';
 end if;
 remaining<=r;
 end if;
 end if;
 end process;
end;
