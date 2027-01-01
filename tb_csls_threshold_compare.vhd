library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_threshold_compare is end;
architecture test of tb_csls_threshold_compare is
 signal p:std_logic_vector(7 downto 0);
 signal x:natural range 0 to 2047;
 signal n,c:natural range 0 to 4;
 signal nn,nw,cn,cw,ch,ec:std_logic;
 function classify(i,e:natural) return natural is
 begin
 if i<30 or i>=125+e then return 0;
 elsif i<78 then return 2;
 elsif i<78+e then return 3;
 else return 4; end if;
 end;
begin
 u:entity work.swim_csls_threshold_compare port map(30,48,28,47,p,x,n,c,nn,nw,cn,cw,ch,ec);
 process
 begin
 for k in 0 to 255 loop
 p<=std_logic_vector(to_unsigned(k,8));
 for i in 0 to 400 loop
 x<=i; wait for 1 ns;
 assert n=classify(i,28) and c=classify(i,k+4) severity failure;
 assert (ch='1')=(classify(i,28)/=classify(i,k+4)) severity failure;
 assert (nn='1')=(i<30) and (cn='1')=(i<30) severity failure;
 assert (nw='1')=(i>=153) and (cw='1')=(i>=129+k) severity failure;
 assert (ec='1')=((i>=153) xor (i>=129+k)) severity failure;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
