library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_correction_path is end;
architecture test of tb_correction_path is
 signal clk:std_logic:='0';
 signal done:std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms:for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/host;
 signal fclk,rst,en,mv,mm,ready:std_logic:='0';
 signal rd:std_logic:='1';
 signal e,o:unsigned(7 downto 0);
 begin
 fclk<=not fclk after hp/2;
 dut:entity work.swim_correction_path port map(clk,rst,en,fclk,rd,mv,mm,x"00000000000000000000000003404038",e,o,ready);
 process
 procedure pulse is begin rd<='0'; wait for 100 ns; rd<='1'; end;
 begin
 rst<='1'; wait for 200 ns; rst<='0'; en<='1'; wait for 200 ns;
 wait until rising_edge(fclk); wait for hp/8; pulse;
 for i in 0 to 63 loop
 if i mod 2=0 then wait for 32*hp-100 ns; else wait for 33*hp-100 ns; end if;
 pulse;
 assert ready='0' severity failure;
 end loop;
 wait for 48*hp-100 ns; pulse;
 wait for 100 ns; assert ready='0' severity failure;
 mv<='1'; mm<='1'; wait for 100 ns; mv<='0';
 assert ready='1' and e=0 and o=8 report "combined correction mismatch" severity failure;
 en<='0'; wait for 100 ns;
 assert ready='0' and e=0 and o=8 severity failure;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
