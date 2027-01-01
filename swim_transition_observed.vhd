library ieee;
use ieee.std_logic_1164.all;
-- Experimental wrapper: diagnostic observer has no feedback into decode.
entity swim_transition_observed is
 port(clk,reset,enable,half_tick,transition,bit_tick:in std_logic;
      params:in std_logic_vector(127 downto 0);
      bit_valid,bit_value,narrow_error,wide_error,overrun:out std_logic;
      accepted,dropped,result_valid,resolved,ambiguous,invalid,correction,comp_valid:out std_logic;
      cells:out natural range 0 to 4;
      duration:out natural range 0 to 259);
end;
architecture rtl of swim_transition_observed is
 signal pv,toff,a,h:std_logic;
 signal x,y:natural range 0 to 2047;
 signal p:std_logic_vector(127 downto 0);
begin
 stream:entity work.swim_transition_stream generic map(DIAGNOSTIC_TAP=>true)
 port map(clk,reset,enable,half_tick,transition,bit_tick,params,
 bit_valid,bit_value,narrow_error,wide_error,overrun,pv,toff,a,h,x,y,p);
 observer:entity work.swim_csls_observer port map(clk,reset,enable,toff,pv,a,h,x,y,p,
 accepted,dropped,result_valid,resolved,ambiguous,invalid,correction,comp_valid,cells,duration);
end;
