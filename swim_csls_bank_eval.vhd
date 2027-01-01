library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Serialized parameter loading and registered outputs for fabric evaluation.
entity swim_csls_bank_eval is
 port(clk,reset,enable,flush,accepted,result_valid,resolved,correction,consistent_short,consistent_long,previous_long,load:in std_logic;
 data:in std_logic_vector(7 downto 0);
 interval_id:in std_logic_vector(7 downto 0);
 current_interval:in natural range 0 to 2047;
 compare_valid:out std_logic;
 compare_id:out std_logic_vector(7 downto 0);
 compare_interval:out natural range 0 to 2047;
 minimum:out natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:out natural range 0 to 259;
 csls:out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_csls_bank_eval is
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
 signal v:std_logic;
 signal id,c:std_logic_vector(7 downto 0);
 signal x:natural range 0 to 2047;
 signal m:natural range 0 to 261;
 signal a,b,d:natural range 0 to 259;
begin
 u:entity work.swim_csls_bank_adapter port map(clk,reset,enable,flush,accepted,result_valid,resolved,correction,consistent_short,consistent_long,previous_long,interval_id,current_interval,p,v,id,x,m,a,b,d,c);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then p<=(others=>'0');
 elsif load='1' then p<=p(119 downto 0)&data; end if;
 compare_valid<=v; compare_id<=id; compare_interval<=x;
 minimum<=m; first_extension<=a; normal_extension<=b; repeat_extension<=d; csls<=c;
 end if;
 end process;
end;
