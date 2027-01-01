library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_csls_stream_observer is end;
architecture test of tb_csls_stream_observer is
 signal clk:std_logic:='0';
 signal rst,en,toff,tr,a,h,acc,drop,rv,r,amb,inv,c,cv:std_logic:='0';
 signal m:natural range 0 to 2047:=0;
 constant nominal:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal p:std_logic_vector(127 downto 0):=nominal;
 signal cells:natural range 0 to 4;
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_stream_observer port map(clk,rst,en,toff,tr,a,h,m,p,acc,drop,rv,r,amb,inv,c,cv,cells,duration);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure launch is begin
 a<='1'; h<='0'; p<=nominal; tr<='1'; m<=0; tick;
 m<=63; tick; m<=94; tick;
 assert acc='1' and rv='0' severity failure;
 tr<='0';
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 launch;
 -- Change metadata immediately after capture, including on a competing pair.
 a<='0'; h<='1'; p<=(others=>'0'); tr<='1'; m<=2047; tick;
 tr<='0'; tick; assert drop='1' severity failure;
 for j in 3 to 5 loop tick; end loop;
 assert rv='1' and r='1' and cells=2 and c='1' severity failure;
 tick; assert cv='1' and duration=31 severity failure;
 for stage in 0 to 5 loop
 rst<='1'; tick; rst<='0'; launch;
 for j in 1 to stage loop tick; end loop;
 toff<='1'; tick; assert rv='0' and c='0' and cv='0' and drop='0' severity failure;
 toff<='0';
 for j in 1 to 7 loop tick; assert rv='0' and c='0' and cv='0' severity failure; end loop;
 end loop;
 -- Reacquire after timeout, without reset.
 launch;
 for j in 1 to 5 loop tick; end loop;
 assert rv='1' and r='1' and cells=2 and c='1' severity failure;
 tick; assert cv='1' and duration=31 severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
