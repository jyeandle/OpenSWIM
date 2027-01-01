library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_csls_observer is end;
architecture test of tb_csls_observer is
 signal clk:std_logic:='0';
 signal rst,en,toff,sub,a,h,accept,drop,rv,r,amb,inv,c,cv:std_logic:='0';
 signal ks,kl:std_logic;
 signal x,y:natural range 0 to 2047:=0;
 signal p:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal cells:natural range 0 to 4;
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_observer port map(clk,rst,en,toff,sub,a,h,x,y,p,accept,drop,rv,r,amb,inv,c,cv,cells,duration,ks,kl);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure launch is begin
 x<=63; y<=94; a<='1'; h<='0'; sub<='1'; wait for 1 ns;
 assert accept='1' severity failure;
 tick; assert ks='0' and kl='0' and drop='0' and rv='0' severity failure;
 sub<='0';
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 launch;
 sub<='1'; x<=2047; y<=2047;
 for j in 1 to 4 loop
 wait for 1 ns; assert accept='0' severity failure;
 tick; assert drop='1' severity failure;
 end loop;
 assert ks='0' and kl='1' and rv='1' and r='1' and cells=2 and c='1' severity failure;
 sub<='0'; tick; assert drop='0' and cv='1' and duration=31 severity failure;
 for stage in 0 to 3 loop
 launch;
 for j in 1 to stage loop tick; end loop;
 toff<='1'; sub<='1'; tick;
 assert accept='0' and drop='0' and ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure;
 toff<='0'; sub<='0';
 for j in 1 to 6 loop tick; assert ks='0' and kl='0' and drop='0' and ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure; end loop;
 end loop;
 launch;
 for j in 1 to 4 loop tick; end loop;
 assert ks='0' and kl='1' and rv='1' and c='1' severity failure;
 toff<='1'; tick; assert cv='0' and duration=0 severity failure;
 toff<='0'; launch;
 for j in 1 to 4 loop tick; end loop;
 assert ks='0' and kl='1' and rv='1' and c='1' severity failure;
 tick; assert cv='1' and duration=31 severity failure;
 en<='0'; sub<='1'; tick; assert drop='0' and accept='0' severity failure;
 rst<='1'; tick; assert drop='0' severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
