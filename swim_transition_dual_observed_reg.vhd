library ieee;
use ieee.std_logic_1164.all;
-- Diagnostic only: no feedback to production stream or error outputs.
entity swim_transition_dual_observed_reg is
 port(clk,reset,enable,half_tick,transition,bit_tick:in std_logic;
 params:in std_logic_vector(127 downto 0);
 bit_valid,bit_value,narrow_error,wide_error,overrun:out std_logic;
 accepted,dropped,result_valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic;
 following_short_normal,following_short_corrected,following_long_normal,following_long_corrected:out natural range 0 to 4;
 following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed,aligned:out std_logic);
end;
architecture rtl of swim_transition_dual_observed_reg is
 signal pv,toff,a,h:std_logic;
 signal x,y:natural range 0 to 2047;
 signal p:std_logic_vector(127 downto 0);
 signal pv_q,a_q,h_q:std_logic:='0';
 signal x_q,y_q:natural range 0 to 2047:=0;
 signal p_q:std_logic_vector(127 downto 0):=(others=>'0');
begin
 stream:entity work.swim_transition_stream generic map(DIAGNOSTIC_TAP=>true)
 port map(clk,reset,enable,half_tick,transition,bit_tick,params,
 bit_valid,bit_value,narrow_error,wide_error,overrun,pv,toff,a,h,x,y,p);
 process(clk) begin
 if rising_edge(clk) then
  pv_q<='0';
  if reset='0' and enable='1' and toff='0' then
   pv_q<=pv;
   if pv='1' then x_q<=x; y_q<=y; a_q<=a; h_q<=h; p_q<=p; end if;
  end if;
 end if;
 end process;
 observer:entity work.swim_csls_dual_compare
 port map(clk,reset,enable,toff,pv_q,a_q,h_q,x_q,y_q,p_q,
 accepted,dropped,result_valid,result_id,normal_cells,corrected_cells,
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed,
 following_short_normal,following_short_corrected,following_long_normal,following_long_corrected,
 following_short_changed,following_long_changed,following_short_error_changed,following_long_error_changed,aligned);
end;
