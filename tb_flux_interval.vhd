library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_flux_interval is end;
architecture test of tb_flux_interval is
 signal clk:std_logic:='0';
 signal done:std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms:for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/host;
 signal fclk,rst,en,v:std_logic:='0';
 signal rd:std_logic:='1';
 signal n:natural range 0 to 2047;
 begin
 fclk<=not fclk after hp/2;
 dut:entity work.swim_flux_interval port map(clk,rst,en,fclk,rd,v,n);
 process
 procedure pulse is begin rd<='0'; wait for 100 ns; rd<='1'; end;
 begin
 rst<='1'; wait for 200 ns; rst<='0'; en<='1'; wait for 200 ns;
 for phase in 0 to 7 loop
 en<='0'; wait for 100 ns; en<='1';
 wait until rising_edge(fclk); wait for phase*hp/8;
 pulse;
 for cells in 2 to 4 loop
 wait for cells*16*hp-100 ns;
 rd<='0'; wait until v='1' for 90 ns;
 assert v='1' and abs(integer(n)-cells*32)<=1 report "half-FCLK interval mismatch" severity failure;
 rd<='1'; wait for 100 ns;
 -- Align next interval from the next independent seed.
 en<='0'; wait for 100 ns; en<='1';
 wait until rising_edge(fclk); wait for phase*hp/8; pulse;
 end loop;
 end loop;
 -- The last pulse seeded the interval counter. Exercise saturation.
 wait for 1100*hp;
 rd<='0'; wait until v='1' for 90 ns;
 assert v='1' and n=2047 report "interval saturation failed" severity failure;
 rd<='1'; wait for 100 ns;
 en<='0'; wait for 100 ns;
 assert n=0 and v='0' severity failure;
 en<='1'; wait for 100 ns;
 rd<='0'; wait for 100 ns;
 assert v='0' and n=0 report "first transition must not produce an interval" severity failure;
 rd<='1'; wait for 100 ns;
 rst<='1'; wait for 100 ns;
 assert n=0 and v='0' severity failure;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
