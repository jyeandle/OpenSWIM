library ieee;
use ieee.std_logic_1164.all;
entity tb_top_direct_q3 is end;
architecture test of tb_top_direct_q3 is
 signal clk,fclk : std_logic := '0';
 signal reset_n : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal a,p,po : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,d1,d2,wr,wp,ism,fault : std_logic;
 signal hdsel,hdsel_oe : std_logic;
 signal q3 : std_logic := '0';
 signal pulse_count : natural := 0;
 signal last_pulse, pulse_gap : time := 0 ns;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5.208333 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_top generic map(PROGRAMMABLE_MFM=>true,EXPERIMENTAL_DIRECT_Q3=>true,NATIVE_ISM_Q3_MODE=>true) port map(clk,reset_n,fclk,dev_n,a,di,dout,oe,'1','0',p,po,d1,d2,wr,wp,ism,q3=>q3,q3_sync_enable=>'0',q3_fault=>fault,hdsel_out=>hdsel,hdsel_oe=>hdsel_oe);

 process(wp) begin if rising_edge(wp) then pulse_count<=pulse_count+1; pulse_gap<=now-last_pulse; last_pulse<=now; end if; end process;
 process(clk) begin
 if rising_edge(clk) and reset_n='1' then assert fault='0' report "unexpected top Q3 fault" severity failure; end if;
 end process;
 process
 type bytes is array(0 to 15) of std_logic_vector(7 downto 0);
 constant fixture: bytes := (x"18",x"41",x"2E",x"2E",x"18",x"18",x"1B",x"1B",x"2F",x"2F",x"19",x"19",x"97",x"1B",x"57",x"3B");
 procedure access_bus(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0); fallback : boolean := false; release_capture : boolean := false) is begin
 a<=ad; if release_capture then di<=not data; else di<=data; end if; q3<='0'; wait for 50 ns; dev_n<='0'; wait for 80 ns; q3<='1'; wait for 40 ns; if release_capture then di<=data; elsif not fallback then di<=not data; end if; wait for 40 ns; dev_n<='1'; wait for 200 ns; q3<='0'; wait for 520 ns;
 end;
 variable before_write : natural;
 variable cell_period : time;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 assert ism='0' and wr='0' and hdsel_oe='0' report "reset" severity failure;
 access_bus(x"1",x"00"); assert p(0)='1' severity failure;
 -- IWM mode register: distinguish Q3 byte from inverted DEV-release byte.
 access_bus(x"D",x"00");
 access_bus(x"F",x"15");
 a<=x"E"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(4 downto 0)="10101" report "IWM Q3 mode register capture mismatch" severity failure;
 dev_n<='1'; wait for 650 ns;
 -- No Q3 edge during DEV selection: mode write must use release byte.
 a<=x"F"; di<=x"EA"; wait for 50 ns; dev_n<='0';
 wait for 80 ns; di<=x"12"; wait for 40 ns; dev_n<='1'; wait for 720 ns;
 a<=x"E"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(4 downto 0)="10010" report "IWM DEV fallback mode register mismatch" severity failure;
 dev_n<='1'; wait for 650 ns;
 access_bus(x"F",x"00");
 access_bus(x"C",x"00"); access_bus(x"E",x"00");
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM entry" severity failure;
 -- Setup write uses old synchronous mode; following write uses DEV fallback.
 access_bus(x"5",x"01");
 assert hdsel_oe='1' and hdsel='0' report "HDSEL initial output" severity failure;
 access_bus(x"7",x"20",release_capture=>true);
 assert hdsel_oe='1' and hdsel='1' report "HDSEL set" severity failure;
 access_bus(x"6",x"20",release_capture=>true);
 assert hdsel_oe='1' and hdsel='0' report "HDSEL clear" severity failure;
 access_bus(x"4",x"35",release_capture=>true);
 a<=x"C"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"35" report "native asynchronous phase write mismatch" severity failure;
 dev_n<='1'; wait for 650 ns;
 access_bus(x"5",x"00",release_capture=>true);
 assert hdsel_oe='0' report "Q3 input restoration" severity failure;
 access_bus(x"4",x"53");
 a<=x"C"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"53" report "native synchronous phase write mismatch" severity failure;
 dev_n<='1'; wait for 650 ns;
 access_bus(x"6",x"00");
 for i in fixture'range loop access_bus(x"3",fixture(i)); end loop;
 access_bus(x"7",x"92"); -- motor, write, drive 1
 access_bus(x"0",x"00"); access_bus(x"0",x"00");
 access_bus(x"7",x"08"); -- ACTION
 wait for 1 us;
 assert wr='1' report "default write gate not enabled" severity failure;
 reset_n<='0'; wait for 100 ns;
 assert wr='0' and wp='0' and hdsel_oe='0' report "reset failed to inhibit writing" severity failure;
 reset_n<='1'; wait for 100 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM reentry after reset" severity failure;
 access_bus(x"5",x"01");
 access_bus(x"7",x"20",release_capture=>true);
 assert hdsel_oe='1' and hdsel='1' report "HDSEL reset fixture" severity failure;
 -- Exit ISM while HDSEL is driven, without a hardware reset.
 access_bus(x"6",x"40",release_capture=>true);
 assert ism='0' and hdsel_oe='0' report "ISM exit did not release HDSEL" severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"15");
 a<=x"E"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(4 downto 0)="10101" report "IWM Q3 capture after ISM exit" severity failure;
 dev_n<='1'; wait for 650 ns;
 -- Reenter ISM and recreate the actively driven reset fixture.
 access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM reentry after mode exit" severity failure;
 access_bus(x"5",x"01",release_capture=>true);
 access_bus(x"7",x"20",release_capture=>true);
 assert hdsel_oe='1' and hdsel='1' report "HDSEL reset fixture after reentry" severity failure;
 reset_n<='0'; wait for 1 ns;
 assert hdsel_oe='0' report "reset did not release driven HDSEL" severity failure;
 wait for 100 ns;
 reset_n<='1'; wait for 100 ns;
 assert ism='0' and hdsel_oe='0' and wr='0' report "IWM reset recovery" severity failure;
 -- IWM serial write: Q3 captures FF while DEV release presents 00.
 access_bus(x"D",x"00"); access_bus(x"F",x"04");
 access_bus(x"9",x"00");
 assert wr='1' report "IWM write gate not enabled" severity failure;
 before_write:=pulse_count;
 access_bus(x"F",x"FF");
 wait for 40 us;
 assert pulse_count=before_write+8 report "IWM Q3 serial byte pulse count mismatch" severity failure;
 cell_period:=pulse_gap;
 assert abs(cell_period-4 us)<11 ns report "IWM slow absolute cell period" severity failure;
 -- Complementary patterns distinguish captured data from the release byte.
 before_write:=pulse_count;
 access_bus(x"F",x"00"); wait for 40 us;
 assert pulse_count=before_write report "IWM zero byte generated pulses" severity failure;
 before_write:=pulse_count;
 access_bus(x"F",x"80"); wait for 40 us;
 assert pulse_count=before_write+1 report "IWM single-bit byte pulse count" severity failure;
 before_write:=pulse_count;
 access_bus(x"F",x"E0"); wait for 40 us;
 assert pulse_count=before_write+3 report "IWM three-bit byte pulse count" severity failure;
 -- Asymmetric byte: MSB-first C1 has final gap of six cells.
 before_write:=pulse_count;
 access_bus(x"F",x"C1"); wait for 40 us;
 assert pulse_count=before_write+3 report "IWM C1 pulse count" severity failure;
 assert abs(pulse_gap-6*cell_period)<100 ns report "IWM C1 MSB-first final pulse gap" severity failure;
 -- Reversed pattern 83 has final gap of one cell.
 before_write:=pulse_count;
 access_bus(x"F",x"83"); wait for 40 us;
 assert pulse_count=before_write+3 report "IWM 83 pulse count" severity failure;
 assert abs(pulse_gap-cell_period)<100 ns report "IWM 83 MSB-first final pulse gap" severity failure;
 -- Queue byte B after the first pulse of byte A, while A is shifting.
 before_write:=pulse_count;
 access_bus(x"F",x"81");
 if pulse_count=before_write then
  wait until pulse_count=before_write+1 for 10 us;
 end if;
 assert pulse_count=before_write+1 report "IWM first byte did not start" severity failure;
 access_bus(x"F",x"C3");
 wait until pulse_count=before_write+2 for 40 us;
 assert pulse_count=before_write+2 report "IWM first byte final pulse missing" severity failure;
 assert abs(pulse_gap-7*cell_period)<100 ns report "IWM first byte spacing" severity failure;
 wait until pulse_count=before_write+3 for 10 us;
 assert pulse_count=before_write+3 report "IWM queued byte missing" severity failure;
 assert abs(pulse_gap-cell_period)<100 ns report "IWM inter-byte gap" severity failure;
 wait for 40 us;
 assert pulse_count=before_write+6 report "IWM consecutive byte pulse count" severity failure;
 -- No Q3 edge: capture release byte 01 instead of initial FE.
 before_write:=pulse_count;
 a<=x"F"; di<=x"FE"; wait for 50 ns; dev_n<='0';
 wait for 80 ns; di<=x"01"; wait for 40 ns; dev_n<='1'; wait for 720 ns;
 wait for 40 us;
 assert pulse_count=before_write+1 report "IWM serial DEV fallback pulse count" severity failure;
 reset_n<='0'; wait for 100 ns;
 assert wr='0' and wp='0' report "IWM write reset inhibition" severity failure;
 -- Fast IWM mode: bit 3 selects the 2 us RTL cell period.
 reset_n<='1'; wait for 100 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"0C"); access_bus(x"9",x"00");
 before_write:=pulse_count;
 access_bus(x"F",x"FF"); wait for 40 us;
 assert pulse_count=before_write+8 report "IWM fast pulse count" severity failure;
 assert abs(pulse_gap-2 us)<11 ns report "IWM fast absolute cell period" severity failure;
 -- After the serializer runs empty, Q6 low/Q7 high exposes handshake.
 a<=x"C"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(7 downto 6)="10" report "IWM empty/underrun handshake" severity failure;
 dev_n<='1'; wait for 650 ns;
 -- Restore write selection and confirm transmission can resume.
 access_bus(x"D",x"00");
 before_write:=pulse_count;
 access_bus(x"F",x"FF"); wait for 40 us;
 assert pulse_count=before_write+8 report "IWM transmission after underrun" severity failure;
 reset_n<='0'; wait for 100 ns;
 assert wr='0' and wp='0' report "IWM fast reset inhibition" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;

 end process;
end;
