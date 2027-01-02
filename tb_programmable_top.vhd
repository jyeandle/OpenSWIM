library ieee;
use ieee.std_logic_1164.all;
entity tb_programmable_top is end;
architecture test of tb_programmable_top is
 signal q3 : std_logic := '0';
 signal fhalf : time := 32 ns;
 signal qhalf : time := 255428 ps;
 signal expected_tick : time := 32 ns;
 signal clk,fclk : std_logic := '0';
 signal reset_n : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal a,p,po : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,d1,d2,wrreq,wrdata,ism : std_logic;
 signal hdsel_out,hdsel_oe : std_logic;
 signal wr_rises : natural := 0;
 signal recovery_window : boolean := false;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns; process begin wait for fhalf; fclk<=not fclk; end process;
 process begin wait for qhalf; q3<=not q3; end process;
 dut: entity work.swim_top generic map(CLK_HZ=>100000000, PROGRAMMABLE_MFM=>true, EXPERIMENTAL_Q3_CAPTURE=>true) port map(clk=>clk, reset_n=>reset_n, fclk=>fclk, dev_n=>dev_n,
 address=>a, host_data_in=>di, host_data_out=>dout, host_data_oe=>oe,
 rddata_n=>'1', sense=>'0', phases=>p, phases_oe=>po,
 drive1=>d1, drive2=>d2, wrreq=>wrreq, wrdata=>wrdata, ism_mode=>ism, q3_in=>q3, q3_hdsel_out=>hdsel_out, q3_hdsel_oe=>hdsel_oe);
 process(wrdata, recovery_window)
  variable last_rise, min_width, max_width, min_gap, max_gap, delta : time := 0 ns;
  variable rises, widths, gaps : natural := 0;
 begin
  if recovery_window'event then
   if recovery_window then
    rises := 0; widths := 0; gaps := 0;
    last_rise := 0 ns; min_width := 0 ns; max_width := 0 ns;
    min_gap := 0 ns; max_gap := 0 ns;
   else
    assert rises=16 and widths=16 and gaps=15 report "Recovery pulse or interval count mismatch" severity failure;
    assert min_width>=2*expected_tick-10 ns and max_width<=2*expected_tick+10 ns report "Recovery pulse width outside fixture bounds" severity failure;
    assert min_gap>=63*expected_tick-10 ns and max_gap<=63*expected_tick+10 ns report "Recovery pulse spacing outside fixture bounds" severity failure;
    report "REC_WRDATA rises=" & natural'image(rises) &
     " widths=" & natural'image(widths) & " min_width=" & time'image(min_width) &
     " max_width=" & time'image(max_width) & " gaps=" & natural'image(gaps) &
     " min_gap=" & time'image(min_gap) & " max_gap=" & time'image(max_gap);
   end if;
  end if;
  if rising_edge(wrdata) then
   wr_rises <= wr_rises + 1;
   if recovery_window then
    if rises > 0 then
     delta := now - last_rise;
     if gaps = 0 or delta < min_gap then min_gap := delta; end if;
     if delta > max_gap then max_gap := delta; end if;
     gaps := gaps + 1;
    end if;
    rises := rises + 1; last_rise := now;
   end if;
  elsif falling_edge(wrdata) and recovery_window and rises > widths then
   delta := now - last_rise;
   if widths = 0 or delta < min_width then min_width := delta; end if;
   if delta > max_width then max_width := delta; end if;
   widths := widths + 1;
  end if;
 end process;
 process
 type bytes is array(0 to 15) of std_logic_vector(7 downto 0);
 constant fixture: bytes := (x"18",x"41",x"2E",x"2E",x"18",x"18",x"1B",x"1B",x"2F",x"2F",x"19",x"19",x"97",x"1B",x"57",x"3B");
 variable recovery_start : natural;
 procedure access_bus(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 -- IWM writes require a rising Q3 OR /DEV edge. Release during Q3 low.
 if ism='0' and ad(0)='1' then wait until falling_edge(q3); end if;
 a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 assert ism='0' and wrreq='0' report "reset" severity failure;
 access_bus(x"1",x"00"); assert p(0)='1' severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM entry" severity failure;
 access_bus(x"6",x"00");
 for i in fixture'range loop access_bus(x"3",fixture(i)); end loop;
 access_bus(x"7",x"92"); -- motor, write, drive 1
 access_bus(x"0",x"00"); access_bus(x"0",x"00");
 access_bus(x"7",x"08"); -- ACTION
 wait for 1 us;
 a<=x"F"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(7)='1' report "TX FIFO did not drain" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"08");
 access_bus(x"5",x"12"); a<=x"D"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"12" report "setup read" severity failure;
 dev_n<='1'; wait for 150 ns; access_bus(x"6",x"40"); assert ism='0' report "ISM exit" severity failure;
 -- Fresh reset isolates the invalid-parameter mode-transition fixture.
 reset_n<='0'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 for i in fixture'range loop
  if i=12 then access_bus(x"3",x"96"); else access_bus(x"3",fixture(i)); end if;
 end loop;
 access_bus(x"7",x"10"); access_bus(x"0",x"00"); access_bus(x"7",x"08");
 wait for 10 us;
 a<=x"E"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(3)='0' and dout(4)='1' report "Fault did not clear ACTION" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"40"); assert ism='0' severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 a<=x"E"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(3)='0' and dout(4)='1' report "Faulted ACTION restarted on reentry" severity failure;
 dev_n<='1'; wait for 150 ns;
 a<=x"A"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"08" report "Fault not retained across mode switch" severity failure;
 dev_n<='1'; wait for 150 ns;
 -- Valid parameters, empty FIFO: exercise integrated starvation and mode retention.
 reset_n<='0'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 for i in fixture'range loop access_bus(x"3",fixture(i)); end loop;
 access_bus(x"7",x"92"); access_bus(x"7",x"08");
 wait for 200 us;
 a<=x"E"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(3)='0' and dout(4)='1' and wrreq='0' and wrdata='0' report "Starvation did not terminate write ACTION" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"40"); assert ism='0' severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 a<=x"A"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"01" report "Starvation error not retained across mode switch" severity failure;
 dev_n<='1'; wait for 150 ns;
 a<=x"A"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"00" report "Starvation error did not clear on read" severity failure;
 dev_n<='1'; wait for 150 ns;
 -- Restart in ISM after starvation, without reset or mode transition.
 for attempt in 1 to 2 loop
  recovery_start := wr_rises;
  recovery_window <= true;
  access_bus(x"0",x"00"); access_bus(x"0",x"00");
  access_bus(x"7",x"08");
  wait for 1 us;
  a<=x"F"; dev_n<='0'; wait for 100 ns;
  assert oe='1' and dout(7)='1' report "Recovery FIFO did not drain" severity failure;
  dev_n<='1'; wait for 150 ns;
  wait for 200 us;
  a<=x"E"; dev_n<='0'; wait for 100 ns;
  assert oe='1' and dout(3)='0' and dout(4)='1' and wrreq='0' and wrdata='0' report "Recovery did not terminate on renewed starvation" severity failure;
  assert wr_rises > recovery_start report "Recovery generated no WRDATA rising edges" severity failure;
  -- Two unmarked zero bytes encode to sixteen clock transitions.
  -- Enforce complete transition count for this fixture.
  report "REC_FINAL_TRANSITION expected=16 observed=" &
   natural'image(wr_rises - recovery_start);
  assert wr_rises - recovery_start = 16
   report "REC_FINAL_TRANSITION count differs from complete MFM sequence"
   severity failure;
  recovery_window <= false;
  dev_n<='1'; wait for 150 ns;
  a<=x"A"; dev_n<='0'; wait for 100 ns;
  assert oe='1' and dout=x"01" report "Recovery starvation error missing" severity failure;
  dev_n<='1'; wait for 150 ns;
 end loop;
 -- Exercise actual FCLK/Q3 ratios and both ISM setup divider settings.
 for platform in 0 to 1 loop
  if platform=0 then fhalf<=31914 ps; qhalf<=255428 ps;
  else fhalf<=34921 ps; qhalf<=250 ns; end if;
  for div in 0 to 1 loop
   reset_n<='0'; wait for 1 us; reset_n<='1'; wait for 1 us;
   expected_tick<=fhalf*(div+1);
   access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
   assert ism='1' report "PLATFORM_TOP ISM entry" severity failure;
   for i in fixture'range loop access_bus(x"3",fixture(i)); end loop;
   if div=0 then access_bus(x"5",x"00"); else access_bus(x"5",x"08"); end if;
   access_bus(x"7",x"92");
   recovery_window<=true;
   access_bus(x"0",x"00"); access_bus(x"0",x"00"); access_bus(x"7",x"08");
   wait for 400 us;
   recovery_window<=false;
   a<=x"E"; dev_n<='0'; wait for 100 ns;
   assert oe='1' and dout(3)='0' and wrreq='0' and wrdata='0' report "PLATFORM_TOP termination" severity failure;
   dev_n<='1'; wait for 150 ns;
   a<=x"A"; dev_n<='0'; wait for 100 ns;
   assert oe='1' and dout=x"01" report "PLATFORM_TOP starvation" severity failure;
   dev_n<='1'; wait for 150 ns;
   report "PLATFORM_TOP_PASS platform=" & integer'image(platform) & " divide=" & integer'image(div);
  end loop;
 end loop;
 -- Logical Q3/HDSEL ownership and output polarity; not board-level electrical qualification.
 reset_n<='0'; wait for 100 ns;
 assert hdsel_oe='0' and hdsel_out='0' report "HDSEL reset ownership" severity failure;
 reset_n<='1'; wait for 100 ns;
 assert hdsel_oe='0' and hdsel_out='0' report "IWM Q3 input ownership" severity failure;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 for attempt in 1 to 2 loop
  access_bus(x"5",x"00"); access_bus(x"7",x"20");
  assert hdsel_oe='0' and hdsel_out='0' report "ISM Q3 input ownership" severity failure;
  access_bus(x"5",x"01");
  assert hdsel_oe='1' and hdsel_out='1' report "HDSEL high output" severity failure;
  access_bus(x"6",x"20");
  assert hdsel_oe='1' and hdsel_out='0' report "HDSEL low output" severity failure;
  access_bus(x"7",x"20");
  assert hdsel_oe='1' and hdsel_out='1' severity failure;
  access_bus(x"5",x"00");
  assert hdsel_oe='0' and hdsel_out='0' report "HDSEL release" severity failure;
  report "HDSEL_PASS attempt=" & integer'image(attempt);
 end loop;
 access_bus(x"5",x"01"); access_bus(x"6",x"40");
 assert ism='0' and hdsel_oe='0' and hdsel_out='0' report "HDSEL release on IWM entry" severity failure;
 report "top smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
