library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_ism_params is
 port(clk, reset, access_strobe, ism_selected : in std_logic;
 address : in std_logic_vector(3 downto 0);
 data_in : in std_logic_vector(7 downto 0);
 data_out : out std_logic_vector(7 downto 0);
 params : out std_logic_vector(127 downto 0));
end;
architecture rtl of swim_ism_params is
 type ram_t is array(0 to 15) of std_logic_vector(7 downto 0);
 signal ram : ram_t;
 signal ptr : unsigned(3 downto 0) := (others=>'0');
begin
 data_out<=ram(to_integer(ptr));
 g: for i in 0 to 15 generate
 params(i*8+7 downto i*8)<=ram(i);
 end generate;
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then ptr<=(others=>'0');
 elsif access_strobe='1' and ism_selected='1' then
 case address is
 when x"6" => ptr<=(others=>'0');
 when x"3" => ram(to_integer(ptr))<=data_in; ptr<=ptr+1;
 when x"B" => ptr<=ptr+1;
 when others => null;
 end case;
 end if;
 end if;
 end process;
end;
