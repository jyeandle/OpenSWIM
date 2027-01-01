library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Converts nominal intervals and absolute offsets to relative pulse spacing.
-- This is a reference interface, not a physical pulse scheduler.
entity swim_write_interval is
 generic(SPECULATIVE_OFFSET : boolean := false);
 port(clk,rst,action,accept : in std_logic;
      nominal : in natural range 0 to 777;
      offset_ticks : in natural range 0 to 30;
      spacing : out natural range 0 to 807;
      valid : out std_logic);
end;
architecture rtl of swim_write_interval is
 signal previous_offset : natural range 0 to 30 := 0;
 signal offset_delta : signed(5 downto 0);
 signal delta : signed(10 downto 0);
 signal positive_delta : std_logic;
begin
 -- Eleven signed bits cover the full -30 through 807 range.
 -- Offset difference fits in six signed bits (-30 through +30).
 offset_delta <= signed(to_unsigned(offset_ticks,6)) - signed(to_unsigned(previous_offset,6));
 delta <= signed(to_unsigned(nominal,11)) + resize(offset_delta,11);
 process(all)
 begin
 positive_delta<='0'; valid<='0'; spacing<=0;
 if delta(10)='0' and delta(9 downto 0)/=to_signed(0,10) then
 positive_delta<='1'; valid<=action and not rst;
 spacing<=to_integer(unsigned(delta(9 downto 0)));
 end if;
 end process;
 process(clk)
 begin
 if rising_edge(clk) then
 if rst='1' or action='0' then previous_offset<=0;
 elsif accept='1' and (SPECULATIVE_OFFSET or positive_delta='1') then previous_offset<=offset_ticks;
 end if;
 end if;
 end process;
end;
