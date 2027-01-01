library ieee;
use ieee.std_logic_1164.all;
-- Experimental bundled-data receiver. Source must hold payload until
-- receiver capture; common reset and minimum event spacing are required.
entity swim_q3_cdc is
 generic(EARLY_DELIVERY : boolean := false; DIRECT_DELIVERY : boolean := false);
 port(clk, reset_n : in std_logic;
      source_toggle, source_selected : in std_logic;
      source_data : in std_logic_vector(7 downto 0);
      event_valid, event_selected : out std_logic;
      event_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_q3_cdc is
 signal delivery_toggle : std_logic;
 signal valid_q, selected_q : std_logic := '0';
 signal data_q : std_logic_vector(7 downto 0) := (others=>'0');
 signal s1,s2,s3,seen : std_logic := '0';
 attribute async_reg : string;
 attribute async_reg of s1,s2 : signal is "true";
begin
 delivery_toggle<=s2 when EARLY_DELIVERY or DIRECT_DELIVERY else s3;
 -- Direct mode removes the output register stage, not either synchronizer.
 -- Bundled payload must be stable at the consuming core edge.
 event_valid <= (s2 xor seen) and reset_n when DIRECT_DELIVERY else valid_q;
 event_selected <= source_selected when DIRECT_DELIVERY else selected_q;
 event_data <= source_data when DIRECT_DELIVERY else data_q;
 process(clk,reset_n) begin
 if reset_n='0' then
 s1<='0'; s2<='0'; s3<='0'; seen<='0';
 valid_q<='0'; selected_q<='0'; data_q<=(others=>'0');
 elsif rising_edge(clk) then
 s1<=source_toggle; s2<=s1; s3<=s2;
 valid_q<='0';
 if delivery_toggle/=seen then
 seen<=delivery_toggle;
 data_q<=source_data;
 selected_q<=source_selected;
 valid_q<='1';
 end if;
 end if;
 end process;
end;
