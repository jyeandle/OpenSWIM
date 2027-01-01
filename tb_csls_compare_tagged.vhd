library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_compare_tagged is end;
architecture test of tb_csls_compare_tagged is
 signal clk:std_logic:='0';
 signal reset,enable,flush,valid,rv:std_logic:='0';
 signal tag,rid,p:std_logic_vector(7 downto 0):=(others=>'0');
 signal x:natural range 0 to 2047:=0;
 signal n,k,rn,rk:natural range 0 to 4;
 signal f,rf:std_logic_vector(5 downto 0);
begin
 clk<=not clk after 5 ns;
 u:entity work.swim_csls_compare_tagged port map(clk,reset,enable,flush,valid,tag,30,48,28,47,p,x,rv,rid,n,k,f(5),f(4),f(3),f(2),f(1),f(0));
 r:entity work.swim_csls_threshold_compare port map(30,48,28,47,p,x,rn,rk,rf(5),rf(4),rf(3),rf(2),rf(1),rf(0));
 process
 type item is record v:std_logic; id:std_logic_vector(7 downto 0); n,k:natural; f:std_logic_vector(5 downto 0); end record;
 variable q0,q1,z:item:=('0',(others=>'0'),0,0,(others=>'0'));
 procedure step is
 begin
 wait for 1 ns; z:=(valid,tag,rn,rk,rf);
 wait until rising_edge(clk); wait for 1 ns;
 if reset='1' or enable='0' or flush='1' then
 assert rv='0' severity failure; q0.v:='0'; q1.v:='0';
 else
 assert rv=q1.v severity failure;
 if q1.v='1' then
 assert rid=q1.id and n=q1.n and k=q1.k and f=q1.f severity failure;
 end if;
 q1:=q0; q0:=z;
 end if;
 end;
 begin
 reset<='1'; step; reset<='0'; enable<='1'; valid<='1';
 for i in 0 to 65535 loop
 tag<=std_logic_vector(to_unsigned(i mod 256,8));
 p<=std_logic_vector(to_unsigned(i/256,8)); x<=(i*17) mod 401; step;
 end loop;
 for i in 0 to 1023 loop
 tag<=std_logic_vector(to_unsigned(i mod 256,8)); p<=std_logic_vector(to_unsigned((i*13) mod 256,8)); x<=i mod 401;
 if i mod 3=0 then valid<='0'; else valid<='1'; end if; step;
 end loop;
 valid<='0'; step; step; step;
 for mode in 0 to 2 loop
 for stage in 0 to 1 loop
 valid<='1'; tag<=x"FF"; step; valid<='0';
 if stage=1 then step; end if;
 case mode is when 0=>reset<='1'; when 1=>enable<='0'; when others=>flush<='1'; end case;
 step; reset<='0'; enable<='1'; flush<='0'; step; step;
 valid<='1'; tag<=x"00"; step; valid<='0'; step; step; step;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
