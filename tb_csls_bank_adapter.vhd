library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_bank_adapter is end;
architecture test of tb_csls_bank_adapter is
 signal clk:std_logic:='0';
 signal rst,en,fl,ac,rv,r,c,ks,kl,h,v:std_logic:='0';
 signal id,oid,cs:std_logic_vector(7 downto 0):=(others=>'0');
 signal x,ox:natural range 0 to 2047:=0;
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
 signal m:natural range 0 to 261;
 signal s,l,rpt:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 u:entity work.swim_csls_bank_adapter port map(clk,rst,en,fl,ac,rv,r,c,ks,kl,h,id,x,p,v,oid,ox,m,s,l,rpt,cs);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable q:std_logic_vector(127 downto 0);
 variable b,sv,lv:natural;
 begin
 rst<='1'; tick; rst<='0'; en<='1';
 for k in 0 to 255 loop
 for hist in 0 to 1 loop
 for mask in 0 to 15 loop
 q:=(others=>'0');
 for j in 0 to 15 loop q(j*8+7 downto j*8):=std_logic_vector(to_unsigned((k+j*17) mod 256,8)); end loop;
 p<=q; h<=std_logic'val(hist+2); id<=std_logic_vector(to_unsigned(k,8)); x<=k*8; ac<='1'; tick;
 ac<='0'; p<=(others=>'0'); h<=not h; id<=not id; x<=2047;
 rv<='1'; r<=std_logic'val((mask/8)+2); c<=std_logic'val((mask/4 mod 2)+2);
 ks<=std_logic'val((mask/2 mod 2)+2); kl<=std_logic'val((mask mod 2)+2);
 wait for 1 ns;
 assert (v='1')=(mask=13 or mask=14) severity failure;
 if v='1' then
 b:=hist*2+mask mod 2;
 case b is
 when 0=>sv:=3; lv:=5;
 when 1=>sv:=2; lv:=4;
 when 2=>sv:=9; lv:=11;
 when others=>sv:=8; lv:=10;
 end case;
 assert oid=std_logic_vector(to_unsigned(k,8)) and ox=k*8 severity failure;
 assert m=k+6 and s=(k+sv*17) mod 256+4 and l=(k+lv*17) mod 256+4 severity failure;
 assert rpt=(k+6*17) mod 256+4 and cs=q(63 downto 56) severity failure;
 end if;
 tick; assert v='0' severity failure; rv<='0';
 end loop; end loop; end loop;
 -- Replace a consumed transaction on the same edge.
 p<=(others=>'1'); id<=x"FF"; x<=1037; h<='0'; ac<='1'; tick;
 rv<='1'; r<='1'; c<='1'; ks<='1'; kl<='0'; id<=x"00"; x<=261; p<=(others=>'0');
 wait for 1 ns; assert v='1' and oid=x"FF" and m=261 and s=259 and l=259 and rpt=259 severity failure;
 tick; ac<='0'; wait for 1 ns; assert v='1' and oid=x"00" and ox=261 and m=6 severity failure;
 tick; rv<='0';
 for mode in 0 to 2 loop
 ac<='1'; tick; ac<='0';
 case mode is when 0=>rst<='1'; when 1=>en<='0'; when others=>fl<='1'; end case;
 rv<='1'; wait for 1 ns; assert v='0' severity failure; tick;
 rst<='0'; en<='1'; fl<='0'; wait for 1 ns; assert v='0' severity failure; rv<='0'; tick;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
