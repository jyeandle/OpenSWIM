library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental diagnostic path only; no feedback into receive decoding.
entity swim_csls_dual_compare is
 port(clk,reset,enable,flush,pair_valid,assumed_long,previous_long:in std_logic;
 current_interval,following_interval:in natural range 0 to 2047;
 params:in std_logic_vector(127 downto 0);
 accepted,dropped,result_valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic;
 following_short_normal,following_short_corrected,following_long_normal,following_long_corrected:out natural range 0 to 4;
 following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed:out std_logic;
 aligned:out std_logic);
end;
architecture rtl of swim_csls_dual_compare is
 signal av,bv:std_logic;
 signal aid,bid:std_logic_vector(7 downto 0);
 signal y:natural range 0 to 2047;
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
 signal take,rv,resolved,correction,ks,kl,cv:std_logic;
 signal seq:unsigned(7 downto 0):=(others=>'0');
 signal cid:std_logic_vector(7 downto 0);
 signal x:natural range 0 to 2047;
 signal mn:natural range 0 to 261;
 signal fe,ne,re:natural range 0 to 259;
 signal cs:std_logic_vector(7 downto 0);
begin
 accepted<=take;
 result_valid<=av and bv when aid=bid else '0';
 aligned<= '1' when av=bv and (av='0' or aid=bid) else '0';
 result_id<=aid;
 observer:entity work.swim_csls_observer port map(clk,reset,enable,flush,pair_valid,assumed_long,previous_long,current_interval,following_interval,params,take,dropped,rv,resolved,open,open,correction,open,open,open,ks,kl);
 bank:entity work.swim_csls_bank_adapter port map(clk,reset,enable,flush,take,rv,resolved,correction,ks,kl,previous_long,std_logic_vector(seq),current_interval,params,cv,cid,x,mn,fe,ne,re,cs);
 compare:entity work.swim_csls_compare_tagged port map(clk,reset,enable,flush,cv,cid,mn,fe,ne,re,cs,x,av,aid,normal_cells,corrected_cells,normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed);
 following_compare:entity work.swim_csls_following_compare port map(clk,reset,enable,flush,cv,cid,y,p,bv,bid,following_short_normal,following_short_corrected,following_long_normal,following_long_corrected,following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed);
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then seq<=(others=>'0');
 elsif take='1' and enable='1' and flush='0' then seq<=seq+1; y<=following_interval; p<=params;
 end if;
 end if;
 end process;
end;
