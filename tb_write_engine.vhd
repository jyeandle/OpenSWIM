library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_engine is end;
architecture test of tb_write_engine is
 signal clk,rst,action,tick,request,ready,pulse,fault : std_logic := '0';
 signal rr,rp,rf,ri,ra,rreq,rfirst,rtick : std_logic := '0';
 signal rprev,rnext : natural range 2 to 4 := 2;
 signal late_normal : std_logic_vector(7 downto 0) := x"97";
 signal prev,nxt : natural range 2 to 4 := 4;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_engine port map(clk,rst,action,tick,request,late_normal,x"1B",x"57",x"3B",prev,nxt,2,ready,pulse,fault);
 registered_dut: entity work.swim_write_engine generic map(REGISTER_INTERVAL=>true)
 port map(clk,rst,ra,rtick,rreq,x"97",x"1B",x"57",x"3B",rprev,rnext,2,rr,rp,rf,ri,rfirst);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; action<='1'; tick<='1'; nxt<=2; wait for 1 ns;
 assert ready='1' severity failure;
 request<='1'; step; request<='0';
 -- Incoming four cells: 63+2*31+18 = 143 ticks.
 for i in 1 to 142 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' severity failure;
 prev<=2; nxt<=4; request<='1'; step; request<='0';
 -- Incoming two cells: 63+10-18 = 55 ticks from prior deadline.
 for i in 2 to 54 loop step; assert pulse='0' or i=2 severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 action<='0'; step; assert pulse='0' and ready='0' severity failure;
 action<='1'; late_normal<=x"96"; request<='1'; step; assert fault='1' and pulse='0' severity failure;
 -- Registered path: initial offset 14, first spacing 15.
 ra<='1'; rtick<='1'; rfirst<='1'; step;
 assert rr='1' severity failure;
 rreq<='1'; step; rreq<='0'; rfirst<='0';
 for i in 1 to 14 loop step; assert rp='0' and rf='0' severity failure; end loop;
 step; assert rp='1' and rf='0' report "registered anchor timing" severity failure;
 -- 2->4 offset 10, nominal 63, relative spacing 59.
 rnext<=4; rreq<='1'; step;
 assert rr='0' severity failure;
 step; assert rr='1' severity failure;
 step; rreq<='0';
 -- Prepare next pair while the previous deadline is pending.
 rprev<=4; rnext<=2; rreq<='1'; step; step;
 assert rr='0' severity failure;
 for i in 6 to 58 loop step; assert rp='0' and rf='0' severity failure; end loop;
 step; assert rp='1' and rr='1' and rf='0' report "registered early compensation" severity failure;
 step; rreq<='0';
 -- 4->2 offset 18, nominal 125, relative spacing 133.
 for i in 2 to 132 loop step; assert rp='0' and rf='0' severity failure; end loop;
 step; assert rp='1' and rf='0' report "registered late compensation" severity failure;
 -- Abort a partially prepared request and restart with fresh history.
 rreq<='1'; step; ra<='0'; step; rreq<='0';
 assert rp='0' and rr='0' and rf='0' severity failure;
 ra<='1'; rfirst<='1'; rprev<=2; rnext<=2; step;
 rreq<='1'; step; rreq<='0'; rfirst<='0';
 for i in 1 to 14 loop step; assert rp='0' and rf='0' severity failure; end loop;
 step; assert rp='1' and rf='0' report "registered restart anchor" severity failure;
 report "write engine test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
