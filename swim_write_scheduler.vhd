library ieee;
use ieee.std_logic_1164.all;
-- Single pending pulse. Input delay is relative to acceptance, in effective
-- half-FCLK ticks. Upstream must supply lookahead and absolute timing policy.
entity swim_write_scheduler is
 port(clk, rst, action, half_tick, divide2, request : in std_logic;
      delay_ticks : in natural range 0 to 807;
      width_ticks : in natural range 1 to 30;
      ready, pulse, collision : out std_logic);
end;
architecture rtl of swim_write_scheduler is
 signal pending, active, phase : std_logic := '0';
 signal remaining : natural range 0 to 807 := 0;
 signal width_saved : natural range 1 to 30 := 1;
begin
 ready <= action and not pending and not active and not rst;
 pulse <= active and action and not rst;
 process(clk)
 variable tick : boolean;
 begin
 if rising_edge(clk) then
 collision <= '0';
 if rst='1' or action='0' then
 pending<='0'; active<='0'; phase<='0'; remaining<=0;
 else
 tick := half_tick='1' and (divide2='0' or phase='1');
 if half_tick='1' then phase<=not phase; end if;
 if request='1' then
 if pending='1' or active='1' then collision<='1';
 else
 width_saved<=width_ticks;
 if delay_ticks=0 then active<='1'; remaining<=width_ticks;
 else pending<='1'; remaining<=delay_ticks; end if;
 end if;
 end if;
 if tick then
 if pending='1' then
 if remaining=1 then pending<='0'; active<='1'; remaining<=width_saved;
 else remaining<=remaining-1; end if;
 elsif active='1' then
 if remaining=1 then active<='0'; remaining<=0;
 else remaining<=remaining-1; end if;
 end if;
 end if;
 end if;
 end if;
 end process;
end;
