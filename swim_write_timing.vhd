library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Reference decoder; all outputs in half effective FCLK periods.
entity swim_write_timing is
 port(late_normal, time0, early_normal, time1 : in std_logic_vector(7 downto 0);
      previous_cells, next_cells : in natural range 2 to 4;
      spacing : out natural range 0 to 777;
      delay_ticks : out natural range 0 to 30;
      valid : out std_logic);
end;
architecture rtl of swim_write_timing is
begin
 process(all)
 variable n, e, l : natural;
 begin
 if is_x(late_normal & time0 & early_normal & time1) then
  spacing<=0; delay_ticks<=0; valid<='0';
 else
 n := to_integer(unsigned(late_normal(3 downto 0)));
 e := to_integer(unsigned(early_normal(7 downto 4)));
 l := to_integer(unsigned(late_normal(7 downto 4)));
 spacing <= to_integer(unsigned(time1))+4+(next_cells-2)*(to_integer(unsigned(time0))+4);
 delay_ticks <= 2*n;
 -- Mixed short/long policy is experimental, not verified for 3-cell cases.
 if previous_cells>2 and next_cells=2 then delay_ticks<=2*l;
 elsif previous_cells=2 and next_cells>2 then delay_ticks<=2*e;
 end if;
 valid <= '0';
 if late_normal(3 downto 0)=early_normal(3 downto 0) and e<=n and n<=l then valid<='1'; end if;
 end if;
 end process;
end;
