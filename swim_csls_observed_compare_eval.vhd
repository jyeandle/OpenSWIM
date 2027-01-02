library ieee;
use ieee.std_logic_1164.all;
-- Fabric evaluation only: serial parameter loading reduces package pin usage.
entity swim_csls_observed_compare_eval is
 port(clk,reset,enable,flush,pair_valid,assumed_long,previous_long,load:in std_logic;
 data:in std_logic_vector(7 downto 0);
 current_interval,following_interval:in natural range 0 to 2047;
 accepted,dropped,result_valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic);
end;
architecture rtl of swim_csls_observed_compare_eval is
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
begin
 u:entity work.swim_csls_observed_compare port map(clk,reset,enable,flush,pair_valid,assumed_long,previous_long,current_interval,following_interval,p,accepted,dropped,result_valid,result_id,normal_cells,corrected_cells,normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then p<=(others=>'0');
 elsif load='1' then p<=p(119 downto 0)&data;
 end if;
 end if;
 end process;
end;
