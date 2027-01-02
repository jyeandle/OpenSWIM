library ieee;
use ieee.std_logic_1164.all;
-- Fabric evaluation only; serial parameter loading avoids excessive package IO.
entity swim_csls_following_compare_eval is
 port(clk,reset,enable,flush,submit,load:in std_logic;
 data,interval_id:in std_logic_vector(7 downto 0);
 following_interval:in natural range 0 to 2047;
 valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 short_normal,short_corrected,long_normal,long_corrected:out natural range 0 to 4;
 short_changed,long_changed,short_error_changed,long_error_changed:out std_logic);
end;
architecture rtl of swim_csls_following_compare_eval is
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
begin
 u:entity work.swim_csls_following_compare port map(clk,reset,enable,flush,submit,interval_id,following_interval,p,valid,result_id,short_normal,short_corrected,long_normal,long_corrected,short_changed,long_changed,short_error_changed,long_error_changed);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then p<=(others=>'0');
 elsif load='1' then p<=p(119 downto 0)&data;
 end if;
 end if;
 end process;
end;
