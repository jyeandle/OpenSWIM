library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_transition_dual_observed_reg is end;
architecture test of tb_transition_dual_observed_reg is
 signal clk:std_logic:='0';
 signal rst,en,ht,tr,bt,acc,drop,rv,r,amb,inv,c,cv:std_logic:='0';
 signal p:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal base,obs:std_logic_vector(4 downto 0);
 signal nc,cc,sn,sr,ln,lr:natural range 0 to 4;
 signal nn,nw,cn,cw,ch,ech,sch,lch,se,le,aligned:std_logic;
 signal id:std_logic_vector(7 downto 0);
begin
 clk<=not clk after 5 ns;
 u0:entity work.swim_transition_stream port map(clk,rst,en,ht,tr,bt,p,base(4),base(3),base(2),base(1),base(0));
 u1:entity work.swim_transition_dual_observed_reg port map(clk,rst,en,ht,tr,bt,p,obs(4),obs(3),obs(2),obs(1),obs(0),acc,drop,rv,id,nc,cc,nn,nw,cn,cw,ch,ech,sn,sr,ln,lr,sch,lch,se,le,aligned);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; assert base=obs severity failure; assert aligned='1' severity failure; end;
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
 for i in 1 to 8 loop tick; assert rv='0' severity failure; end loop;
 -- Positive correction with asymmetric S banks and shortened CSLS.
 p(23 downto 16)<=x"2F"; p(63 downto 56)<=x"00";
 rst<='1'; tick; rst<='0'; for i in 1 to 5 loop tick; end loop;
 origin; interval(80,'0'); interval(94,'1');
 for i in 1 to 7 loop tick; assert rv='0' severity failure; end loop;
 tick; assert rv='1' and nc=2 and cc=2 and sn=3 and sr=4 and ln=3 and lr=4 severity failure;
 assert sch='1' and lch='1' and se='0' and le='0' severity failure;
 tick; assert rv='0' severity failure;
 -- Distinct following banks; live parameters change after snapshot.
 p(63 downto 56)<=x"0A";
 rst<='1'; tick; rst<='0'; for i in 1 to 5 loop tick; end loop;
 origin; interval(80,'0'); interval(94,'1');
 p(63 downto 56)<=x"FF";
 for i in 1 to 7 loop tick; assert rv='0' severity failure; end loop;
 tick; assert rv='1' and nc=2 and cc=2 and sn=3 and sr=4 and ln=3 and lr=3 severity failure;
 assert sch='1' and lch='0' and se='0' and le='0' severity failure;
 tick; assert rv='0' severity failure;
 -- Coincident timeout must not enter the registered tap.
 p(63 downto 56)<=x"00"; p(23 downto 16)<=x"2E";
 rst<='1'; tick; rst<='0'; for i in 1 to 5 loop tick; end loop;
 origin; interval(63,'0'); interval(141,'0');
 for i in 1 to 9 loop tick; assert rv='0' severity failure; end loop;
 p(23 downto 16)<=x"2F";
 for i in 1 to 5 loop tick; end loop;
 interval(80,'0'); interval(94,'1');
 for i in 1 to 7 loop tick; assert rv='0' severity failure; end loop;
 tick; assert rv='1' and nc=2 and cc=2 and sn=3 and sr=4 and ln=3 and lr=4 severity failure;
 tick; assert rv='0' severity failure;
 -- Cancel at every stage, including the new snapshot stage.
 for mode in 0 to 1 loop
 for stage in 0 to 7 loop
 rst<='1'; tick; rst<='0'; for i in 1 to 5 loop tick; end loop;
 origin; interval(80,'0'); interval(94,'1');
 for j in 1 to stage loop tick; assert rv='0' severity failure; end loop;
 if mode=0 then en<='0'; else rst<='1'; end if;
 tick; assert rv='0' severity failure;
 en<='1'; rst<='0'; for i in 1 to 9 loop tick; assert rv='0' severity failure; end loop;
 end loop;
 end loop;
 rst<='1'; tick; rst<='0';
 for i in 0 to 511 loop
 ht<='1'; tr<='1'; if i mod 7=0 then bt<='0'; else bt<='1'; end if;
 tick;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
