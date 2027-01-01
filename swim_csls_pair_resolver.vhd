library ieee;
use ieee.std_logic_1164.all;
-- Experimental: assumption refers to CURRENT interval, not following interval.
-- No compensation is applied to the receive classifier.
entity swim_csls_pair_resolver is
 port(clk,reset,enable,flush,submit,assumed_long,previous_long: in std_logic;
      current_interval,following_interval: in natural range 0 to 2047;
      params: in std_logic_vector(127 downto 0);
      accepted,result_valid,resolved,ambiguous,invalid,correction,comp_valid: out std_logic;
      cells: out natural range 0 to 4;
      duration: out natural range 0 to 259;
      consistent_short,consistent_long:out std_logic:='0');
end;
architecture rtl of swim_csls_pair_resolver is
 signal busy,ca,ra,rr,aa,ii,history_q,long_result:std_logic:='0';
 signal cur_q,next_q:natural range 0 to 2047:=0;
 signal params_q:std_logic_vector(127 downto 0):=(others=>'0');
 signal count:natural range 0 to 4;
 signal request,done,ks,kl:std_logic;
begin
 request<=submit and not busy;
 accepted<=ca;
 long_result<='1' when count>2 else '0';
 resolver:entity work.swim_transition_resolve_pipe port map(clk,reset,enable and not flush,ca,params,previous_long,current_interval,following_interval,done,count,rr,aa,ii,ks,kl);
 lifecycle:entity work.swim_csls_lifecycle port map(clk,reset,enable,flush,request,assumed_long,done,rr,long_result,params_q,ca,ra,open,open,correction,open,comp_valid,open,open,duration);
 process(clk) begin
  if rising_edge(clk) then
   consistent_short<='0'; consistent_long<='0';
   result_valid<='0'; resolved<='0'; ambiguous<='0'; invalid<='0'; cells<=0;
   if reset='1' or enable='0' or flush='1' then busy<='0';
   else
    if ra='1' then
     busy<='0'; result_valid<='1'; resolved<=rr; ambiguous<=aa; invalid<=ii; cells<=count; consistent_short<=ks; consistent_long<=kl;
    end if;
    if ca='1' then
     busy<='1'; cur_q<=current_interval; next_q<=following_interval;
     history_q<=previous_long; params_q<=params;
    end if;
   end if;
  end if;
 end process;
end;
