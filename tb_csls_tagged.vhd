library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_csls_tagged is end;
architecture test of tb_csls_tagged is
 signal clk:std_logic:='0';
 signal rst,en,flush,cap,a,res,rv,r,c,p,o,m,v:std_logic:='0';
 signal ci,ri:std_logic_vector(7 downto 0):=(others=>'0');
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_tagged port map(clk,rst,en,flush,cap,a,res,rv,r,ci,ri,x"3B571B9719192F2F1B1B18182E2E4118",c,p,o,m,v,duration);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 en<='1'; a<='1'; rv<='1';
 for i in 0 to 255 loop
  for j in 0 to 255 loop
   flush<='1'; cap<='0'; res<='0'; tick;
   flush<='0'; cap<='1'; ci<=std_logic_vector(to_unsigned(i,8)); tick;
   assert p='1' and c='0' and m='0' severity failure;
   cap<='0'; res<='1'; ri<=std_logic_vector(to_unsigned(j,8)); tick;
   if i=j then
    assert c='1' and p='0' and m='0' severity failure;
   else
    assert c='0' and p='1' and m='1' severity failure;
   end if;
   res<='0'; tick;
   if i=j then assert v='1' and duration=31 severity failure;
   else assert v='0' and duration=0 severity failure; end if;
  end loop;
 end loop;
 -- Wraparound with simultaneous replacement.
 cap<='1'; ci<=x"FF"; tick;
 res<='1'; ri<=x"FF"; ci<=x"00"; tick;
 assert c='1' and p='1' and m='0' severity failure;
 cap<='0'; tick;
 assert c='0' and p='1' and m='1' and v='1' severity failure;
 ri<=x"00"; tick;
 assert c='1' and p='0' and m='0' severity failure;
 flush<='1'; tick;
 assert c='0' and p='0' and v='0' severity failure;
 flush<='0'; tick;
 assert m='1' and c='0' and v='0' severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
