library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
use ieee.numeric_std.all;
entity tb_transition_resolve is end;
architecture test of tb_transition_resolve is
 signal p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
 signal prev : std_logic := '0';
 signal a,b : natural range 0 to 2047 := 63;
 signal cells : natural range 0 to 4;
 signal ok,amb,bad : std_logic;
 signal clk,rst,en,ev,err : std_logic := '0';
begin
 dut: entity work.swim_transition_resolve port map(p,prev,a,b,cells,ok,amb,bad);
 clk<=not clk after 5 ns;
 counter: entity work.swim_marginal_counter port map(clk,rst,en,ev,amb,err);
 process
 procedure sample(x,y:natural; expected_amb,expected_err:std_logic) is
 begin
  ev<='0'; a<=x; b<=y; wait for 10 ns;
  assert amb=expected_amb severity failure;
  ev<='1'; wait until rising_edge(clk); wait for 1 ns;
  assert err=expected_err severity failure;
  ev<='0';
 end;
 type counts is array(0 to 1) of natural;
 type flags is array(0 to 1) of boolean;
 function classify(v,h,n:natural) return natural is
  variable t,u:natural;
 begin
  t:=30+16+20*(2*h+n)+4; u:=t+64+4;
  if v<30 or v>=u+31 then return 0;
  elsif v<t then return 2;
  elsif v<u then return 3;
  else return 4; end if;
 end;
 function hist(v:natural) return natural is
 begin if v>2 then return 1; else return 0; end if; end;
 variable c:counts;
 variable good:flags;
 variable n,expected,amb_count,bad_count,ok_count:natural:=0;
 begin
 wait for 10 ns; assert ok='1' and cells=2 severity failure;
 a<=94; wait for 10 ns; assert ok='1' and cells=3 severity failure;
 a<=125; wait for 10 ns; assert ok='1' and cells=4 severity failure;
 a<=1; wait for 10 ns; assert bad='1' and cells=0 severity failure;
 b<=2047; a<=63; wait for 10 ns; assert bad='1' severity failure;
 -- Distinct banks: S=16,36,56,76; L=64; SS=24; RPT=27.
 p(31 downto 24)<=x"10"; p(23 downto 16)<=x"24";
 p(79 downto 72)<=x"38"; p(71 downto 64)<=x"4C";
 p(47 downto 40)<=x"40"; p(39 downto 32)<=x"40";
 p(95 downto 88)<=x"40"; p(87 downto 80)<=x"40";
 for h in 0 to 1 loop
  prev<=std_logic'val(h+2);
  for x in 0 to 230 loop
   for y in 0 to 230 loop
    a<=x; b<=y; wait for 10 ns;
    for k in 0 to 1 loop
     c(k):=classify(x,h,k); good(k):=false;
     for z in 0 to 1 loop
      n:=classify(y,hist(c(k)),z);
      if c(k)>0 and n>0 and hist(n)=k then good(k):=true; end if;
     end loop;
    end loop;
    expected:=0;
    if good(0) and good(1) and c(0)/=c(1) then
     amb_count:=amb_count+1;
     assert amb='1' and ok='0' and bad='0' and cells=0 severity failure;
    elsif good(0) or good(1) then
     if good(0) then expected:=c(0); else expected:=c(1); end if;
     ok_count:=ok_count+1;
     assert ok='1' and amb='0' and bad='0' and cells=expected severity failure;
    else
     bad_count:=bad_count+1;
     assert bad='1' and ok='0' and amb='0' and cells=0 severity failure;
    end if;
   end loop;
  end loop;
 end loop;
 assert amb_count=3200 and bad_count=57000 and ok_count=46522 report "resolver population mismatch" severity failure;
 report "resolver counts: resolved=" & integer'image(ok_count) & " ambiguous=" & integer'image(amb_count) & " invalid=" & integer'image(bad_count);
 -- Independent pair events, not a physical overlapping flux stream.
 prev<='0'; rst<='1'; wait for 10 ns; rst<='0'; en<='1';
 sample(60,80,'1','0');
 sample(60,80,'1','0');
 sample(60,80,'1','1');
 sample(60,80,'1','0');
 sample(40,40,'0','0');
 sample(60,80,'1','0');
 sample(60,80,'1','0');
 sample(1,80,'0','0');
 sample(60,80,'1','0');
 sample(60,80,'1','0');
 sample(60,80,'1','1');
 -- Overlapping intervals with explicitly supplied history. Repeated
 -- 60-count intervals remain ambiguous with short history.
 sample(40,40,'0','0');
 sample(60,60,'1','0');
 sample(60,60,'1','0');
 sample(60,60,'1','1');
 -- Long-history counterpart: repeated 100-count intervals.
 prev<='1'; sample(40,40,'0','0');
 sample(100,100,'1','0');
 sample(100,100,'1','0');
 sample(100,100,'1','1');
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
