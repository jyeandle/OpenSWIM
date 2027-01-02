library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_dual_compare is end;
architecture test of tb_csls_dual_compare is
 constant nominal:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal clk:std_logic:='0';
 signal rst,en,fl,sub,a,h,ac,drop,v,nn,nw,cn,cw,ch,ech:std_logic:='0';
 signal x,y:natural range 0 to 2047:=0;
 signal p:std_logic_vector(127 downto 0):=nominal;
 signal id:std_logic_vector(7 downto 0);
 signal sn,sr,ln,lr:natural range 0 to 4;
 signal sch,lch,se,le,aligned:std_logic;
 signal nc,cc:natural range 0 to 4;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_dual_compare port map(clk,rst,en,fl,sub,a,h,x,y,p,ac,drop,v,id,nc,cc,nn,nw,cn,cw,ch,ech,sn,sr,ln,lr,sch,lch,se,le,aligned);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure launch is begin
 x<=63; y<=94; p<=nominal; p(63 downto 56)<=x"00"; a<='1'; h<='0'; sub<='1'; wait for 1 ns;
 assert ac='1' severity failure;
 tick; assert aligned='1' and v='0' and drop='0' severity failure;
 sub<='0'; p<=(others=>'1'); x<=2047; y<=2047; h<='1'; a<='0';
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 for k in 0 to 257 loop
 launch;
 sub<='1';
 for j in 1 to 6 loop
 tick; assert v='0' severity failure;
 if j<=4 then assert drop='1' severity failure; end if;
 sub<='0' when j=4 else sub;
 end loop;
 tick;
 assert v='1' and id=std_logic_vector(to_unsigned(k mod 256,8)) severity failure;
 assert aligned='1' and sn=3 and sr=4 and ln=3 and lr=4 and sch='1' and lch='1' and se='0' and le='0' severity failure;
 assert nc=2 and cc=2 and nn='0' and nw='0' and cn='0' and cw='0' and ch='0' and ech='0' severity failure;
 tick; assert v='0' severity failure;
 end loop;
 for mode in 0 to 2 loop
 for stage in 0 to 6 loop
 launch;
 for j in 1 to stage loop tick; assert v='0' severity failure; end loop;
 case mode is when 0=>rst<='1'; when 1=>en<='0'; when others=>fl<='1'; end case;
 tick; assert v='0' severity failure;
 rst<='0'; en<='1'; fl<='0';
 for j in 1 to 8 loop tick; assert v='0' severity failure; end loop;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
