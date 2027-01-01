library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_csls_pair_capture is end;
architecture test of tb_csls_pair_capture is
 signal clk:std_logic:='0';
 signal rst,en,toff,tr,v:std_logic:='0';
 signal m,x,y:natural range 0 to 2047:=0;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_pair_capture port map(clk,rst,en,toff,tr,m,v,x,y);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure pulse(n:natural; expected:std_logic; a,b:natural:=0) is
 begin
 m<=n; tr<='1'; tick; assert v=expected severity failure;
 if expected='1' then assert x=a and y=b severity failure; end if;
 tr<='0'; tick; assert v='0' severity failure;
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 pulse(2047,'0'); pulse(0,'0'); pulse(1,'1',0,1);
 for i in 2 to 2047 loop pulse(i,'1',i-1,i); end loop;
 -- Timeout without transition discards both origin and pending interval.
 toff<='1'; tick; assert v='0' severity failure; toff<='0';
 pulse(99,'0'); pulse(42,'0'); pulse(73,'1',42,73);
 -- Coincident transition is a fresh origin, not a completed interval.
 toff<='1'; tr<='1'; m<=2047; tick; assert v='0' severity failure;
 toff<='0'; tr<='0'; tick;
 pulse(12,'0'); pulse(34,'1',12,34);
 -- Adjacent clock transitions retain overlapping pairs.
 tr<='1'; m<=56; tick; assert v='1' and x=34 and y=56 severity failure;
 m<=78; tick; assert v='1' and x=56 and y=78 severity failure;
 en<='0'; tick; assert v='0' severity failure;
 en<='1'; tr<='0'; tick; pulse(9,'0'); pulse(10,'0'); pulse(11,'1',10,11);
 rst<='1'; tr<='1'; tick; assert v='0' severity failure;
 rst<='0'; tr<='0'; tick; pulse(1,'0'); pulse(2,'0'); pulse(3,'1',2,3);
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
