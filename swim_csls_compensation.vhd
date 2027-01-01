library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Apple reference pp.14-15: CSLS is RAM byte 7, with two FCLK
-- internal delay removed. This interface restores that duration.
-- Event generation and application to classifier are NOT modeled here.
entity swim_csls_compensation is
 port(clk,reset,enable,event_valid,assumed_long,resolved_long: in std_logic;
      params: in std_logic_vector(127 downto 0);
      valid: out std_logic;
      duration: out natural range 0 to 259);
end;
architecture rtl of swim_csls_compensation is
begin
 process(clk)
 begin
  if rising_edge(clk) then
   valid<='0'; duration<=0;
   if reset='0' and enable='1' and event_valid='1' and
      assumed_long='1' and resolved_long='0' then
    valid<='1';
    duration<=to_integer(unsigned(params(63 downto 56)))+4;
   end if;
  end if;
 end process;
end;
