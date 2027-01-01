library ieee;
use ieee.std_logic_1164.all;

-- Experimental event counter; classification is supplied externally.
-- Emit once on the third consecutive marginal event, saturate until
-- a non-marginal event or reset/disable. Retrigger policy provisional.
entity swim_marginal_counter is
 port(clk, reset, enable, event_valid, marginal : in std_logic;
      unresolved : out std_logic);
end;
architecture rtl of swim_marginal_counter is
 signal count : natural range 0 to 3 := 0;
begin
 process(clk)
 begin
  if rising_edge(clk) then
   unresolved <= '0';
   if reset='1' or enable='0' then
    count <= 0;
   elsif event_valid='1' then
    if marginal='0' then
     count <= 0;
    elsif count<3 then
     count <= count+1;
     if count=2 then unresolved <= '1'; end if;
    end if;
   end if;
  end if;
 end process;
end;
