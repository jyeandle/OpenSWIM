library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_engine is end;
architecture test of tb_write_engine is
 signal clk,rst,action,tick,request,ready,pulse,fault : std_logic := '0';
 signal rr,rp,rf : std_logic;
 signal late_normal : std_logic_vector(7 downto 0) := x"97";
 signal prev,nxt : natural range 2 to 4 := 4;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_engine port map(clk,rst,action,tick,request,late_normal,x"1B",x"57",x"3B",prev,nxt,2,ready,pulse,fault);
 registered_dut: entity work.swim_write_engine generic map(REGISTER_INTERVALS=>true) port map(clk,rst,action,tick,request,late_normal,x"1B",x"57",x"3B",prev,nxt,2,rr,rp,rf);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; assert rr=ready and rp=pulse and rf=fault report "registered engine differs from reference" severity failure; end;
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
 report "write engine test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
