library ieee;
use ieee.std_logic_1164.all;
-- Experimental diagnostic path only. History and assumption describe the
-- current member of the pair at the transition completing the following member.
entity swim_csls_stream_observer is
 port(clk,reset,enable,timeout,transition,assumed_long,previous_long:in std_logic;
      measured:in natural range 0 to 2047;
      params:in std_logic_vector(127 downto 0);
      accepted,dropped,result_valid,resolved,ambiguous,invalid,correction,comp_valid:out std_logic;
      cells:out natural range 0 to 4;
      duration:out natural range 0 to 259);
end;
architecture rtl of swim_csls_stream_observer is
 signal pair_valid:std_logic;
 signal x,y:natural range 0 to 2047;
 signal a,h:std_logic:='0';
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
begin
 capture:entity work.swim_csls_pair_capture port map(clk,reset,enable,timeout,transition,measured,pair_valid,x,y);
 process(clk) begin
  if rising_edge(clk) then
   if reset='1' or enable='0' or timeout='1' then
    a<='0'; h<='0'; p<=(others=>'0');
   elsif transition='1' then
    a<=assumed_long; h<=previous_long; p<=params;
   end if;
  end if;
 end process;
 observer:entity work.swim_csls_observer port map(clk,reset,enable,timeout,pair_valid,a,h,x,y,p,accepted,dropped,result_valid,resolved,ambiguous,invalid,correction,comp_valid,cells,duration);
end;
