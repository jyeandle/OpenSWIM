library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_deferred_history is end;
architecture test of tb_deferred_history is
 signal clk,rst,action,tick,request,first,ready,pulse,fault,idle : std_logic := '0';
 signal late_normal : std_logic_vector(7 downto 0) := x"97";
 signal early_normal : std_logic_vector(7 downto 0) := x"57";
 signal prev,nxt : natural range 2 to 4 := 2;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_engine
 generic map(REGISTER_INTERVALS=>true,BUFFER_DESCRIPTOR=>true,REGISTER_VALIDATION=>true,REGISTER_INPUT=>true,DEFER_HISTORY=>true)
 port map(clk,rst,action,tick,request,late_normal,x"1B",early_normal,x"3B",prev,nxt,2,ready,pulse,fault,idle,first);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; step;
 action<='1'; tick<='1'; first<='1'; step;
 assert ready='1' severity failure;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 14 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 -- Normal offset unchanged: second transition exactly 63 ticks later.
 request<='1'; step; request<='0';
 assert ready='0' and idle='0' severity failure;
 step;
 for i in 3 to 62 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 -- Cancel a buffered descriptor before it reaches the scheduler.
 request<='1'; step; request<='0'; action<='0'; step;
 assert pulse='0' and ready='0' and idle='1' severity failure;
 action<='1'; first<='1'; step;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 14 loop step; assert pulse='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 -- Reset while a descriptor is buffered, independently of ACTION.
 request<='1'; step; request<='0'; rst<='1'; step;
 assert pulse='0' and ready='0' and idle='1' severity failure;
 rst<='0'; action<='0'; step;
 -- A delayed request at the next deadline must fault, not emit a pulse.
 action<='1'; first<='1'; step;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 15 loop step; end loop;
 assert pulse='1' severity failure;
 for i in 1 to 61 loop step; end loop;
 request<='1'; step; request<='0'; step;
 assert pulse='0' report "late descriptor emitted pulse during input processing" severity failure;
 step;
 assert fault='1' and pulse='0' report "buffered deadline miss not inhibited" severity failure;
 for i in 1 to 8 loop
 step; assert fault='1' and pulse='0' report "late descriptor fault did not remain inhibited" severity failure;
 end loop;
 -- Invalid first descriptor must never produce a pulse, even if its anchor is captured.
 action<='0'; step; action<='1'; first<='1'; late_normal<=x"96"; step;
 assert ready='1' severity failure;
 request<='1'; step; request<='0';
 assert fault='1' and pulse='0' severity failure;
 for i in 1 to 32 loop step; assert fault='1' and pulse='0' severity failure; end loop;
 -- A fresh valid session must not inherit the rejected anchor.
 action<='0'; step; late_normal<=x"97"; action<='1'; step;
 assert ready='1' and fault='0' severity failure;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 14 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 -- Zero precompensation produces the minimum first interval of one tick.
 action<='0'; step; action<='1'; first<='1'; late_normal<=x"00"; early_normal<=x"00"; step;
 request<='1'; step; request<='0'; first<='0';
 assert pulse='0' and fault='0' severity failure;
 step; assert pulse='1' and fault='0' report "minimum first interval shifted" severity failure;
 -- Repeat with no effective tick on descriptor submission.
 action<='0'; step; action<='1'; first<='1'; step;
 request<='1'; step; request<='0'; first<='0'; tick<='0';
 step; assert pulse='0' and fault='0' severity failure;
 step; assert pulse='0' and fault='0' severity failure;
 tick<='1'; step; assert pulse='1' and fault='0' severity failure;
 -- Invalid descriptor with nonzero offset, followed by reset without ACTION drop.
 action<='0'; step; action<='1'; first<='1'; late_normal<=x"96"; early_normal<=x"57"; step;
 request<='1'; step; request<='0';
 assert fault='1' and pulse='0' severity failure;
 rst<='1'; step; late_normal<=x"00"; early_normal<=x"00"; rst<='0'; step;
 assert fault='0' and ready='1' and pulse='0' severity failure;
 request<='1'; step; request<='0'; first<='0';
 assert fault='0' and pulse='0' severity failure;
 step; assert pulse='1' and fault='0' report "reset retained speculative offset" severity failure;
 -- Sweep all normal precompensation values and verify offset history.
 for n in 0 to 15 loop
 action<='0'; step;
 late_normal<=std_logic_vector(to_unsigned(16*15+n,8));
 early_normal<=std_logic_vector(to_unsigned(n,8));
 action<='1'; first<='1'; tick<='1'; step;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 2*n loop
 step; assert pulse='0' and fault='0' severity failure;
 end loop;
 step; assert pulse='1' and fault='0' report "first normal offset sweep failed" severity failure;
 request<='1'; step; request<='0';
 for i in 2 to 62 loop
 step; assert pulse='0' and fault='0' severity failure;
 end loop;
 step; assert pulse='1' and fault='0' report "first offset history sweep failed" severity failure;
 end loop;
 -- Mixed offsets: normal 14, early 10, late 18, normal 14.
 action<='0'; step; late_normal<=x"97"; early_normal<=x"57";
 prev<=2; nxt<=2; first<='1'; action<='1'; tick<='1'; step;
 request<='1'; step; request<='0'; first<='0';
 for i in 1 to 14 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' severity failure;
 prev<=2; nxt<=3; request<='1'; step; request<='0';
 for i in 2 to 58 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' report "early offset history mismatch" severity failure;
 prev<=3; nxt<=2; request<='1'; step; request<='0';
 for i in 2 to 101 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' report "late offset history mismatch" severity failure;
 prev<=2; nxt<=2; request<='1'; step; request<='0';
 for i in 2 to 58 loop step; assert pulse='0' and fault='0' severity failure; end loop;
 step; assert pulse='1' and fault='0' report "normal offset history mismatch" severity failure;
 -- Reset immediately after first descriptor capture, before history commit.
 action<='0'; step; action<='1'; first<='1'; step;
 request<='1'; step; request<='0'; rst<='1'; step;
 assert pulse='0' and fault='0' severity failure;
 late_normal<=x"00"; early_normal<=x"00"; rst<='0'; step;
 request<='1'; step; request<='0'; first<='0';
 step; assert pulse='1' and fault='0' report "reset leaked deferred history" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 1 ms; assert false report "watchdog" severity failure; end process;
end;
