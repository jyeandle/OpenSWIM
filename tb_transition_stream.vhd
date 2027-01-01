library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_stream is end;
architecture test of tb_transition_stream is
 signal clk : std_logic := '0';
 signal rst, tr, bt, valid, value, narrow, wide, overrun : std_logic := '0';
 constant p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_transition_stream port map(clk,rst,'1','1',tr,bt,p,valid,value,narrow,wide,overrun);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure pulse is begin tr<='1'; step; tr<='0'; end;
 procedure gap(n:natural) is begin for i in 1 to n-1 loop step; end loop; pulse; end;
 procedure check_bits(n:natural) is begin
 step; step; bt<='1'; for i in 1 to n loop step; assert valid='1' severity failure;
 if i=n then assert value='1' severity failure; else assert value='0' severity failure; end if;
 end loop; bt<='0'; end;
 begin
 rst<='1'; step; rst<='0'; pulse; gap(63); gap(94); check_bits(2);
 -- Four output clock steps are included in the next measured interval only as elapsed time.
 gap(121); check_bits(3);
 gap(58); check_bits(4);
 report "transition stream PASS"; report "REGRESSION_PASS" severity note; std.env.finish;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
