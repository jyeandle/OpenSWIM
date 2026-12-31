library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_timing is end;
architecture test of tb_write_timing is
 signal ln : std_logic_vector(7 downto 0):=x"97";
 signal en : std_logic_vector(7 downto 0):=x"57";
 signal p,q : natural range 2 to 4:=2;
 signal spacing : natural range 0 to 777;
 signal delay_ticks : natural range 0 to 30;
 signal valid : std_logic;
begin
 dut: entity work.swim_write_timing port map(ln,x"1B",en,x"3B",p,q,spacing,delay_ticks,valid);
 process begin
 wait for 1 ns; assert spacing=63 and delay_ticks=14 and valid='1' severity failure;
 p<=4; wait for 1 ns; assert spacing=63 and delay_ticks=18 severity failure;
 p<=2; q<=3; wait for 1 ns; assert spacing=94 and delay_ticks=10 severity failure;
 q<=4; wait for 1 ns; assert spacing=125 and delay_ticks=10 severity failure;
 p<=4; wait for 1 ns; assert delay_ticks=14 severity failure;
 en<=x"56"; wait for 1 ns; assert valid='0' severity failure;
 en<=x"87"; wait for 1 ns; assert valid='0' severity failure;
 report "tb_write_timing passed"; report "REGRESSION_PASS" severity note; std.env.finish;
 end process;
end;
