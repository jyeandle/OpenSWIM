library ieee;
use ieee.std_logic_1164.all;
-- Nominal free-running cell clock, not a data recovery PLL.
entity swim_iwm_cells is
 generic(SLOW_TICKS : positive := 64; FAST_TICKS : positive := 32);
 port(clk, reset, enable, fclk_tick, fast : in std_logic; cell_tick : out std_logic; divide8 : in std_logic := '1');
end;
architecture rtl of swim_iwm_cells is
 signal count : natural range 0 to SLOW_TICKS+FAST_TICKS := 0;
 signal last_divide8 : std_logic := '1';
 signal last_fast : std_logic := '0';
begin
 process(clk) variable period : positive; begin
 if rising_edge(clk) then
 cell_tick<='0';
 if fast='1' then period:=FAST_TICKS; else period:=SLOW_TICKS; end if;
 if divide8='0' then period:=period*7/8; end if;
 if reset='1' or enable='0' or fast/=last_fast or divide8/=last_divide8 then count<=0;
 elsif fclk_tick='1' then
 if count>=period-1 then count<=0; cell_tick<='1'; else count<=count+1; end if;
 end if;
 last_fast<=fast; last_divide8<=divide8;
 end if;
 end process;
end;
