library ieee;
use ieee.std_logic_1164.all;
entity tb_ism_motor_timer is end;
architecture test of tb_ism_motor_timer is
 signal clk,fclk,reset_n : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := x"0";
 signal di : std_logic_vector(7 downto 0) := x"00";
 signal ism,motor,d1,d2,wr,wp,ref_tick : std_logic;
 signal boundary_check : boolean := false;
 signal boundary_done : boolean := false;
 signal raw_motor : std_logic;
 signal dout : std_logic_vector(7 downto 0);
 signal oe : std_logic;
begin
 clk<=not clk after 5 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_top
 generic map(CLK_HZ=>100000000,EXPERIMENTAL_ISM_MOTOR_TIMER=>true,ISM_MOTOR_TICKS=>64)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,
 host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>'1',sense=>'0',
 phases=>open,phases_oe=>open,drive1=>d1,drive2=>d2,wrreq=>wr,wrdata=>wp,ism_mode=>ism,motor_state=>motor);
 ref_sync: entity work.swim_fclk_sync port map(clk,not reset_n,fclk,ref_tick);
 -- Observe the raw MotorOn bit via a second, legacy-configured controller.
 legacy: entity work.swim_top generic map(CLK_HZ=>100000000)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,
 host_data_in=>di,host_data_out=>open,host_data_oe=>open,rddata_n=>'1',sense=>'0',
 phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>open,wrdata=>open,ism_mode=>open,motor_state=>raw_motor);
 process
 begin
 wait until boundary_check;
 wait until raw_motor='0';
 -- First clock after raw falling edge loads the counter, not a decrement.
 wait until rising_edge(clk); wait for 1 ns;
 assert motor='1' report "hold at counter load" severity failure;
 for i in 1 to 64 loop
 loop
 wait until rising_edge(clk);
 exit when ref_tick='1';
 end loop;
 wait for 1 ns;
 if i<64 then
 assert motor='1' and d1='1' report "early expiration at tick " & integer'image(i) severity failure;
 else
 assert motor='0' and d1='0' report "late expiration at tick 64" severity failure;
 end if;
 end loop;
 boundary_done<=true;
 wait;
 end process;
 assert reset_n/='1' or (wr='0' and wp='0') report "write protection" severity failure;
 process
 procedure bus_access(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 procedure check_motor_handshake(expected : std_logic) is begin
 a<=x"F"; wait for 20 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(4)=expected report "effective motor handshake" severity failure;
 dev_n<='1'; wait for 100 ns;
 end;
 procedure arm is begin
 bus_access(x"7",x"08"); bus_access(x"6",x"08");
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' severity failure;
 bus_access(x"7",x"82"); assert motor='1' and d1='1' and d2='0' severity failure;
 bus_access(x"6",x"80"); assert motor='0' and d1='0' report "disabled immediate off" severity failure;
 bus_access(x"5",x"80");
 bus_access(x"7",x"80"); bus_access(x"6",x"80");
 assert motor='0' and d1='0' report "unarmed immediate off" severity failure;
 bus_access(x"7",x"80"); arm; boundary_check<=true; bus_access(x"6",x"80");
 assert motor='1' and d1='1' and d2='0' report "armed hold" severity failure;
 check_motor_handshake('1');
 wait for 1 us; assert motor='1' and d1='1' report "premature timeout" severity failure;
 wait for 4 us; assert boundary_done report "boundary check incomplete" severity failure; assert motor='0' and d1='0' report "timeout" severity failure;
 check_motor_handshake('0');
 bus_access(x"7",x"80"); arm; bus_access(x"6",x"80");
 assert motor='1' severity failure;
 bus_access(x"7",x"80"); wait for 5 us;
 assert motor='1' and d1='1' report "restart cancellation" severity failure;
 bus_access(x"6",x"80"); assert motor='0' report "arm consumed" severity failure;
 bus_access(x"7",x"80"); arm; bus_access(x"6",x"80");
 assert motor='1' severity failure;
 bus_access(x"5",x"00"); assert motor='0' and d1='0' report "disable cancellation" severity failure;
 bus_access(x"5",x"80"); bus_access(x"7",x"80"); arm; bus_access(x"6",x"80");
 assert motor='1' severity failure;
 reset_n<='0'; wait for 1 ns;
 assert motor='0' and d1='0' and d2='0' report "reset cancellation" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
