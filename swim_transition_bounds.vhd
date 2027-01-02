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
 variable ss, rpt : natural range 0 to 255;
 variable sl, lr : natural range 0 to 510;
 variable s,l : natural range 0 to 255;
 begin
 if previous_long='1' then
   if next_long='1' then s:=to_integer(unsigned(params(71 downto 64))); l:=to_integer(unsigned(params(87 downto 80))); else s:=to_integer(unsigned(params(79 downto 72))); l:=to_integer(unsigned(params(95 downto 88))); end if;
 else
   if next_long='1' then s:=to_integer(unsigned(params(23 downto 16))); l:=to_integer(unsigned(params(39 downto 32))); else s:=to_integer(unsigned(params(31 downto 24))); l:=to_integer(unsigned(params(47 downto 40))); end if;
 end if;
 -- Restore documented internal delay offsets in half-clock units.
 ss:=to_integer(unsigned(params(7 downto 0)));
 rpt:=to_integer(unsigned(params(55 downto 48)));
 -- Balanced sums preserve every boundary without adding a clock stage.
 sl:=ss+s;
 lr:=l+rpt;
 a:=ss+6;
 b:=sl+10;
 c:=sl+l+14;
 -- Provisional cumulative RPT upper limit; exact state timing unverified.
 d:=sl+lr+18;
 minimum<=a; boundary23<=b; boundary34<=c; maximum<=d;
 cells<=0; too_narrow<='0'; too_wide<='0';
 if interval_halfclocks<a then too_narrow<='1';
 elsif interval_halfclocks<b then cells<=2;
 elsif interval_halfclocks<c then cells<=3;
 elsif interval_halfclocks<d then cells<=4;
 else too_wide<='1'; end if;
 end process;
end;
