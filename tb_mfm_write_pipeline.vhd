library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_mfm_write_pipeline is end;
architecture test of tb_mfm_write_pipeline is
 signal clk,rst,action,v,finish,br,pulse,done,fault : std_logic := '0';
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_mfm_write_pipeline port map(clk,rst,action,'1',v,'0',finish,x"00",x"97",x"1B",x"57",x"3B",2,br,pulse,done,fault);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable count,cycles,last : natural := 0;
 variable old : std_logic := '0';
 begin
 rst<='1'; step; rst<='0'; action<='1'; v<='1'; step; v<='0'; finish<='1';
 while done='0' loop
 step; cycles:=cycles+1;
 assert fault='0' severity failure;
 if pulse='1' and old='0' then
 if count>0 then assert cycles-last=63 report "transition spacing" severity failure; end if;
 count:=count+1; last:=cycles;
 end if;
 old:=pulse;
 end loop;
 assert count=8 and pulse='0' severity failure;
 action<='0'; step; assert pulse='0' and done='0' severity failure;
 report "pipeline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
