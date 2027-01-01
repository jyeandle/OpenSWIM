library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_threshold_candidate is end;
architecture test of tb_csls_threshold_candidate is
 signal csls:std_logic_vector(7 downto 0);
 signal corrected,narrow,wide:std_logic;
 signal x:natural range 0 to 2047;
 signal b,c,d:natural range 0 to 1036;
 signal cells:natural range 0 to 4;
 signal mb,mc,md:natural range 0 to 1036;
 signal mcell:natural range 0 to 4;
 signal mn,mw:std_logic;
 signal mx:natural range 0 to 2047:=0;
begin
 m:entity work.swim_csls_threshold_candidate port map(259,259,259,259,x"FF",'1',mx,mb,mc,md,mcell,mn,mw);
 u:entity work.swim_csls_threshold_candidate port map(30,48,28,47,csls,corrected,x,b,c,d,cells,narrow,wide);
 process
 variable e,kc:natural;
 begin
 for mode in 0 to 1 loop
 corrected<=std_logic'val(mode+2);
 for k in 0 to 255 loop
 csls<=std_logic_vector(to_unsigned(k,8));
 if mode=0 then e:=28; else e:=k+4; end if;
 for i in 0 to 400 loop
 x<=i; wait for 1 ns;
 assert b=78 and c=78+e and d=125+e severity failure;
 if i<30 or i>=125+e then kc:=0;
 elsif i<78 then kc:=2;
 elsif i<78+e then kc:=3;
 else kc:=4; end if;
 assert cells=kc severity failure;
 assert (narrow='1')=(i<30) and (wide='1')=(i>=125+e) severity failure;
 end loop;
 end loop;
 end loop;
 for i in 0 to 2047 loop
 mx<=i; wait for 1 ns;
 assert mb=518 and mc=777 and md=1036 severity failure;
 assert (mn='1')=(i<259) and (mw='1')=(i>=1036) severity failure;
 if i<259 or i>=1036 then kc:=0;
 elsif i<518 then kc:=2;
 elsif i<777 then kc:=3;
 else kc:=4; end if;
 assert mcell=kc severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
