library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_window_native is end;
architecture test of tb_iwm_window_native is
 constant cp : time := 1 sec/96000000;
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0) := "00";
begin
 clk<=not clk after cp/2;
 platforms: for k in 0 to 1 generate
  function period return time is
  begin if k=0 then return 1 sec/1958400; else return 500 ns; end if; end;
  constant qp : time := period;
  signal q3,meta,sync,last,tick,rst,en,win : std_logic := '0';
 begin
  q3<=not q3 after qp/2;
  process(clk) begin
   if rising_edge(clk) then
    if rst='1' then meta<='0'; sync<='0'; last<='0';
    else meta<=q3; sync<=meta; last<=sync; end if;
   end if;
  end process;
  tick<=sync and not last;
  dut: entity work.swim_iwm_window port map(clk,rst,en,tick,win);
  process
   variable opened,closed : time;
  begin
   for phase in 0 to 15 loop
    rst<='1'; en<='0'; wait for 100 ns; rst<='0';
    wait until rising_edge(q3); wait for phase*qp/16;
    en<='1';
    wait until falling_edge(win) for 5*qp;
    assert win='0' report "initial window failed to close" severity failure;
    for n in 1 to 4 loop
     closed:=now;
     wait until rising_edge(win) for 5*qp;
     assert win='1' and abs(now-closed-4*qp)<=2*cp report "closed interval incorrect" severity failure;
     opened:=now;
     wait until falling_edge(win) for 5*qp;
     assert win='0' and abs(now-opened-4*qp)<=2*cp report "open interval incorrect" severity failure;
    end loop;
    en<='0'; wait for cp; assert win='0' severity failure;
   end loop;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "native window timeout" severity failure; wait; end process;
end;
