library ieee;
use ieee.std_logic_1164.all;
-- Diagnostic only. The caller supplies a provisional CURRENT interval assumption.
-- Timeout cancels outstanding work; no decoded data or compensation is fed back.
entity swim_csls_observer is
 port(clk,reset,enable,timeout,pair_valid,assumed_long,previous_long: in std_logic;
      current_interval,following_interval: in natural range 0 to 2047;
      params: in std_logic_vector(127 downto 0);
      accepted,dropped,result_valid,resolved,ambiguous,invalid,correction,comp_valid: out std_logic;
      cells: out natural range 0 to 4;
      duration: out natural range 0 to 259;
      consistent_short,consistent_long:out std_logic:='0');
end;
architecture rtl of swim_csls_observer is
 signal take:std_logic;
begin
 accepted<=take;
 u:entity work.swim_csls_pair_resolver port map(
 clk,reset,enable,timeout,pair_valid,assumed_long,previous_long,
 current_interval,following_interval,params,take,result_valid,resolved,
 ambiguous,invalid,correction,comp_valid,cells,duration,consistent_short,consistent_long);
 process(clk) begin
  if rising_edge(clk) then
   dropped<='0';
   if reset='0' and enable='1' and timeout='0' and pair_valid='1' and take='0' then
    dropped<='1';
   end if;
  end if;
 end process;
end;
