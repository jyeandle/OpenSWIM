library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Candidate parameter adapter: uses the same short/short bounds as the
-- provisional transition classifier, not a verified silicon CSM threshold.
entity swim_correction_params is
 port(params:in std_logic_vector(127 downto 0);
 minimum_low,minimum_high:out natural range 0 to 2047;
 mult:out unsigned(7 downto 0));
end;
architecture rtl of swim_correction_params is
 signal upper_bound:natural range 0 to 2047;
begin
 bounds:entity work.swim_transition_bounds port map(params,'0','0',0,minimum_low,upper_bound,open,open,open,open,open);
 minimum_high<=upper_bound-1 when upper_bound>0 else 0;
 mult<=unsigned(params(15 downto 8));
end;
