library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_iwm_switches is
 port(clk, reset, access_strobe : in std_logic;
      address : in std_logic_vector(3 downto 0);
      switches : out std_logic_vector(7 downto 0));
end entity;
architecture rtl of swim_iwm_switches is
 signal q : std_logic_vector(7 downto 0) := (others=>'0');
begin
 switches <= q;
 process(clk) begin
  if rising_edge(clk) then
   if reset='1' then q <= (others=>'0');
   elsif access_strobe='1' then
    q(to_integer(unsigned(address(3 downto 1)))) <= address(0);
   end if;
  end if;
 end process;
end architecture;
