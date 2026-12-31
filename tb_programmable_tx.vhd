library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_programmable_tx is end;
architecture test of tb_programmable_tx is
 signal clk,rst,action,fclk,valid,req,finish,pop,pulse,fault,under,ok,done : std_logic := '0';
 signal pops,pulses : natural := 0;
 signal old : std_logic := '0';
begin
 clk<=not clk after 5 ns;
 fclk<=not fclk after 32 ns;
 dut: entity work.swim_programmable_tx port map(clk,rst,action,fclk,'0',x"00",valid,'0',req,x"3B571B97000000000000000000000000",pop,pulse,fault,under,ok,finish,done);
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
 report "programmable transmitter smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
