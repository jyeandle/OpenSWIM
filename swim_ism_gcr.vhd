library ieee;
use ieee.std_logic_1164.all;
entity swim_ism_gcr is
 port(clk, reset, active, writing, bit_tick, channel_in : in std_logic;
 tx_data : in std_logic_vector(7 downto 0);
 tx_valid : in std_logic;
 tx_pop, channel_out, write_error, rx_push : out std_logic;
 rx_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_ism_gcr is
 signal rx, tx : std_logic_vector(7 downto 0) := (others=>'0');
 signal remaining : natural range 0 to 7 := 0;
 signal take : std_logic;
begin
 take <= '1' when active='1' and writing='1' and bit_tick='1' and remaining=0 and tx_valid='1' and reset='0' else '0';
 tx_pop <= take;
 process(clk) variable v : std_logic_vector(7 downto 0); begin
 if rising_edge(clk) then
 rx_push<='0'; channel_out<='0'; write_error<='0';
 if reset='1' or active='0' then rx<=x"00"; tx<=x"00"; remaining<=0; rx_data<=x"00";
 elsif writing='0' then
 remaining<=0;
 if bit_tick='1' then
 v:=rx(6 downto 0)&channel_in;
 if v(7)='1' then rx_data<=v; rx_push<='1'; rx<=x"00"; else rx<=v; end if;
 end if;
 else
 rx<=x"00";
 if bit_tick='1' then
 if remaining>0 then channel_out<=tx(7); tx<=tx(6 downto 0)&'0'; remaining<=remaining-1;
 elsif take='1' then channel_out<=tx_data(7); tx<=tx_data(6 downto 0)&'0'; remaining<=7;
 else write_error<='1'; end if;
 end if;
 end if;
 end if;
 end process;
end;
