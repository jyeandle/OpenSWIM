library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_resolve is end;
architecture test of tb_transition_resolve is
 constant p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
 signal a,b : natural range 0 to 2047 := 63;
 signal cells : natural range 0 to 4;
 signal ok,amb,bad : std_logic;
begin
 dut: entity work.swim_transition_resolve port map(p,'0',a,b,cells,ok,amb,bad);
 process begin
 wait for 10 ns; assert ok='1' and cells=2 severity failure;
 a<=94; wait for 10 ns; assert ok='1' and cells=3 severity failure;
 a<=125; wait for 10 ns; assert ok='1' and cells=4 severity failure;
 a<=1; wait for 10 ns; assert bad='1' and cells=0 severity failure;
 b<=2047; a<=63; wait for 10 ns; assert bad='1' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
