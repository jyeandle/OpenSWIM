library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Diagnostic only. Acceptance and resolution refer to one outstanding pair.
entity swim_csls_bank_adapter is
 port(clk,reset,enable,flush,accepted,result_valid,resolved,correction,consistent_short,consistent_long,previous_long:in std_logic;
 interval_id:in std_logic_vector(7 downto 0);
 current_interval:in natural range 0 to 2047;
 params:in std_logic_vector(127 downto 0);
 compare_valid:out std_logic;
 compare_id:out std_logic_vector(7 downto 0);
 compare_interval:out natural range 0 to 2047;
 minimum:out natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:out natural range 0 to 259;
 csls:out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_csls_bank_adapter is
 signal held,h:std_logic:='0';
 signal id:std_logic_vector(7 downto 0);
 signal x:natural range 0 to 2047;
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
begin
 compare_valid<=held and result_valid and resolved and correction and (consistent_short xor consistent_long) and enable and not reset and not flush;
 compare_id<=id; compare_interval<=x;
 minimum<=to_integer(unsigned(p(7 downto 0)))+6;
 repeat_extension<=to_integer(unsigned(p(55 downto 48)))+4;
 csls<=p(63 downto 56);
 process(all) begin
 if h='1' then
 if consistent_long='1' then
 first_extension<=to_integer(unsigned(p(71 downto 64)))+4;
 normal_extension<=to_integer(unsigned(p(87 downto 80)))+4;
 else
 first_extension<=to_integer(unsigned(p(79 downto 72)))+4;
 normal_extension<=to_integer(unsigned(p(95 downto 88)))+4;
 end if;
 else
 if consistent_long='1' then
 first_extension<=to_integer(unsigned(p(23 downto 16)))+4;
 normal_extension<=to_integer(unsigned(p(39 downto 32)))+4;
 else
 first_extension<=to_integer(unsigned(p(31 downto 24)))+4;
 normal_extension<=to_integer(unsigned(p(47 downto 40)))+4;
 end if;
 end if;
 end process;
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' or enable='0' or flush='1' then held<='0';
 else
 if result_valid='1' then held<='0'; end if;
 if accepted='1' and (held='0' or result_valid='1') then
 held<='1'; h<=previous_long; id<=interval_id; x<=current_interval; p<=params;
 end if;
 end if;
 end if;
 end process;
end;
