library ieee;
use ieee.std_logic_1164.all;
entity tb_swim_top is end;
architecture test of tb_swim_top is
 signal clk,fclk : std_logic := '0';
 signal reset_n : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal q3_in : std_logic := '0';
 signal a,p,po : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,d1,d2,wr,wp,ism,motor_state,head_select,drive35,q3_out,q3_oe,drive35_n : std_logic;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_top generic map(CLK_HZ=>100000000,FCLK_HZ=>32,IWM_MOTOR_TICKS=>32,EXPERIMENTAL_Q3_CAPTURE=>true,EXPERIMENTAL_SHARED_PHASE=>true,EXPERIMENTAL_PHASE_READBACK=>true,PROGRAMMABLE_MFM=>true,EXPERIMENTAL_ISM_MOTOR_TIMER=>true,EXPERIMENTAL_CORRECTION=>true) port map(clk,reset_n,fclk,dev_n,a,di,dout,oe,'1','0',p,po,d1,d2,wr,wp,ism,motor_state,open,"0000",head_select,drive35,q3_out,q3_oe,drive35_n,q3_in);
 assert reset_n/='1' or (wr='0' and wp='0') report "default write protection violated" severity failure;
 process
 procedure access_bus(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 assert ism='0' and wr='0' and motor_state='0' and head_select='0' and drive35='0' and drive35_n='1' and q3_oe='0' and q3_out='0' report "reset" severity failure;
 access_bus(x"F",x"00"); a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(6 downto 0)="0111111" report "IWM handshake reserved bits" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"E",x"00");
 access_bus(x"9",x"00"); assert motor_state='1' report "IWM motor on" severity failure;
 assert drive35_n='1' report "drive35 inactive in IWM" severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"FF");
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(6)='1' report "IWM write session not active during polling" severity failure;
 dev_n<='1'; wait for 150 ns;
 wait for 100 us;
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(6)='0' report "IWM underrun not reported" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"FF");
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(6)='0' report "IWM refill cleared underrun" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"E",x"00");
 access_bus(x"D",x"00"); access_bus(x"F",x"FF");
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(6)='1' report "IWM new session failed to recover" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"E",x"00");
 access_bus(x"8",x"00"); assert motor_state='1' report "IWM motor delay" severity failure;
 wait for 3 us; assert motor_state='0' report "IWM motor timeout" severity failure;
 access_bus(x"1",x"00"); assert p(0)='1' severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM entry" severity failure;
 assert head_select='0' report "head select initial" severity failure;
 assert q3_oe='0' and q3_out='0' report "Q3 input initial" severity failure;
 access_bus(x"5",x"01"); assert q3_oe='1' and q3_out='0' report "HDSEL output low" severity failure;
 access_bus(x"7",x"20"); assert head_select='1' report "head select set" severity failure;
 assert q3_oe='1' and q3_out='1' report "HDSEL output high" severity failure;
 access_bus(x"5",x"00"); assert q3_oe='0' and q3_out='0' and head_select='1' report "Q3 direction release" severity failure;
 access_bus(x"5",x"01"); assert q3_oe='1' and q3_out='1' report "HDSEL direction restore" severity failure;
 access_bus(x"6",x"20"); assert head_select='0' report "head select clear" severity failure;
 assert q3_oe='1' and q3_out='0' report "HDSEL clear" severity failure;
 access_bus(x"5",x"00");
 access_bus(x"7",x"80"); assert motor_state='1' report "ISM motor set" severity failure;
 access_bus(x"6",x"80"); assert motor_state='0' report "ISM motor clear" severity failure;
 assert drive35='0' and drive35_n='1' report "drive35 initial" severity failure;
 access_bus(x"5",x"02"); assert drive35='1' and drive35_n='0' report "drive35 set" severity failure;
 access_bus(x"5",x"00"); assert drive35='0' and drive35_n='1' report "drive35 clear" severity failure;
 -- No flux is present: correction readback must not pop an empty FIFO.
 access_bus(x"5",x"10");
 access_bus(x"7",x"08"); wait for 10 us; access_bus(x"6",x"08");
 for i in 0 to 3 loop
 a<=x"8"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"00" report "idle correction readback" severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 a<=x"A"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"00" report "correction read caused FIFO underrun" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"5",x"12"); assert drive35='1' and drive35_n='0' severity failure; a<=x"D"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"12" report "setup read" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"7",x"20"); assert head_select='1' severity failure;
 access_bus(x"5",x"13"); assert q3_oe='1' and q3_out='1' severity failure;
 access_bus(x"6",x"40"); assert q3_oe='0' and q3_out='0' report "Q3 mode exit" severity failure; assert ism='0' and head_select='0' and drive35='0' and drive35_n='1' report "ISM exit" severity failure;
 -- Retained setup bit must not prevent IWM Q3 input capture.
 -- A held-high Q3 suppresses the IWM write access, then low Q3 permits it.
 a<=x"9"; di<=x"00"; q3_in<='1'; wait for 50 ns;
 dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 assert motor_state='0' report "IWM exit retained HDSEL incorrectly bypasses Q3 capture" severity failure;
 q3_in<='0'; wait for 50 ns;
 access_bus(x"9",x"00"); assert motor_state='1' report "IWM restart" severity failure;
 reset_n<='0'; wait for 1 ns; assert motor_state='0' report "motor reset override" severity failure;
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 access_bus(x"7",x"20"); assert head_select='1' severity failure;
 access_bus(x"5",x"03"); assert drive35='1' and drive35_n='0' and q3_oe='1' and q3_out='1' severity failure;
 reset_n<='0'; wait for 1 ns; assert drive35='0' and drive35_n='1' and q3_oe='0' and q3_out='0' severity failure; assert head_select='0' report "head select reset override" severity failure;
 report "top smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
