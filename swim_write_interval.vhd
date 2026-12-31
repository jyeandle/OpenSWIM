library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Converts nominal intervals and absolute offsets to relative pulse spacing.
-- This is a reference interface, not a physical pulse scheduler.
entity swim_write_interval is
 port(clk,rst,action,accept : in std_logic;
      nominal : in natural range 0 to 777;
      offset_ticks : in natural range 0 to 30;
      spacing : out natural range 0 to 807;
      valid : out std_logic);
end;
architecture rtl of swim_write_interval is
 signal previous_offset : natural range 0 to 30 := 0;
 signal delta : signed(10 downto 0);
begin
 -- Eleven signed bits cover the full -30 through 807 range.
 delta <= signed(to_unsigned(nominal,11)) + signed(to_unsigned(offset_ticks,11))
          - signed(to_unsigned(previous_offset,11));
 valid <= '1' when delta>0 and action='1' and rst='0' else '0';
 spacing <= to_integer(delta) when delta>0 else 0;
 process(clk)
 begin
 if rising_edge(clk) then
 if rst='1' or action='0' then previous_offset<=0;
 elsif accept='1' and delta>0 then previous_offset<=offset_ticks;
 end if;
 end if;
 end process;
end;
