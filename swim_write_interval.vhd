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
 signal positive_delta : std_logic;
begin
 -- Eleven signed bits cover the full -30 through 807 range.
 delta <= signed(to_unsigned(nominal,11)) + signed(to_unsigned(offset_ticks,11))
          - signed(to_unsigned(previous_offset,11));
 positive_delta <= '1' when delta(10)='0' and delta(9 downto 0)/=to_signed(0,10) else '0';
 valid <= positive_delta and action and not rst;
 spacing <= to_integer(unsigned(delta(9 downto 0))) when positive_delta='1' else 0;
 process(clk)
 begin
 if rising_edge(clk) then
 if rst='1' or action='0' then previous_offset<=0;
 elsif accept='1' and positive_delta='1' then previous_offset<=offset_ticks;
 end if;
 end if;
 end process;
end;
