library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_compare_pipe is end;
architecture test of tb_csls_compare_pipe is
 signal clk:std_logic:='0';
 signal reset,enable,valid,rv:std_logic:='0';
 signal a:natural range 0 to 261:=0;
 signal b,c,d:natural range 0 to 259:=0;
 signal p:std_logic_vector(7 downto 0):=(others=>'0');
 signal x:natural range 0 to 2047:=0;
 signal n,k,rn,rk:natural range 0 to 4;
 signal flags,rf:std_logic_vector(5 downto 0);
begin
 clk<=not clk after 5 ns;
 ref:entity work.swim_csls_threshold_compare port map(a,b,c,d,p,x,rn,rk,rf(5),rf(4),rf(3),rf(2),rf(1),rf(0));
 dut:entity work.swim_csls_compare_pipe port map(clk,reset,enable,valid,a,b,c,d,p,x,rv,n,k,flags(5),flags(4),flags(3),flags(2),flags(1),flags(0));
 process
 type item is record v:std_logic; n,k:natural; f:std_logic_vector(5 downto 0); end record;
 variable q0,q1,now_item:item:=('0',0,0,(others=>'0'));
 procedure step is
 begin
 wait for 1 ns;
 now_item:=(valid,rn,rk,rf);
 wait until rising_edge(clk); wait for 1 ns;
 if reset='1' or enable='0' then
 assert rv='0' severity failure;
 q0.v:='0'; q1.v:='0';
 else
 assert rv=q1.v report "valid latency mismatch" severity failure;
 if q1.v='1' then
 assert n=q1.n and k=q1.k and flags=q1.f report "comparison mismatch" severity failure;
 end if;
 q1:=q0; q0:=now_item;
 end if;
 end procedure;
 begin
 reset<='1'; step; reset<='0'; enable<='1'; valid<='1';
 a<=30; b<=48; c<=28; d<=47;
 for j in 0 to 255 loop
 for i in 0 to 400 loop
 p<=std_logic_vector(to_unsigned(j,8)); x<=i; step;
 end loop;
 end loop;
 for i in 0 to 2047 loop
 a<=261; b<=259; c<=259; d<=259; p<=x"FF"; x<=i; step;
 end loop;
 for i in 0 to 4095 loop
 a<=i mod 262; b<=(i*7) mod 260; c<=(i*13) mod 260; d<=(i*19) mod 260;
 p<=std_logic_vector(to_unsigned(i mod 256,8)); x<=(i*31) mod 2048;
 if i mod 5=0 then valid<='0'; else valid<='1'; end if;
 step;
 end loop;
 valid<='0'; step; step; step;
 for mode in 0 to 1 loop
 for stage in 0 to 1 loop
 valid<='1'; step; valid<='0';
 if stage=1 then step; end if;
 if mode=0 then reset<='1'; else enable<='0'; end if;
 step; reset<='0'; enable<='1';
 step; step; step;
 valid<='1'; step; valid<='0'; step; step; step;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
