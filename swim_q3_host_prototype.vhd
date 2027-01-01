library ieee;
use ieee.std_logic_1164.all;
-- Experimental composition. Transaction strobes must be supplied by
-- a core-domain host decoder; not a physical socket interface.
entity swim_q3_host_prototype is
 generic(GUARD_CYCLES : positive := 4; EARLY_DELIVERY : boolean := false; DIRECT_DELIVERY : boolean := false);
 port(clk,reset_n,q3,dev_n : in std_logic;
      host_data : in std_logic_vector(7 downto 0);
      begin_access,end_access,synchronous_mode : in std_logic;
      fallback_data : in std_logic_vector(7 downto 0);
      complete,fault : out std_logic;
      result_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_q3_host_prototype is
 signal source_data,event_data : std_logic_vector(7 downto 0);
 signal source_selected,source_toggle,event_selected,event_valid : std_logic;
begin
 capture: entity work.swim_q3_edge_capture
 port map(q3,reset_n,dev_n,host_data,source_data,source_selected,source_toggle);
 receiver: entity work.swim_q3_cdc
 generic map(EARLY_DELIVERY, DIRECT_DELIVERY)
 port map(clk,reset_n,source_toggle,source_selected,source_data,event_valid,event_selected,event_data);
 associate_event: entity work.swim_q3_associate
 generic map(GUARD_CYCLES)
 port map(clk,reset_n,begin_access,end_access,synchronous_mode,fallback_data,
 event_valid,event_selected,event_data,complete,fault,result_data);
end;
