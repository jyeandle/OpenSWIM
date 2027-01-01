library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_transition_resolve_pipe is end;
architecture test of tb_transition_resolve_pipe is
 signal clk:std_logic:='0';
 signal rst,en,sub,h,v,r,a,i,rr,ra,ri:std_logic:='0';
 signal x,y:natural range 0 to 2047:=0;
 signal c,rc:natural range 0 to 4;
 signal p:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_transition_resolve_pipe port map(clk,rst,en,sub,p,h,x,y,v,c,r,a,i);
 ref:entity work.swim_transition_resolve port map(p,h,x,y,rc,rr,ra,ri);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure check_pair is
 variable ec:natural; variable er,ea,ei:std_logic;
 begin
 wait for 1 ns; ec:=rc; er:=rr; ea:=ra; ei:=ri;
 sub<='1'; tick; sub<='0'; assert v='0' severity failure;
 tick; assert v='0' severity failure;
 tick; assert v='0' severity failure;
 tick; assert v='1' and c=ec and r=er and a=ea and i=ei severity failure;
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 for bank in 0 to 1 loop
 if bank=1 then p<=x"3B571B97404040401B1B2438104C4118"; end if;
 for hist in 0 to 1 loop
 h<=std_logic'val(hist+2);
 for j in 0 to 230 loop
 for k in 0 to 230 loop
 x<=j; y<=k; check_pair;
 end loop; end loop; end loop; end loop;
 p<=(others=>'1'); x<=1038; y<=1037; check_pair;
 x<=2047; y<=2047; check_pair;
 for stage in 0 to 2 loop
 for mode in 0 to 1 loop
 sub<='1'; tick; sub<='0';
 for j in 1 to stage loop tick; end loop;
 if mode=0 then rst<='1'; else en<='0'; end if;
 tick; assert v='0' severity failure;
 rst<='0'; en<='1';
 for j in 1 to 4 loop tick; assert v='0' severity failure; end loop;
 end loop; end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
