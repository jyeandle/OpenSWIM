library ieee;
use ieee.std_logic_1164.all;
-- Experimental source-domain snapshot only. Not a complete CDC interface.
-- Consumer must establish a stable bundled-data window and event ownership.
entity swim_q3_edge_capture is
 port(q3, reset_n, dev_n : in std_logic;
      data_in : in std_logic_vector(7 downto 0);
      captured_data : out std_logic_vector(7 downto 0);
      captured_selected, event_toggle : out std_logic);
end;
architecture rtl of swim_q3_edge_capture is
 signal toggle : std_logic := '0';
begin
 event_toggle<=toggle;
 process(q3,reset_n) begin
 if reset_n='0' then
 captured_data<=(others=>'0');
 captured_selected<='0';
 toggle<='0';
 elsif rising_edge(q3) then
 captured_data<=data_in;
 captured_selected<=not dev_n;
 toggle<=not toggle;
 end if;
 end process;
end;
