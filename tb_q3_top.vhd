library ieee;
use ieee.std_logic_1164.all;
entity tb_q3_top is end;
architecture test of tb_q3_top is
 signal clk,fclk,reset_n,q3 : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal a,p,po : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal ism,oe,qo,qt,hd,wr,wp : std_logic;
begin
 clk<=not clk after 5 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_top generic map(CLK_HZ=>100000000,EXPERIMENTAL_Q3_CAPTURE=>true,IWM_MOTOR_TICKS=>128)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,
 host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>'1',sense=>'0',
 phases=>p,phases_oe=>po,drive1=>open,drive2=>open,wrreq=>wr,wrdata=>wp,ism_mode=>ism,
 q3_hdsel_oe=>qo,q3_hdsel_out=>qt,ism_head_select=>hd,q3_in=>q3);
 assert reset_n/='1' or (wr='0' and wp='0') report "write protection" severity failure;
 process
 procedure bus_access(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 a<=ad; di<=data; q3<='0'; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 procedure phase_write(first,last:std_logic_vector(7 downto 0)) is begin
 a<=x"4"; di<=first; q3<='0'; wait for 50 ns; dev_n<='0'; wait for 50 ns;
 q3<='1'; wait for 40 ns; q3<='0'; di<=last; wait for 60 ns; dev_n<='1'; wait for 150 ns;
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 -- Exact Macintosh unlock bytes must be ignored during motor countdown.
 bus_access(x"9",x"00"); bus_access(x"8",x"00"); bus_access(x"D",x"00");
 bus_access(x"F",x"57"); bus_access(x"F",x"17");
 bus_access(x"F",x"57"); bus_access(x"F",x"57");
 assert ism='0' report "unlock during countdown" severity failure;
 wait for 10 us;
 bus_access(x"F",x"57"); assert ism='0' severity failure;
 bus_access(x"F",x"17"); assert ism='0' severity failure;
 bus_access(x"F",x"57"); assert ism='0' severity failure;
 bus_access(x"F",x"57"); assert ism='1' report "Macintosh unlock after expiry failed" severity failure;
 reset_n<='0'; wait for 100 ns; reset_n<='1'; wait for 100 ns;

 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' and qo='0' severity failure;
 phase_write(x"A5",x"69"); assert po=x"A" and p=x"5" report "Q3 input capture" severity failure;
 bus_access(x"5",x"01"); assert qo='1' and qt='0' and hd='0' severity failure;
 bus_access(x"7",x"20"); assert qo='1' and qt='1' and hd='1' report "HDSEL set" severity failure;
 bus_access(x"6",x"20"); assert qo='1' and qt='0' and hd='0' report "HDSEL clear" severity failure;
 phase_write(x"A5",x"69"); assert po=x"6" and p=x"9" report "HDSEL output disables capture" severity failure;
 bus_access(x"5",x"00"); assert qo='0' severity failure;
 bus_access(x"7",x"20"); assert qo='0' and hd='1' report "dedicated HDSEL independent of multiplexed OE" severity failure;
 bus_access(x"6",x"20"); assert qo='0' and hd='0' severity failure;
 phase_write(x"3C",x"F0"); assert po=x"3" and p=x"C" report "Q3 reenabled" severity failure;
 bus_access(x"4",x"F0"); assert po=x"F" and p=x"0" report "no edge fallback" severity failure;
 bus_access(x"6",x"40"); assert ism='0' and qo='0' severity failure;
 -- Reenter ISM and actively drive the multiplexed output before reset.
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' severity failure;
 bus_access(x"5",x"01"); bus_access(x"7",x"20");
 assert qo='1' and qt='1' and hd='1' severity failure;
 reset_n<='0'; wait for 1 ns;
 assert qo='0' report "reset must release multiplexed pin" severity failure;
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 assert ism='0' and qo='0' severity failure;
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' and qo='0' report "reset restores Q3 input" severity failure;
 phase_write(x"A5",x"69"); assert po=x"A" and p=x"5" report "Q3 capture after reset" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
