library ieee;
use ieee.std_logic_1164.all;
-- Diagnostic tap of already measured intervals. First transition establishes origin.
-- Caller supplies qualified timeout and measured interval; timeout wins over capture.
entity swim_csls_pair_capture is
 port(clk,reset,enable,timeout,transition:in std_logic;
      measured:in natural range 0 to 2047;
      pair_valid:out std_logic;
      current_interval,following_interval:out natural range 0 to 2047);
end;
architecture rtl of swim_csls_pair_capture is
 signal seen,held:std_logic:='0';
 signal pending:natural range 0 to 2047:=0;
begin
 process(clk) begin
  if rising_edge(clk) then
   pair_valid<='0';
   if reset='1' or enable='0' then
    seen<='0'; held<='0'; pending<=0;
    current_interval<=0; following_interval<=0;
   elsif timeout='1' then
    seen<=transition; held<='0'; pending<=0;
    current_interval<=0; following_interval<=0;
   elsif transition='1' then
    if seen='1' then
     if held='1' then
      current_interval<=pending; following_interval<=measured; pair_valid<='1';
     end if;
     pending<=measured; held<='1';
    end if;
    seen<='1';
   end if;
  end if;
 end process;
end;
