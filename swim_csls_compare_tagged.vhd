library ieee;
use ieee.std_logic_1164.all;
-- Diagnostic transaction adapter. No production feedback.
entity swim_csls_compare_tagged is
 port(clk,reset,enable,flush,valid:in std_logic;
 interval_id:in std_logic_vector(7 downto 0);
 minimum:in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:in natural range 0 to 259;
 csls:in std_logic_vector(7 downto 0);
 interval:in natural range 0 to 2047;
 result_valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic);
end;
architecture rtl of swim_csls_compare_tagged is
 signal active:std_logic;
 signal id0,id1:std_logic_vector(7 downto 0);
begin
 active<=enable and not flush;
 u:entity work.swim_csls_compare_pipe port map(clk,reset,active,valid,minimum,first_extension,normal_extension,repeat_extension,csls,interval,result_valid,normal_cells,corrected_cells,normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' or active='0' then
 id0<=(others=>'0'); id1<=(others=>'0'); result_id<=(others=>'0');
 else
 id0<=interval_id; id1<=id0; result_id<=id1;
 end if;
 end if;
 end process;
end;
