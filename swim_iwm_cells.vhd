library ieee;
use ieee.std_logic_1164.all;
-- Nominal free-running cell clock, not a data recovery PLL.
entity swim_iwm_cells is
 generic(SLOW_TICKS : positive := 64; FAST_TICKS : positive := 32);
 port(clk, reset, enable, fclk_tick, fast : in std_logic; cell_tick : out std_logic; divide8 : in std_logic := '1'; restart_phase : in std_logic := '0');
end;
architecture rtl of swim_iwm_cells is
 signal count : natural range 0 to SLOW_TICKS+FAST_TICKS := 0;
 signal last_divide8 : std_logic := '1';
 signal last_fast : std_logic := '0';
begin
 process(clk) variable expired : boolean; begin
 if rising_edge(clk) then
 cell_tick<='0';
 -- Constant terminal comparisons avoid a synthesized variable multiplier.
 if fast='1' then
  if divide8='1' then expired:=count>=FAST_TICKS-1;
  else expired:=count>=FAST_TICKS*7/8-1; end if;
 else
  if divide8='1' then expired:=count>=SLOW_TICKS-1;
  else expired:=count>=SLOW_TICKS*7/8-1; end if;
 end if;
 if restart_phase='1' or reset='1' or enable='0' or fast/=last_fast or divide8/=last_divide8 then count<=0;
 elsif fclk_tick='1' then
 if expired then count<=0; cell_tick<='1'; else count<=count+1; end if;
 end if;
 last_fast<=fast; last_divide8<=divide8;
 end if;
 end process;
end;
