library ieee;
use ieee.std_logic_1164.all;
-- Candidate original-IWM slow-mode scheduler. q3_tick is a synchronized enable.
entity swim_iwm_window is
 port(clk, reset, enable, q3_tick : in std_logic; window_open : out std_logic);
end;
architecture rtl of swim_iwm_window is
 signal phase : natural range 0 to 7 := 0;
 signal active : std_logic := '0';
begin
 window_open <= '1' when enable='1' and reset='0' and (active='0' or phase<4) else '0';
 process(clk) begin
  if rising_edge(clk) then
   if reset='1' or enable='0' then phase<=0; active<='0';
   elsif active='0' then phase<=0; active<='1';
   elsif q3_tick='1' then
    if phase=7 then phase<=0; else phase<=phase+1; end if;
   end if;
  end if;
 end process;
end;
