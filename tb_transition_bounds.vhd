library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
use ieee.numeric_std.all;
entity tb_transition_bounds is end;
architecture test of tb_transition_bounds is
 signal p : std_logic_vector(127 downto 0) := x"3B571B9719192F2F1B1B18182E2E4118";
 signal prev,nxt,narrow,wide : std_logic := '0';
 signal t,a,b,c,d : natural range 0 to 2047 := 0;
 signal cells : natural range 0 to 4;
begin
 dut: entity work.swim_transition_bounds port map(p,prev,nxt,t,a,b,c,d,cells,narrow,wide);
 process begin
 t<=63; wait for 1 ns; assert a=30 and b=80 and c=108 and d=139 and cells=2 severity failure;
 t<=94; wait for 1 ns; assert cells=3 severity failure;
 t<=125; wait for 1 ns; assert cells=4 severity failure;
 t<=29; wait for 1 ns; assert narrow='1' and cells=0 severity failure;
 t<=139; wait for 1 ns; assert wide='1' severity failure;
 prev<='1'; nxt<='1'; t<=81; wait for 1 ns; assert b=81 and c=110 and cells=3 severity failure;
 -- Exhaustively verify the current reference classifier, not silicon equivalence.
 for history in 0 to 3 loop
  if history>=2 then prev<='1'; else prev<='0'; end if;
  if history mod 2=1 then nxt<='1'; else nxt<='0'; end if;
  wait for 1 ns;
  assert a=30 severity failure;
  case history is
   when 0 => assert b=80 and c=108 and d=139 severity failure;
   when 1 => assert b=80 and c=108 and d=139 severity failure;
   when 2 => assert b=81 and c=110 and d=141 severity failure;
   when others => assert b=81 and c=110 and d=141 severity failure;
  end case;
  for interval in 0 to 2047 loop
   t<=interval; wait for 1 ns;
   if interval<a then assert cells=0 and narrow='1' and wide='0' severity failure;
   elsif interval<b then assert cells=2 and narrow='0' and wide='0' severity failure;
   elsif interval<c then assert cells=3 and narrow='0' and wide='0' severity failure;
   elsif interval<d then assert cells=4 and narrow='0' and wide='0' severity failure;
   else assert cells=0 and narrow='0' and wide='1' severity failure;
   end if;
  end loop;
 end loop;
 -- Distinct S/L values in all four history banks expose swapped selectors.
 p(31 downto 24)<=x"10"; p(47 downto 40)<=x"20";
 p(23 downto 16)<=x"11"; p(39 downto 32)<=x"22";
 p(79 downto 72)<=x"12"; p(95 downto 88)<=x"24";
 p(71 downto 64)<=x"13"; p(87 downto 80)<=x"26";
 for history in 0 to 3 loop
  if history>=2 then prev<='1'; else prev<='0'; end if;
  if history mod 2=1 then nxt<='1'; else nxt<='0'; end if;
  wait for 1 ns;
  assert a=30 and b=50+history and c=86+3*history and d=117+3*history
    report "history-dependent threshold bank mismatch" severity failure;
  for interval in 0 to 2047 loop
   t<=interval; wait for 1 ns;
   if interval<a then assert cells=0 and narrow='1' and wide='0' severity failure;
   elsif interval<b then assert cells=2 and narrow='0' and wide='0' severity failure;
   elsif interval<c then assert cells=3 and narrow='0' and wide='0' severity failure;
   elsif interval<d then assert cells=4 and narrow='0' and wide='0' severity failure;
   else assert cells=0 and narrow='0' and wide='1' severity failure;
   end if;
  end loop;
 end loop;
 -- Independently calculate cumulative thresholds at byte extrema and carry boundaries.
 for ss in 0 to 3 loop
 for sv in 0 to 3 loop
 for lv in 0 to 3 loop
 for rp in 0 to 3 loop
  p(7 downto 0)<=std_logic_vector(to_unsigned(85*ss,8));
  p(31 downto 24)<=std_logic_vector(to_unsigned(85*sv,8));
  p(47 downto 40)<=std_logic_vector(to_unsigned(85*lv,8));
  p(55 downto 48)<=std_logic_vector(to_unsigned(85*rp,8));
  prev<='0'; nxt<='0'; wait for 1 ns;
  assert a=85*ss+6 and b=85*(ss+sv)+10 and
         c=85*(ss+sv+lv)+14 and d=85*(ss+sv+lv+rp)+18 severity failure;
  t<=a-1; wait for 1 ns; assert narrow='1' and cells=0 severity failure;
  t<=a; wait for 1 ns; assert cells=2 and narrow='0' severity failure;
  t<=b-1; wait for 1 ns; assert cells=2 severity failure;
  t<=b; wait for 1 ns; assert cells=3 severity failure;
  t<=c-1; wait for 1 ns; assert cells=3 severity failure;
  t<=c; wait for 1 ns; assert cells=4 severity failure;
  t<=d-1; wait for 1 ns; assert cells=4 severity failure;
  t<=d; wait for 1 ns; assert wide='1' and cells=0 severity failure;
 end loop;
 end loop;
 end loop;
 end loop;
 report "transition bounds PASS"; report "REGRESSION_PASS" severity note; std.env.finish;
 end process;
end;
