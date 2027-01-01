library ieee;
use ieee.std_logic_1164.all;
entity swim_csls_pipeline is
 port(clk,reset,enable,flush,capture,assumed_long,resolve,resolved_valid,resolved_long: in std_logic;
      params: in std_logic_vector(127 downto 0);
      correction,pending,overflow,valid: out std_logic;
      duration: out natural range 0 to 259);
end;
architecture rtl of swim_csls_pipeline is
 signal c:std_logic;
 signal byte_q:std_logic_vector(7 downto 0):=(others=>'0');
 signal snapshot:std_logic_vector(127 downto 0);
begin
 correction<=c;
 snapshot<=x"0000000000000000" & byte_q & x"00000000000000";
 events:entity work.swim_csls_event port map(clk,reset,enable,flush,capture,assumed_long,resolve,resolved_valid,resolved_long,c,pending,overflow);
 process(clk) begin
  if rising_edge(clk) then
   if reset='1' or enable='0' or flush='1' then byte_q<=(others=>'0');
   elsif resolve='1' then byte_q<=params(63 downto 56); end if;
  end if;
 end process;
 comp:entity work.swim_csls_compensation port map(clk,reset,enable and not flush,c,'1','0',snapshot,valid,duration);
end;
