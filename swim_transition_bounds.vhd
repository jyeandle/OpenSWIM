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
 function byte_at(p : std_logic_vector(127 downto 0); i : natural) return natural is
 begin return to_integer(unsigned(p(8*i+7 downto 8*i))); end;
begin
 process(all)
 variable a,b,c,d : natural;
 variable s,l : natural;
 begin
 if previous_long='1' then
   if next_long='1' then s:=8; l:=10; else s:=9; l:=11; end if;
 else
   if next_long='1' then s:=2; l:=4; else s:=3; l:=5; end if;
 end if;
 -- Restore documented internal delay offsets in half-clock units.
 a:=byte_at(params,0)+6;
 b:=a+byte_at(params,s)+4;
 c:=b+byte_at(params,l)+4;
 -- Provisional cumulative RPT upper limit; exact state timing unverified.
 d:=c+byte_at(params,6)+4;
 minimum<=a; boundary23<=b; boundary34<=c; maximum<=d;
 cells<=0; too_narrow<='0'; too_wide<='0';
 if interval_halfclocks<a then too_narrow<='1';
 elsif interval_halfclocks<b then cells<=2;
 elsif interval_halfclocks<c then cells<=3;
 elsif interval_halfclocks<d then cells<=4;
 else too_wide<='1'; end if;
 end process;
end;
