library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_cells is end;
architecture test of tb_iwm_cells is
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0) := "00";
begin
 clk<=not clk after 5 ns;
 platforms: for k in 0 to 1 generate
  function host_period return time is
  begin
   if k=0 then return 1 sec/15667200; else return 1 sec/14318000; end if;
  end function;
  constant hp : time := host_period;
  signal fclk : std_logic := '0';
  signal rst : std_logic := '1';
  signal en, fast, div8, ft, tick : std_logic := '0';
 begin
  fclk<=not fclk after hp/2;
  sync: entity work.swim_fclk_sync port map(clk,rst,fclk,ft);
  dut: entity work.swim_iwm_cells port map(clk,rst,en,ft,fast,tick,div8);
  process
   variable n, expected : natural;
   variable previous : time;
   procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
  begin
   step; rst<='0';
   for d in 0 to 1 loop
    for f in 0 to 1 loop
     en<='0'; step;
     if d=0 then div8<='0'; expected:=56; else div8<='1'; expected:=64; end if;
     if f=0 then fast<='0'; else fast<='1'; expected:=expected/2; end if;
     step; en<='1';
     for cell in 1 to 5 loop
      n:=0;
      loop
       wait until rising_edge(clk);
       if ft='1' then n:=n+1; end if;
       wait for 1 ns;
       exit when tick='1';
      end loop;
      assert n=expected report "incorrect FCLK count" severity failure;
      if cell>1 then
       assert abs(now-previous-expected*hp)<20 ns report "incorrect physical cell duration" severity failure;
      end if;
      previous:=now;
     end loop;
    end loop;
   end loop;
   en<='0'; step; assert tick='0' severity failure;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
