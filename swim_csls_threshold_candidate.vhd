library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental hypothesis only: replace the second cumulative extension.
-- Inputs are restored durations, except the encoded CSLS byte.
entity swim_csls_threshold_candidate is
 port(minimum: in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension: in natural range 0 to 259;
      csls: in std_logic_vector(7 downto 0);
      corrected: in std_logic;
      interval: in natural range 0 to 2047;
      b23,b34,limit: out natural range 0 to 1038;
      cells: out natural range 0 to 4;
      narrow,wide: out std_logic);
end;
architecture rtl of swim_csls_threshold_candidate is
 signal b,c,d: natural range 0 to 1038;
 signal ext: natural range 0 to 259;
begin
 ext <= to_integer(unsigned(csls))+4 when corrected='1' else normal_extension;
 b<=minimum+first_extension;
 c<=b+ext;
 d<=c+repeat_extension;
 b23<=b; b34<=c; limit<=d;
 narrow<='1' when interval<minimum else '0';
 wide<='1' when interval>=d else '0';
 cells<=0 when interval<minimum or interval>=d else
        2 when interval<b else 3 when interval<c else 4;
end;
