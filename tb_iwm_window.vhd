library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_window is end;
architecture test of tb_iwm_window is
 signal clk : std_logic := '0';
 signal rst,en,tick,win : std_logic := '0';
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_window port map(clk,rst,en,tick,win);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; step; assert win='0' severity failure;
 for session in 1 to 2 loop
  en<='1'; step;
  for n in 0 to 31 loop
   if n mod 8<4 then assert win='1' severity failure;
   else assert win='0' severity failure; end if;
   for k in 1 to 3 loop step; end loop;
   tick<='1'; step; tick<='0';
  end loop;
  en<='0'; step; assert win='0' severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
