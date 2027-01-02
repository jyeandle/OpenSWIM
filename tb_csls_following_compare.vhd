library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_following_compare is end;
architecture test of tb_csls_following_compare is
 signal clk:std_logic:='0';
 signal rst,en,fl,sub,v,sc,lc,se,le:std_logic:='0';
 signal id,oid:std_logic_vector(7 downto 0):=(others=>'0');
 signal x:natural range 0 to 2047:=0;
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
 signal sn,sr,ln,lr:natural range 0 to 4;
 function classify(x,m,s,l,r:natural) return natural is
 begin
 if x<m then return 0; elsif x<m+s then return 2;
 elsif x<m+s+l then return 3; elsif x<m+s+l+r then return 4;
 else return 0; end if;
 end;
 function err(x,m,s,l,r:natural) return natural is
 begin
 if x<m then return 1; elsif x>=m+s+l+r then return 2; else return 0; end if;
 end;
begin
 clk<=not clk after 5 ns;
 u:entity work.swim_csls_following_compare port map(clk,rst,en,fl,sub,id,x,p,v,oid,sn,sr,ln,lr,sc,lc,se,le);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure check(k:natural) is
 variable i,c,a,b,d,e:natural;
 begin
 i:=k mod 2048; c:=k/2048+4;
 a:=classify(i,30,48,28,47); b:=classify(i,30,48,c,47);
 d:=classify(i,30,68,38,47); e:=classify(i,30,68,c,47);
 assert v='1' and oid=std_logic_vector(to_unsigned(k mod 256,8)) severity failure;
 assert sn=a and sr=b and ln=d and lr=e severity failure;
 assert (sc='1')=(a/=b) and (lc='1')=(d/=e) severity failure;
 assert (se='1')=(err(i,30,48,28,47)/=err(i,30,48,c,47)) severity failure;
 assert (le='1')=(err(i,30,68,38,47)/=err(i,30,68,c,47)) severity failure;
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 p(7 downto 0)<=x"18"; p(31 downto 24)<=x"2C"; p(23 downto 16)<=x"40";
 p(47 downto 40)<=x"18"; p(39 downto 32)<=x"22"; p(55 downto 48)<=x"2B";
 sub<='1';
 for k in 0 to 524287 loop
 x<=k mod 2048; id<=std_logic_vector(to_unsigned(k mod 256,8));
 p(63 downto 56)<=std_logic_vector(to_unsigned(k/2048,8));
 tick;
 if k>=2 then check(k-2); else assert v='0' severity failure; end if;
 end loop;
 sub<='0'; tick; check(524286); tick; check(524287); tick; assert v='0' severity failure;
 for mode in 0 to 2 loop
 for stage in 0 to 1 loop
 sub<='1'; tick; sub<='0';
 for j in 1 to stage loop tick; end loop;
 case mode is when 0=>rst<='1'; when 1=>en<='0'; when others=>fl<='1'; end case;
 tick; assert v='0' severity failure;
 rst<='0'; en<='1'; fl<='0';
 for j in 1 to 4 loop tick; assert v='0' severity failure; end loop;
 end loop;
 end loop;
 -- Maximum restored thresholds: 261, 520, 779, 1038.
 p<=(others=>'1');
 for boundary in 1 to 4 loop
  for offset in -1 to 1 loop
   x<=261+(boundary-1)*259+offset;
   id<=std_logic_vector(to_unsigned(boundary*3+offset,8));
   sub<='1'; tick; sub<='0'; tick; tick;
   assert v='1' and oid=id severity failure;
   assert sn=classify(x,261,259,259,259) and sr=sn and ln=sn and lr=sn severity failure;
   assert sc='0' and lc='0' and se='0' and le='0' severity failure;
   tick; assert v='0' severity failure;
  end loop;
 end loop;
 x<=2047; id<=x"FF"; sub<='1'; tick; sub<='0'; tick; tick;
 assert v='1' and oid=x"FF" and sn=0 and sr=0 and ln=0 and lr=0 severity failure;
 assert sc='0' and lc='0' and se='0' and le='0' severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
