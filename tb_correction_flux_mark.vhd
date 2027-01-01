library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_correction_flux_mark is end;
architecture test of tb_correction_flux_mark is
 signal clk:std_logic:='0';
 signal done:std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms:for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/host;
 signal fclk,rst,en,bt,cb,mv,mm,ready:std_logic:='0';
 signal rd:std_logic:='1';
 signal e,o:unsigned(7 downto 0);
 begin
 fclk<=not fclk after hp/2;
 recovery:entity work.swim_flux_recovery generic map(96,true) port map(clk,rst,en,rd,bt,cb,open);
 decoder:entity work.swim_mfm_rx port map(clk,rst,en,bt,cb,open,mv,mm);
 dut:entity work.swim_correction_path port map(clk,rst,en,fclk,rd,mv,mm,x"0000000000000000000000000C004030",e,o,ready);
 process
 procedure cell(b:std_logic) is begin
  wait for 450 ns;
  if b='1' then rd<='0'; end if;
  wait for 100 ns; rd<='1'; wait for 450 ns;
 end;
 procedure word(w:std_logic_vector(15 downto 0)) is begin
  for i in 15 downto 0 loop cell(w(i)); end loop;
 end;
 begin
 rst<='1'; wait for 200 ns; rst<='0'; en<='1';
 for i in 1 to 10 loop word(x"AAAA"); end loop;
 assert ready='0' report "correction completed before mark" severity failure;
 word(x"4489"); wait for 2 us;
 assert ready='1' report "real decoded A1 mark failed qualification" severity failure;
 assert e/=0 and o/=0 report "expected nonzero correction" severity failure;
 en<='0'; wait for 100 ns;
 assert ready='0' and e/=0 and o/=0 report "correction retention" severity failure;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
