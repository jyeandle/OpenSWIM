library ieee;
use ieee.std_logic_1164.all;
entity tb_swim_board_write is end;
architecture test of tb_swim_board_write is
 signal clk,rst,run_ok,fc : std_logic := '0';
 signal dev : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := x"0";
 signal rx,tx : std_logic_vector(7 downto 0) := x"00";
 signal p,poe : std_logic_vector(3 downto 0);
 signal hoe,qoe,foe,wr,wd,ready,m,d1,d2 : std_logic;
begin
 clk<=not clk after 5 ns;
 fc<=not fc after 32 ns;
 dut: entity work.swim_board port map(clk=>clk,host_reset_n=>rst,run_ok=>run_ok,
 fclk=>fc,dev_n=>dev,address=>a,host_rx=>rx,host_tx=>tx,host_tx_oe_n=>hoe,
 phase_rx=>"0000",phase_tx=>p,phase_tx_oe_n=>poe,q3_rx=>'0',rddata_n=>'1',
 sense=>'0',q3_tx=>open,q3_tx_oe_n=>qoe,motor_n=>m,drive1_n=>d1,drive2_n=>d2,
 drive35_n=>open,hdsel=>open,dat1byte=>open,fixed_tx_oe_n=>foe,
 core_wrreq=>wr,core_wrdata=>wd,fpga_ready=>ready);
 process
 procedure disabled is begin
 assert hoe='1' and poe="1111" and qoe='1' and foe='1' and wr='0' and wd='0'
 report "wrapper fault inhibit" severity failure;
 end;
 procedure txn(ad:std_logic_vector(3 downto 0); value:std_logic_vector(7 downto 0)) is
 begin
 a<=ad; rx<=value; wait for 50 ns; dev<='0'; wait for 100 ns;
 dev<='1'; wait for 100 ns;
 end;
 begin
 wait for 50 ns; disabled;
 assert ready='0' report "ready during reset" severity failure;
 run_ok<='1'; wait for 1 ns; disabled;
 rst<='1';
 for i in 1 to 3 loop
 wait until rising_edge(clk); wait for 1 ns;
 if i<3 then disabled; assert ready='0' severity failure;
 else assert ready='1' and foe='0' and poe="0000" severity failure; end if;
 end loop;
 assert hoe='1' and qoe='1' and wr='0' and wd='0' severity failure;
 dev<='0'; a<=x"0"; wait for 1 ns;
 assert hoe='0' report "IWM read enable" severity failure;
 run_ok<='0'; wait for 1 ns; disabled;
 assert ready='1' report "readiness depends on RUN_OK" severity failure;
 dev<='1'; run_ok<='1'; wait for 1 ns; disabled;
 wait for 40 ns; dev<='0'; wait for 1 ns; assert hoe='0' severity failure;
 a<=x"1"; wait for 1 ns; assert hoe='1' report "IWM write bus contention" severity failure;
 rst<='0'; wait for 1 ns; disabled; assert ready='0' severity failure;
 dev<='1'; run_ok<='0'; wait for 50 ns; rst<='1'; wait for 50 ns;
 disabled; assert ready='1' severity failure;
 run_ok<='1'; wait for 1 ns; disabled; wait for 40 ns; assert foe='0' and poe="0000" and wr='0' and wd='0' severity failure;
 -- Enter ISM and exercise mixed direction outputs.
 txn(x"D",x"00"); txn(x"F",x"40"); txn(x"F",x"00");
 txn(x"F",x"40"); txn(x"F",x"40");
 txn(x"4",x"A5"); txn(x"5",x"01");
 assert poe="0101" and p="0101" and qoe='0' report "ISM direction mapping" severity failure;
 a<=x"C"; dev<='0'; wait for 1 ns;
 assert hoe='0' report "ISM read enable" severity failure;
 run_ok<='0'; wait for 1 ns; disabled;
 dev<='1'; run_ok<='1'; wait for 1 ns; disabled;
 wait for 40 ns;
 assert hoe='1' and poe="0000" and qoe='1' report "fault must clear ISM state" severity failure;
 rst<='0'; wait for 1 ns; disabled;
 assert ready='0' severity failure;
 dev<='1'; wait for 50 ns; rst<='1'; wait for 50 ns;
 assert poe="0000" and qoe='1' and hoe='1' and wr='0' and wd='0' report "ISM reset recovery" severity failure;
 -- Repeated sub-cycle faults must restart the release pipeline.
 dev<='1';
 for trial in 1 to 4 loop
 wait until falling_edge(clk); wait for 1 ns;
 run_ok<='0'; wait for 1 ns; disabled;
 assert ready='1' report "fault changed wrapper readiness" severity failure;
 run_ok<='1'; wait for 1 ns; disabled;
 for i in 1 to 3 loop
 wait until rising_edge(clk); wait for 1 ns;
 if i<3 then disabled;
 else assert foe='0' and poe="0000" and qoe='1' and wr='0' and wd='0'
 report "repeated fault recovery" severity failure; end if;
 end loop;
 end loop;
 -- Interrupt recovery after one clock; release must restart from zero.
 run_ok<='0'; wait for 1 ns; disabled;
 run_ok<='1'; wait until rising_edge(clk); wait for 1 ns; disabled;
 run_ok<='0'; wait for 1 ns; disabled;
 run_ok<='1';
 for i in 1 to 3 loop
 wait until rising_edge(clk); wait for 1 ns;
 if i<3 then disabled;
 else assert foe='0' and wr='0' and wd='0' report "restart recovery" severity failure; end if;
 end loop;
 -- Default write-enabled ISM request, then asynchronous fault and reset.
 for trial in 1 to 2 loop
 txn(x"D",x"00"); txn(x"F",x"40"); txn(x"F",x"00");
 txn(x"F",x"40"); txn(x"F",x"40");
 txn(x"7",x"90");
 assert wr='0' report "write without action" severity failure;
 txn(x"7",x"08");
 assert wr='1' report "default write capability missing" severity failure;
 if trial=1 then run_ok<='0'; else rst<='0'; end if;
 wait for 1 ns; disabled;
 run_ok<='1'; rst<='1'; wait for 50 ns;
 assert wr='0' and wd='0' report "stale write after recovery" severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
