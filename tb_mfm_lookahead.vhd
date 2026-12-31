library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_mfm_lookahead is end;
architecture test of tb_mfm_lookahead is
 signal clk,rst,action,v,finish,br,pr,pv,done,fault : std_logic := '0';
 signal a,b : natural range 2 to 4;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_mfm_lookahead port map(clk,rst,action,v,'0',finish,x"00",br,pr,pv,a,b,done,fault);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable count : natural := 0;
 begin
 rst<='1'; step; rst<='0'; action<='1'; v<='1'; step; v<='0'; finish<='1';
 while pv='0' loop step; end loop;
 for i in 1 to 4 loop step; assert pv='1' and a=2 and b=2 severity failure; end loop;
 pr<='1';
 while done='0' loop
 if pv='1' then assert a=2 and b=2 severity failure; count:=count+1; end if;
 step;
 end loop;
 assert count=7 and fault='0' severity failure;
 action<='0'; step; assert pv='0' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
