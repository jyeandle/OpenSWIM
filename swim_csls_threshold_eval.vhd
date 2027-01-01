library ieee;
use ieee.std_logic_1164.all;
entity swim_csls_threshold_eval is
 port(clk:in std_logic;
 minimum: in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:in natural range 0 to 259;
 csls:in std_logic_vector(7 downto 0);
 corrected:in std_logic;
 interval:in natural range 0 to 2047;
 b23,b34,limit:out natural range 0 to 1038;
 cells:out natural range 0 to 4;
 narrow,wide:out std_logic);
end;
architecture rtl of swim_csls_threshold_eval is
 signal a:natural range 0 to 261;
 signal e,f,g:natural range 0 to 259;
 signal p:std_logic_vector(7 downto 0);
 signal q:std_logic;
 signal x:natural range 0 to 2047;
 signal b,c,d:natural range 0 to 1038;
 signal k:natural range 0 to 4;
 signal n,w:std_logic;
begin
 u:entity work.swim_csls_threshold_candidate port map(a,e,f,g,p,q,x,b,c,d,k,n,w);
 process(clk) begin
 if rising_edge(clk) then
 a<=minimum; e<=first_extension; f<=normal_extension; g<=repeat_extension;
 p<=csls; q<=corrected; x<=interval;
 b23<=b; b34<=c; limit<=d; cells<=k; narrow<=n; wide<=w;
 end if;
 end process;
end;
