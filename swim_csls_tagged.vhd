library ieee;
use ieee.std_logic_1164.all;
entity swim_csls_tagged is
 port(clk,reset,enable,flush,capture,assumed_long,resolve,resolved_valid,resolved_long: in std_logic;
      capture_id,resolve_id: in std_logic_vector(7 downto 0);
      params: in std_logic_vector(127 downto 0);
      correction,pending,overflow,mismatch,valid: out std_logic;
      duration: out natural range 0 to 259);
end;
architecture rtl of swim_csls_tagged is
 signal tag:std_logic_vector(7 downto 0):=(others=>'0');
 signal held,matched:std_logic;
begin
 pending<=held;
 matched<=resolve and held when tag=resolve_id else '0';
 u:entity work.swim_csls_pipeline port map(clk,reset,enable,flush,capture,assumed_long,matched,resolved_valid,resolved_long,params,correction,held,overflow,valid,duration);
 process(clk) begin
  if rising_edge(clk) then
   mismatch<='0';
   if reset='1' or enable='0' or flush='1' then tag<=(others=>'0');
   else
    if resolve='1' and matched='0' then mismatch<='1'; end if;
    if capture='1' and (held='0' or matched='1') then tag<=capture_id; end if;
   end if;
  end if;
 end process;
end;
