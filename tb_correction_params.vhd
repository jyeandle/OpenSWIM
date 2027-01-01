library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_correction_params is end;
architecture test of tb_correction_params is
 signal p:std_logic_vector(127 downto 0):=(others=>'0');
 signal lo,hi:natural range 0 to 2047;
 signal m:unsigned(7 downto 0);
begin
 dut:entity work.swim_correction_params port map(p,lo,hi,m);
 process begin
 for a in 0 to 255 loop
 for b in 0 to 255 loop
 p(7 downto 0)<=std_logic_vector(to_unsigned(a,8));
 p(31 downto 24)<=std_logic_vector(to_unsigned(b,8));
 p(15 downto 8)<=std_logic_vector(to_unsigned((a+b) mod 256,8));
 wait for 1 ns;
 assert lo=a+6 and hi=a+b+9 and m=(a+b) mod 256 severity failure;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
