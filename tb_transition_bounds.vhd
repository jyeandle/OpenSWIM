library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_bounds is end;
architecture test of tb_transition_bounds is
 signal p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
 signal prev,nxt,narrow,wide : std_logic := '0';
 signal t,a,b,c,d : natural range 0 to 2047 := 0;
 signal cells : natural range 0 to 4;
begin
 dut: entity work.swim_transition_bounds port map(p,prev,nxt,t,a,b,c,d,cells,narrow,wide);
 process begin
 t<=63; wait for 1 ns; assert a=30 and b=80 and c=108 and d=139 and cells=2 severity failure;
 t<=94; wait for 1 ns; assert cells=3 severity failure;
 t<=125; wait for 1 ns; assert cells=4 severity failure;
 t<=29; wait for 1 ns; assert narrow='1' and cells=0 severity failure;
 t<=139; wait for 1 ns; assert wide='1' severity failure;
 prev<='1'; nxt<='1'; t<=81; wait for 1 ns; assert b=81 and c=110 and cells=3 severity failure;
 report "transition bounds PASS"; report "REGRESSION_PASS" severity note; std.env.finish;
 end process;
end;
