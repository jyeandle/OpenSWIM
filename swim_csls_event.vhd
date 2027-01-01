library ieee;
use ieee.std_logic_1164.all;
-- Single outstanding assumption; flush on timeout, reset or disable.
-- Resolution consumes the old assumption, even if unresolved.
-- Simultaneous capture replaces the consumed assumption.
entity swim_csls_event is
 port(clk,reset,enable,flush,capture,assumed_long,resolve,resolved_valid,resolved_long: in std_logic;
      correction, pending, overflow: out std_logic);
end;
architecture rtl of swim_csls_event is
 signal held, history: std_logic := '0';
begin
 pending<=held;
 process(clk)
 begin
  if rising_edge(clk) then
   correction<='0'; overflow<='0';
   if reset='1' or enable='0' or flush='1' then
    held<='0'; history<='0';
   else
    if resolve='1' then
     if held='1' and resolved_valid='1' and history='1' and resolved_long='0' then
      correction<='1';
     end if;
     held<='0';
    end if;
    if capture='1' then
     if held='1' and resolve='0' then overflow<='1';
     else held<='1'; history<=assumed_long; end if;
    end if;
   end if;
  end if;
 end process;
end;
