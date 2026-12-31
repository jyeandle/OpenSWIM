library ieee;
use ieee.std_logic_1164.all;
entity tb_ism_fifo is end;
architecture test of tb_ism_fifo is
 signal clk:std_logic:='0';
 signal reset,clear,push,pop,ov,un:std_logic:='0';
 signal din,dout:std_logic_vector(8 downto 0):=(others=>'0');
 signal n:natural range 0 to 2;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns;
 dut:entity work.swim_ism_fifo port map(clk,reset,clear,push,pop,din,dout,n,ov,un);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 reset<='1'; tick; reset<='0'; assert n=0 severity failure;
 push<='1'; din<='1'&x"A1"; tick; din<='0'&x"55"; tick;
 assert n=2 and dout=('1'&x"A1") severity failure;
 tick; assert ov='1' and n=2 severity failure;
 pop<='1'; din<='0'&x"77"; tick; assert n=2 and dout=('0'&x"55") severity failure;
 push<='0'; tick; assert n=1 and dout=('0'&x"77") severity failure;
 tick; assert n=0 severity failure; tick; assert un='1' severity failure;
 pop<='0'; push<='1'; tick; clear<='1'; tick; assert n=0 severity failure;
 report "FIFO tests passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
