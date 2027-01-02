library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_compensation is end;
architecture test of tb_csls_compensation is
 signal clk : std_logic := '0';
 signal rst,en,ev,a,r,valid : std_logic := '0';
 signal p : std_logic_vector(127 downto 0) := (others=>'0');
 signal duration : natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_csls_compensation port map(clk,rst,en,ev,a,r,p,valid,duration);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 for v in 0 to 255 loop
  for mask in 0 to 31 loop
   p<=not std_logic_vector(to_unsigned(v,128));
   p(63 downto 56)<=std_logic_vector(to_unsigned(v,8));
   rst<=std_logic'val(2+(mask/16) mod 2);
   en<=std_logic'val(2+(mask/8) mod 2);
   ev<=std_logic'val(2+(mask/4) mod 2);
   a<=std_logic'val(2+(mask/2) mod 2);
   r<=std_logic'val(2+mask mod 2);
   step;
   if mask=14 then
    assert valid='1' and duration=v+4 report "CSLS capture mismatch" severity failure;
   else
    assert valid='0' and duration=0 report "CSLS control mismatch" severity failure;
   end if;
  end loop;
 end loop;
 rst<='0'; en<='1'; ev<='1'; a<='1'; r<='0';
 -- Candidate Macintosh reference vectors; source interpretation remains provisional.
 p(63 downto 56)<=x"17"; step;
 assert valid='1' and duration=27 report "Theoretical CSLS vector" severity failure;
 p(63 downto 56)<=x"1B"; step;
 assert valid='1' and duration=31 report "Practical CSLS vector" severity failure;
 p(63 downto 56)<=x"00"; step;
 assert valid='1' and duration=4 severity failure;
 p(63 downto 56)<=x"FF"; wait for 2 ns;
 assert duration=4 severity failure;
 step; assert valid='1' and duration=259 severity failure;
 ev<='0'; step; assert valid='0' and duration=0 severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
