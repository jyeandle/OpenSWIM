library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_stream_tap is end;
architecture test of tb_transition_stream_tap is
 signal clk:std_logic:='0';
 signal rst,en,ht,tr,bt,pv,toff,a,h:std_logic:='0';
 signal p,dp:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal base,tap:std_logic_vector(4 downto 0);
 signal x,y:natural range 0 to 2047;
begin
 clk<=not clk after 5 ns;
 u0:entity work.swim_transition_stream port map(clk,rst,en,ht,tr,bt,p,base(4),base(3),base(2),base(1),base(0));
 u1:entity work.swim_transition_stream generic map(true) port map(clk,rst,en,ht,tr,bt,p,tap(4),tap(3),tap(2),tap(1),tap(0),pv,toff,a,h,x,y,dp);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; assert base=tap report "tap changed decode" severity failure; end;
 procedure origin is begin tr<='1'; wait for 1 ns; assert pv='0' severity failure; tick; tr<='0'; end;
 procedure interval(n:natural; expected:std_logic; prior:natural:=0) is
 begin
 ht<='1'; for i in 1 to n-1 loop tick; end loop;
 tr<='1'; wait for 1 ns; assert pv=expected severity failure;
 if expected='1' then assert x=prior and y=n and dp=p severity failure; end if;
 tick; tr<='0'; ht<='0';
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1'; bt<='1';
 for i in 1 to 5 loop tick; end loop;
 origin; interval(63,'0'); interval(94,'1',63); interval(63,'1',94);
 ht<='1'; for i in 1 to 140 loop tick; end loop;
 wait for 1 ns; assert toff='1' severity failure;
 tr<='1'; wait for 1 ns; assert pv='0' severity failure; tick;
 tr<='0'; ht<='0'; interval(63,'0'); interval(94,'1',63);
 en<='0'; tick; assert pv='0' and toff='0' severity failure;
 en<='1'; origin; interval(63,'0'); interval(94,'1',63);
 rst<='1'; tick; rst<='0';
 -- Dense transitions and parameter changes: compare all production outputs.
 for i in 0 to 511 loop
 ht<='1'; tr<='1'; if i mod 7=0 then bt<='0'; else bt<='1'; end if;
 if i mod 19=0 then p(55 downto 48)<=x"3B"; else p(55 downto 48)<=x"1B"; end if;
 tick;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
