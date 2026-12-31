library ieee;
use ieee.std_logic_1164.all;
entity swim_fclk_sync is
 port(clk, reset, fclk : in std_logic; tick : out std_logic);
end;
architecture rtl of swim_fclk_sync is
 signal s1,s2,last : std_logic := '0';
begin
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then s1<='0'; s2<='0'; last<='0'; tick<='0';
 else s1<=fclk; s2<=s1; last<=s2; tick<=s2 and not last;
 end if;
 end if;
 end process;
end;
