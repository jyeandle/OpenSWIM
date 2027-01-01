library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_csls_pair_resolver is end;
architecture test of tb_csls_pair_resolver is
 constant nominal:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal clk:std_logic:='0';
 signal rst,en,fl,sub,a,h,accept,rv,r,amb,inv,c,cv:std_logic:='0';
 signal ks,kl:std_logic;
 signal x,y:natural range 0 to 2047:=0;
 signal p:std_logic_vector(127 downto 0):=nominal;
 signal cells,ref_cells:natural range 0 to 4;
 signal duration:natural range 0 to 259;
 signal rr,ra,ri:std_logic;
 type counts is array(0 to 3) of natural range 0 to 4;
 signal cx,cy:counts;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_pair_resolver port map(clk,rst,en,fl,sub,a,h,x,y,p,accept,rv,r,amb,inv,c,cv,cells,duration,ks,kl);
 oracle:entity work.swim_transition_resolve port map(p,h,x,y,ref_cells,rr,ra,ri);
 banks:for b in 0 to 3 generate
 function bitval(n:natural) return std_logic is
 begin if n=0 then return '0'; else return '1'; end if; end;
 begin
 ux:entity work.swim_transition_bounds port map(p,bitval(b/2),bitval(b mod 2),x,open,open,open,open,cx(b),open,open);
 uy:entity work.swim_transition_bounds port map(p,bitval(b/2),bitval(b mod 2),y,open,open,open,open,cy(b),open,open);
 end generate;
 process
 variable idx,j0,j1:natural;
 variable es,el:boolean;
 variable ec:natural range 0 to 4;
 variable er,ea,ei,expected:std_logic;
 variable corrections,ambiguities,invalids:natural:=0;
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 for history in 0 to 1 loop
 for assumption in 0 to 1 loop
 for i in 0 to 150 loop
 for j in 0 to 150 loop
 h<=std_logic'val(history+2); a<=std_logic'val(assumption+2);
 x<=i; y<=j; p<=nominal; sub<='1'; wait for 1 ns;
 assert accept='1' severity failure;
 ec:=ref_cells; er:=rr; ea:=ra; ei:=ri;
 idx:=history*2; j0:=0; j1:=0;
 if cx(idx)>2 then j0:=2; end if;
 if cx(idx+1)>2 then j1:=2; end if;
 es:=cx(idx)>0 and (cy(j0)=2 or cy(j0+1)=2);
 el:=cx(idx+1)>0 and (cy(j1)>2 or cy(j1+1)>2);
 expected:='0'; if assumption=1 and er='1' and ec=2 then expected:='1'; end if;
 tick;
 assert ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure;
 sub<='0'; x<=2047; y<=2047; p<=(others=>'0'); h<=not h; a<=not a;
 for stage in 1 to 3 loop
 tick; assert ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure;
 end loop;
 tick;
 assert rv='1' and cells=ec and r=er and amb=ea and inv=ei and c=expected severity failure;
 assert (ks='1')=es and (kl='1')=el severity failure;
 assert cv='0' severity failure;
 tick;
 assert ks='0' and kl='0' and rv='0' and c='0' and cv=expected severity failure;
 if expected='1' then assert duration=31 severity failure; corrections:=corrections+1;
 else assert duration=0 severity failure; end if;
 if ea='1' then ambiguities:=ambiguities+1; end if;
 if ei='1' then invalids:=invalids+1; end if;
 end loop;
 end loop;
 end loop;
 end loop;
 assert corrections>0 and invalids>0 severity failure;
 -- Cancel captured pair before resolution, then cancel a registered correction.
 for stage in 0 to 3 loop
 for mode in 0 to 2 loop
 p<=nominal; x<=63; y<=94; h<='0'; a<='1'; sub<='1'; tick; sub<='0';
 for j in 1 to stage loop tick; end loop;
 case mode is when 0=>rst<='1'; when 1=>en<='0'; when others=>fl<='1'; end case;
 tick; assert ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure;
 rst<='0'; en<='1'; fl<='0';
 for j in 1 to 6 loop tick;
 assert ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure;
 end loop;
 end loop;
 end loop;
 p<=nominal; x<=63; y<=94; h<='0'; a<='1'; sub<='1'; tick; sub<='0'; for stage in 1 to 4 loop tick; end loop;
 assert c='1' severity failure;
 fl<='1'; tick; assert cv='0' and duration=0 severity failure;
 -- Hold a competing request throughout the busy interval.
 fl<='0'; p<=nominal; x<=63; y<=94; h<='0'; a<='1'; sub<='1'; wait for 1 ns;
 assert accept='1' severity failure;
 tick;
 p<=(others=>'0'); x<=2047; y<=2047; h<='1'; a<='0';
 for stage in 1 to 4 loop
 wait for 1 ns; assert accept='0' severity failure;
 tick;
 if stage<4 then assert ks='0' and kl='0' and rv='0' and c='0' severity failure; end if;
 end loop;
 assert rv='1' and r='1' and cells=2 and c='1' severity failure;
 -- Once idle, the held request is eligible; withdraw before next edge.
 sub<='0'; tick;
 assert cv='1' and duration=31 severity failure;
 for j in 1 to 6 loop tick; assert ks='0' and kl='0' and rv='0' and c='0' and cv='0' severity failure; end loop;
 report "pair corrections=" & integer'image(corrections) & " ambiguous=" & integer'image(ambiguities) & " invalid=" & integer'image(invalids) severity note;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
