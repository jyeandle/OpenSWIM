library ieee;
use ieee.std_logic_1164.all;
entity swim_csls_compare_eval is
 port(clk:in std_logic;
 minimum: in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:in natural range 0 to 259;
 csls:in std_logic_vector(7 downto 0);
 interval:in natural range 0 to 2047;
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic);
end;
architecture rtl of swim_csls_compare_eval is
 signal a:natural range 0 to 261;
 signal b,c,d:natural range 0 to 259;
 signal p:std_logic_vector(7 downto 0);
 signal x:natural range 0 to 2047;
 signal n,k:natural range 0 to 4;
 signal nn,nw,cn,cw,ch,ec:std_logic;
begin
 u:entity work.swim_csls_threshold_compare port map(a,b,c,d,p,x,n,k,nn,nw,cn,cw,ch,ec);
 process(clk) begin
 if rising_edge(clk) then
 a<=minimum; b<=first_extension; c<=normal_extension; d<=repeat_extension; p<=csls; x<=interval;
 normal_cells<=n; corrected_cells<=k;
 normal_narrow<=nn; normal_wide<=nw; corrected_narrow<=cn; corrected_wide<=cw; changed<=ch; error_changed<=ec;
 end if;
 end process;
end;
