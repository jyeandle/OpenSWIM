library ieee;
use ieee.std_logic_1164.all;
-- Diagnostic comparison only; no production feedback.
entity swim_csls_threshold_compare is
 port(minimum: in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:in natural range 0 to 259;
 csls:in std_logic_vector(7 downto 0);
 interval:in natural range 0 to 2047;
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide:out std_logic;
 changed,error_changed:out std_logic);
end;
architecture rtl of swim_csls_threshold_compare is
 signal n,c:natural range 0 to 4;
 signal nn,nw,cn,cw:std_logic;
begin
 a:entity work.swim_csls_threshold_candidate port map(minimum,first_extension,normal_extension,repeat_extension,csls,'0',interval,open,open,open,n,nn,nw);
 b:entity work.swim_csls_threshold_candidate port map(minimum,first_extension,normal_extension,repeat_extension,csls,'1',interval,open,open,open,c,cn,cw);
 normal_cells<=n; corrected_cells<=c;
 normal_narrow<=nn; normal_wide<=nw; corrected_narrow<=cn; corrected_wide<=cw;
 changed<='1' when n/=c else '0';
 error_changed<=(nn xor cn) or (nw xor cw);
end;
