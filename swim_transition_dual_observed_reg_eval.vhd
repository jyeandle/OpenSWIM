library ieee;
use ieee.std_logic_1164.all;
-- Fabric evaluation only: serial parameter loading reduces package pin usage.
entity swim_transition_dual_observed_reg_eval is
 port(clk,reset,enable,half_tick,transition,bit_tick,load:in std_logic;
 data:in std_logic_vector(7 downto 0);
 bit_valid,bit_value,narrow_error,wide_error,overrun:out std_logic;
 accepted,dropped,result_valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic;
 following_short_normal,following_short_corrected,following_long_normal,following_long_corrected:out natural range 0 to 4;
 following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed,aligned:out std_logic);
end;
architecture rtl of swim_transition_dual_observed_reg_eval is
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
begin
 u:entity work.swim_transition_dual_observed_reg port map(clk,reset,enable,half_tick,transition,bit_tick,p,bit_valid,bit_value,narrow_error,wide_error,overrun,accepted,dropped,result_valid,result_id,normal_cells,corrected_cells,normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed,following_short_normal,following_short_corrected,following_long_normal,following_long_corrected,following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed,aligned);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then p<=(others=>'0');
 elsif load='1' then p<=p(119 downto 0)&data;
 end if;
 end if;
 end process;
end;
