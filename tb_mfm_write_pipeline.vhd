library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_mfm_write_pipeline is end;
architecture test of tb_mfm_write_pipeline is
 signal clk,rst,action,v,finish,br,pulse,done,fault : std_logic := '0';
 signal late_normal : std_logic_vector(7 downto 0) := x"97";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_mfm_write_pipeline port map(clk,rst,action,'1',v,'0',finish,x"00",late_normal,x"1B",x"57",x"3B",2,br,pulse,done,fault);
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
 -- Inject inconsistent NORMAL nibbles, then recover without reset.
 finish<='0'; late_normal<=x"96"; step;
 action<='1'; v<='1'; step; v<='0';
 for i in 0 to 100 loop
  step; exit when fault='1';
  assert pulse='0' severity failure;
 end loop;
 assert fault='1' report "Invalid timing did not fault" severity failure;
 for i in 0 to 15 loop
  step; assert fault='1' and br='0' and pulse='0' severity failure;
 end loop;
 action<='0'; step; step;
 assert fault='0' and pulse='0' severity failure;
 late_normal<=x"97"; step;
 action<='1'; v<='1'; step; v<='0'; finish<='1';
 count:=0; cycles:=0; last:=0; old:='0';
 for i in 0 to 2000 loop
  step; cycles:=cycles+1;
  assert fault='0' severity failure;
  if pulse='1' and old='0' then
   if count>0 then assert cycles-last=63 severity failure; end if;
   count:=count+1; last:=cycles;
  end if;
  old:=pulse;
  exit when done='1';
 end loop;
 assert done='1' and count=8 and pulse='0' report "Fault recovery failed" severity failure;
 action<='0'; step;
 report "pipeline test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
