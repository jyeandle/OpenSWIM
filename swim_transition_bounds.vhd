library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Combinational reference classifier, not the original sequential machine.
entity swim_transition_bounds is
 port(params : in std_logic_vector(127 downto 0);
      previous_long, next_long : in std_logic;
      interval_halfclocks : in natural range 0 to 2047;
      minimum, boundary23, boundary34, maximum : out natural range 0 to 2047;
      cells : out natural range 0 to 4;
      too_narrow, too_wide : out std_logic);
end;
architecture rtl of swim_transition_bounds is
begin
 process(all)
 variable a,b,c,d : natural range 0 to 1038;
 variable ss,rpt,s,l : unsigned(7 downto 0);
 variable sl,lr : unsigned(8 downto 0);
 begin
 if previous_long='1' then
   if next_long='1' then s:=unsigned(params(71 downto 64)); l:=unsigned(params(87 downto 80)); else s:=unsigned(params(79 downto 72)); l:=unsigned(params(95 downto 88)); end if;
 else
   if next_long='1' then s:=unsigned(params(23 downto 16)); l:=unsigned(params(39 downto 32)); else s:=unsigned(params(31 downto 24)); l:=unsigned(params(47 downto 40)); end if;
 end if;
 -- Restore documented internal delay offsets in half-clock units.
 ss:=unsigned(params(7 downto 0));
 rpt:=unsigned(params(55 downto 48));
 -- Balanced sums preserve every boundary without adding a clock stage.
 sl:=resize(ss,9)+resize(s,9);
 lr:=resize(l,9)+resize(rpt,9);
 a:=to_integer(resize(ss,9)+6);
 b:=to_integer(resize(sl,10)+10);
 c:=to_integer(resize(sl,10)+resize(l,10)+14);
 -- Provisional cumulative RPT upper limit; exact state timing unverified.
 d:=to_integer(resize(sl,11)+resize(lr,11)+18);
 minimum<=a; boundary23<=b; boundary34<=c; maximum<=d;
 cells<=0; too_narrow<='0'; too_wide<='0';
 if interval_halfclocks<a then too_narrow<='1';
 elsif interval_halfclocks<b then cells<=2;
 elsif interval_halfclocks<c then cells<=3;
 elsif interval_halfclocks<d then cells<=4;
 else too_wide<='1'; end if;
 end process;
end;
