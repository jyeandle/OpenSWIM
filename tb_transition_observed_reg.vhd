library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_transition_observed_reg is end;
architecture test of tb_transition_observed_reg is
 signal clk:std_logic:='0';
 signal rst,en,ht,tr,bt,acc,drop,rv,r,amb,inv,c,cv:std_logic:='0';
 signal p:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal base,obs:std_logic_vector(4 downto 0);
 signal cells:natural range 0 to 4;
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 u0:entity work.swim_transition_stream port map(clk,rst,en,ht,tr,bt,p,base(4),base(3),base(2),base(1),base(0));
 u1:entity work.swim_transition_observed_reg port map(clk,rst,en,ht,tr,bt,p,obs(4),obs(3),obs(2),obs(1),obs(0),acc,drop,rv,r,amb,inv,c,cv,cells,duration);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; assert base=obs severity failure; end;
 procedure origin is begin tr<='1'; tick; tr<='0'; end;
 procedure interval(n:natural; expected:std_logic) is
 begin
 ht<='1'; for i in 1 to n-1 loop tick; end loop;
 tr<='1'; tick; tr<='0'; ht<='0'; wait for 1 ns; assert acc=expected severity failure;
 end;
 begin
 rst<='1'; tick; rst<='0'; en<='1'; bt<='1';
 for i in 1 to 5 loop tick; end loop;
 origin; interval(63,'0'); interval(94,'1');
 for i in 1 to 4 loop tick; assert rv='0' severity failure; end loop;
 tick; assert rv='1' and r='1' and cells=2 and c='0' severity failure;
 tick; assert cv='0' severity failure;
 -- Positive correction: explicitly program asymmetric S banks.
 p(23 downto 16)<=x"2F";
 for k in 0 to 255 loop
 p(63 downto 56)<=std_logic_vector(to_unsigned(k,8));
 rst<='1'; tick; rst<='0'; for i in 1 to 5 loop tick; end loop; origin; interval(80,'0'); interval(94,'1');
 for i in 1 to 5 loop tick; end loop;
 assert rv='1' and r='1' and cells=2 and c='1' severity failure;
 tick; assert cv='1' and duration=k+4 report "CSLS sweep duration mismatch at " & integer'image(k) severity failure;
 end loop;
 p(63 downto 56)<=x"1B";
 p(23 downto 16)<=x"2E";
 for i in 1 to 5 loop tick; end loop;
 -- Timeout coincident with transition, then reacquire.
 ht<='1'; for i in 1 to 140 loop tick; end loop;
 tr<='1'; wait for 1 ns; assert acc='0' severity failure; tick;
 tr<='0'; ht<='0'; interval(63,'0'); interval(94,'1');
 en<='0'; tick; assert rv='0' and cv='0' and drop='0' severity failure;
 en<='1'; for i in 1 to 7 loop tick; assert rv='0' and cv='0' severity failure; end loop;
 origin; interval(63,'0'); interval(94,'1');
 for i in 1 to 5 loop tick; end loop;
 assert rv='1' and r='1' and cells=2 severity failure;
 rst<='1'; tick; rst<='0';
 for i in 0 to 511 loop
 ht<='1'; tr<='1'; if i mod 7=0 then bt<='0'; else bt<='1'; end if;
 tick;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
