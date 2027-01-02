library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_q3_capture is end;
architecture test of tb_q3_capture is
 signal half_clk : time := 5 ns;
 signal clk,reset_n,q3,enable : std_logic := '0';
 signal dev_n,ism : std_logic := '1';
 signal a,aa : std_logic_vector(3 downto 0) := x"4";
 signal di,wd : std_logic_vector(7 downto 0) := x"00";
 signal oe,access_s,write_s : std_logic;
 signal capture_d7 : std_logic := '0';
 signal rd, dout : std_logic_vector(7 downto 0) := x"00";
 signal data_skew : natural range 0 to 3 := 0;
 signal stress_delay : time := 0 ns;
 signal skew_case : natural range 0 to 2 := 0;
 signal q3_d,dev_d : std_logic;
 signal di_d : std_logic_vector(7 downto 0);
 signal turn_monitor : boolean := false;
 signal turn_count : natural := 0;
 signal turn_bad : boolean := false;
 signal turn_first,turn_second : std_logic_vector(3 downto 0) := x"0";
 signal turn_first_write,turn_second_write : std_logic := '0';
 signal burst : boolean := false;
 signal burst_count : natural := 0;
begin
 process begin wait for half_clk; clk<=not clk; end process;
 q3_d <= transport q3 after stress_delay when skew_case=1 else q3;
 dev_d <= transport dev_n after stress_delay when skew_case=2 else dev_n;
 data_bits: for i in 0 to 7 generate
  di_d(i) <= transport di(i) after i*900 ps/7 when data_skew=1 else
             di(i) after (7-i)*900 ps/7 when data_skew=2 else
             di(i) after (i mod 2)*900 ps when data_skew=3 else di(i);
 end generate;
 dut: entity work.swim_host_bus port map(clk=>clk,reset_n=>reset_n,dev_n=>dev_d,
 ism_selected=>ism,address=>a,data_in=>di_d,read_data=>rd,data_out=>dout,
 write_data=>wd,data_oe=>oe,access_strobe=>access_s,write_strobe=>write_s,
 access_address=>aa,capture_d7=>capture_d7,q3_in=>q3_d,q3_enable=>enable);
 process(clk)
 begin
  if rising_edge(clk) then
   if not turn_monitor then turn_count<=0; turn_bad<=false;
   elsif access_s='1' then
    if turn_count=0 then
     if aa/=turn_first or write_s/=turn_first_write or (write_s='1' and wd/=x"36") then turn_bad<=true; end if;
    elsif turn_count=1 then
     if aa/=turn_second or write_s/=turn_second_write or (write_s='1' and wd/=x"C9") then turn_bad<=true; end if;
    else turn_bad<=true; end if;
    turn_count<=turn_count+1;
   end if;
  end if;
 end process;
 process(access_s)
 begin
 if rising_edge(access_s) and burst then
 assert write_s='1' report "burst write strobe" severity failure;
 case burst_count is
 when 0 => assert aa=x"4" and wd=x"A5" report "first burst byte corrupted" severity failure;
 when 1 => assert aa=x"5" and wd=x"3C" report "second burst byte corrupted" severity failure;
 when 2 => assert aa=x"4" and wd=x"72" report "stale Q3 byte in fallback transaction" severity failure;
 when 3 => assert aa=x"5" and wd=x"B6" report "capture after fallback corrupted" severity failure;
 when others => assert false report "extra burst transaction" severity failure;
 end case;
 burst_count<=burst_count+1;
 end if;
 end process;
 process
 variable first_read, second_read : boolean;
 variable idle_gap : time;
 variable pattern : std_logic_vector(7 downto 0);
 procedure txn(ad:std_logic_vector(3 downto 0); en,mode,edge_present:std_logic;
 expected:std_logic_vector(7 downto 0); expected_write:std_logic) is begin
 a<=ad; enable<=en; ism<=mode; q3<='0'; di<=x"11"; wait for 50 ns;
 dev_n<='0'; wait for 50 ns;
 di<=x"A5"; wait for 20 ns; q3<=edge_present; wait for 30 ns;
 q3<='0'; di<=x"3C"; wait for 30 ns; q3<=edge_present; wait for 30 ns;
 q3<='0'; di<=x"69"; wait for 50 ns; dev_n<='1';
 wait until access_s='1' for 100 ns;
 assert access_s='1' and write_s=expected_write and aa=ad report "transaction metadata" severity failure;
 if expected_write='1' then assert wd=expected report "Q3 write byte mismatch" severity failure; end if;
 wait for 100 ns;
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 txn(x"4",'1','1','1',x"A5",'1');
 txn(x"4",'1','1','0',x"69",'1');
 txn(x"4",'0','1','1',x"69",'1');
 txn(x"C",'1','1','1',x"00",'0');
 txn(x"4",'1','1','1',x"A5",'1');
 txn(x"4",'0','1','0',x"69",'1');
 txn(x"F",'0','0','1',x"69",'1');
 txn(x"F",'1','0','1',x"69",'1');
 txn(x"F",'1','0','0',x"69",'1');
 txn(x"E",'1','0','1',x"00",'0');
 reset_n<='0'; wait for 20 ns; reset_n<='1'; wait for 100 ns;
 txn(x"4",'1','1','0',x"69",'1');
 -- IWM release while Q3 remains high must retain the latest Q3 byte.
 a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11"; wait for 50 ns;
 dev_n<='0'; wait for 50 ns; di<=x"A5"; q3<='1'; wait for 30 ns;
 q3<='0'; wait for 30 ns; di<=x"3C"; q3<='1'; wait for 30 ns;
 di<=x"69"; wait for 30 ns; dev_n<='1';
 wait until access_s='1' for 100 ns;
 assert access_s='1' and write_s='1' and wd=x"3C" report "IWM latest OR edge" severity failure;
 q3<='0'; ism<='1'; wait for 100 ns;
 -- Q3 held high: OR never falls; no write completion is permitted.
 a<=x"F"; ism<='0'; enable<='1'; q3<='1'; di<=x"55"; wait for 50 ns;
 dev_n<='0'; wait for 100 ns; dev_n<='1';
 wait until access_s='1' or write_s='1' for 100 ns;
 assert access_s='0' and write_s='0' report "IWM write without OR edge" severity failure;
 q3<='0'; ism<='1'; wait for 100 ns;
 -- Simultaneous rising Q3 and /DEV: one qualified OR edge.
 a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11"; wait for 50 ns;
 dev_n<='0'; wait for 50 ns; di<=x"D2"; wait for 20 ns;
 q3<='1'; dev_n<='1';
 wait until access_s='1' for 100 ns;
 assert access_s='1' and write_s='1' and aa=x"F" and wd=x"D2" report "IWM simultaneous rising edges" severity failure;
 wait for 50 ns;
 assert access_s='0' and write_s='0' report "duplicate simultaneous edge completion" severity failure;
 -- Simultaneous Q3 rise and /DEV assertion: OR stays high.
 di<=x"44"; q3<='0'; wait for 50 ns; q3<='1'; dev_n<='0';
 wait for 100 ns; dev_n<='1';
 wait until access_s='1' or write_s='1' for 100 ns;
 assert access_s='0' and write_s='0' report "IWM false edge at assertion" severity failure;
 q3<='0'; wait for 50 ns;
 -- Mode transitions must not retain prior transaction capture policy or byte.
 txn(x"4",'1','1','1',x"A5",'1');
 txn(x"F",'1','0','1',x"69",'1');
 txn(x"4",'1','1','1',x"A5",'1');
 -- One system-clock high gap: both /DEV edges are sampled.
 burst<=true; a<=x"4"; di<=x"A5"; q3<='0'; wait for 50 ns;
 dev_n<='0'; wait for 40 ns; q3<='1'; wait for 30 ns;
 q3<='0'; di<=x"69"; wait for 50 ns; dev_n<='1';
 wait for 10 ns; a<=x"5"; di<=x"3C"; dev_n<='0'; q3<='1';
 wait for 60 ns; q3<='0'; di<=x"96"; wait for 60 ns; dev_n<='1';
 wait for 10 ns; a<=x"4"; di<=x"72"; dev_n<='0';
 wait for 120 ns; dev_n<='1';
 wait for 10 ns; a<=x"5"; di<=x"B6"; dev_n<='0';
 wait for 40 ns; q3<='1'; wait for 30 ns;
 q3<='0'; di<=x"18"; wait for 50 ns; dev_n<='1';
 wait for 100 ns;
 assert burst_count=4 report "missing burst transaction" severity failure;
 burst<=false;
 -- Sweep Q3 edge phase against the fabric clock with platform-like periods.
 for platform in 0 to 1 loop
  for phase in 0 to 9 loop
   a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
   wait until rising_edge(clk); wait for phase*1 ns;
   dev_n<='0'; wait for 50 ns;
   di<=x"A5"; wait for 20 ns; q3<='1';
   if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
   q3<='0';
   if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
   di<=x"3C"; wait for 20 ns; q3<='1';
   wait for 30 ns; di<=x"69"; wait for 20 ns; dev_n<='1';
   wait until access_s='1' for 100 ns;
   assert access_s='1' and write_s='1' and wd=x"3C"
    report "platform Q3 phase sweep failed" severity failure;
   q3<='0'; wait for 100 ns;
  end loop;
 end loop;
 -- Preserve legacy burst timing above; switch to the board clock for short-hold tests.
 half_clk<=5208 ps; wait for 100 ns;
 for platform in 0 to 1 loop
  for edge_kind in 0 to 1 loop
   for phase in 0 to 20 loop
    a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
    wait until rising_edge(clk); wait for phase*500 ps;
    dev_n<='0'; wait for 50 ns;
    di<=x"A5"; wait for 20 ns; q3<='1';
    if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
    q3<='0';
    if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
    di<=x"3C"; wait for 20 ns;
    if edge_kind=0 then q3<='1'; else dev_n<='1'; end if;
    wait for 10 ns; di<=x"69";
    if edge_kind=0 then wait for 40 ns; dev_n<='1'; end if;
    wait until access_s='1' for 100 ns;
    assert access_s='1' and write_s='1' and aa=x"F" and wd=x"3C"
     report "SHORT_HOLD platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase) severity failure;
    q3<='0'; wait for 100 ns;
    assert access_s='0' and write_s='0' severity failure;
    report "SHORT_HOLD_PASS platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
   end loop;
  end loop;
 end loop;
 -- Adverse relative control delays rounded outward from routed observations.
 for skew in 1 to 2 loop
  skew_case<=skew; if skew=1 then stress_delay<=450 ps; else stress_delay<=350 ps; end if; wait for 100 ns;
 for platform in 0 to 1 loop
  for edge_kind in skew-1 to skew-1 loop
   for phase in 0 to 20 loop
    a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
    wait until rising_edge(clk); wait for phase*500 ps;
    dev_n<='0'; wait for 50 ns;
    di<=x"A5"; wait for 20 ns; q3<='1';
    if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
    q3<='0';
    if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
    di<=x"3C"; wait for 20 ns;
    if edge_kind=0 then q3<='1'; else dev_n<='1'; end if;
    wait for 10 ns; di<=x"69";
    if edge_kind=0 then wait for 40 ns; dev_n<='1'; end if;
    wait until access_s='1' for 100 ns;
    assert access_s='1' and write_s='1' and aa=x"F" and wd=x"3C"
     report "SKEW_HOLD platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase) severity failure;
    q3<='0'; wait for 100 ns;
    assert access_s='0' and write_s='0' severity failure;
    report "SKEW_HOLD_PASS platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
   end loop;
  end loop;
 end loop;

 end loop;
 -- Exploratory margin sweep; capture failures are characterized, not hidden.
 for level in 0 to 14 loop
  if level=0 then stress_delay<=500 ps;
  elsif level<=5 then stress_delay<=level*1 ns;
  else stress_delay<=4 ns+(level-5)*100 ps; end if;
  wait for 100 ns;
 for platform in 0 to 1 loop
  for edge_kind in 0 to 1 loop
   skew_case<=edge_kind+1; wait for 100 ns;
   for phase in 0 to 20 loop
    reset_n<='0'; q3<='0'; dev_n<='1'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
    a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
    wait until rising_edge(clk); wait for phase*500 ps;
    dev_n<='0'; wait for 50 ns;
    di<=x"A5"; wait for 20 ns; q3<='1';
    if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
    q3<='0';
    if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
    di<=x"3C"; wait for 20 ns;
    if edge_kind=0 then q3<='1'; else dev_n<='1'; end if;
    wait for 10 ns; di<=x"69";
    if edge_kind=0 then wait for 40 ns; dev_n<='1'; end if;
    wait until access_s='1' for 100 ns;
    if access_s='1' and write_s='1' and aa=x"F" and wd=x"3C" then
     report "MARGIN_CAPTURE_PASS delay=" & time'image(stress_delay) & " platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
    else
     report "MARGIN_CAPTURE_FAIL delay=" & time'image(stress_delay) & " platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
    end if;
    q3<='0'; wait for 100 ns;
    assert access_s='0' and write_s='0' report "Unexpected persistent strobe in margin sweep" severity failure;
   end loop;
  end loop;
 end loop;
 end loop;
 -- Independent bit delays and complementary transitions, combined with control skew.
 for distribution in 1 to 3 loop
  data_skew<=distribution;
  for p in 0 to 3 loop
   case p is
    when 0 => pattern:=x"00";
    when 1 => pattern:=x"FF";
    when 2 => pattern:=x"55";
    when others => pattern:=x"AA";
   end case;
 for platform in 0 to 1 loop
  for edge_kind in 0 to 1 loop
   skew_case<=edge_kind+1; stress_delay<=450 ps; wait for 100 ns;
   for phase in 0 to 20 loop
    reset_n<='0'; q3<='0'; dev_n<='1'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
    a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
    wait until rising_edge(clk); wait for phase*500 ps;
    dev_n<='0'; wait for 50 ns;
    di<=x"A5"; wait for 20 ns; q3<='1';
    if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
    q3<='0';
    if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
    di<=pattern; wait for 20 ns;
    if edge_kind=0 then q3<='1'; else dev_n<='1'; end if;
    wait for 10 ns; di<=not pattern;
    if edge_kind=0 then wait for 40 ns; dev_n<='1'; end if;
    wait until access_s='1' for 100 ns;
    assert access_s='1' and write_s='1' and aa=x"F" and wd=pattern
     report "DATA_SKEW capture mismatch" severity failure;
    report "DATA_SKEW_PASS distribution=" & integer'image(distribution) & " pattern=" & integer'image(p) & " platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
    q3<='0'; wait for 100 ns;
    assert access_s='0' and write_s='0' report "Unexpected persistent strobe in margin sweep" severity failure;
   end loop;
  end loop;
 end loop;

  end loop;
 end loop;
 -- Combined conservative relative control stress and independent data delays.
 for distribution in 1 to 3 loop
  data_skew<=distribution;
  for p in 0 to 3 loop
   case p is
    when 0 => pattern:=x"00";
    when 1 => pattern:=x"FF";
    when 2 => pattern:=x"55";
    when others => pattern:=x"AA";
   end case;
 for platform in 0 to 1 loop
  for edge_kind in 0 to 1 loop
   skew_case<=edge_kind+1; stress_delay<=4 ns; wait for 100 ns;
   for phase in 0 to 20 loop
    reset_n<='0'; q3<='0'; dev_n<='1'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
    a<=x"F"; ism<='0'; enable<='1'; q3<='0'; di<=x"11";
    wait until rising_edge(clk); wait for phase*500 ps;
    dev_n<='0'; wait for 50 ns;
    di<=x"A5"; wait for 20 ns; q3<='1';
    if platform=0 then wait for 255428 ps; else wait for 180 ns; end if;
    q3<='0';
    if platform=0 then wait for 235428 ps; else wait for 300 ns; end if;
    di<=pattern; wait for 20 ns;
    if edge_kind=0 then q3<='1'; else dev_n<='1'; end if;
    wait for 10 ns; di<=not pattern;
    if edge_kind=0 then wait for 40 ns; dev_n<='1'; end if;
    wait until access_s='1' for 100 ns;
    assert access_s='1' and write_s='1' and aa=x"F" and wd=pattern
     report "COMBINED_MARGIN capture mismatch" severity failure;
    report "COMBINED_MARGIN_PASS distribution=" & integer'image(distribution) & " pattern=" & integer'image(p) & " platform=" & integer'image(platform) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase);
    q3<='0'; wait for 100 ns;
    assert access_s='0' and write_s='0' report "Unexpected persistent strobe in margin sweep" severity failure;
   end loop;
  end loop;
 end loop;

  end loop;
 end loop;
 -- Exhaustive combinational read direction and data checks.
 skew_case<=0; data_skew<=0; enable<='0'; q3<='0'; dev_n<='1'; wait for 100 ns;
 for mode in 0 to 1 loop
  if mode=0 then ism<='0'; else ism<='1'; end if;
  for ad in 0 to 15 loop
   a<=std_logic_vector(to_unsigned(ad,4)); rd<=x"A5"; reset_n<='1'; wait for 20 ns;
   assert oe='0' report "HOST_OUTPUT idle enable" severity failure;
   dev_n<='0'; wait for 1 ns;
   if (mode=0 and ad mod 2=0) or (mode=1 and ad>=8) then
    assert oe='1' and dout=x"A5" report "HOST_OUTPUT read selection" severity failure;
    rd<=x"5A"; wait for 1 ns;
    assert dout=x"5A" report "HOST_OUTPUT live data" severity failure;
   else
    assert oe='0' report "HOST_OUTPUT write contention" severity failure;
   end if;
   wait for 50 ns; reset_n<='0'; wait for 1 ns;
   assert oe='0' report "HOST_OUTPUT reset disable" severity failure;
   reset_n<='1'; wait for 20 ns; dev_n<='1'; wait for 1 ns;
   assert oe='0' report "HOST_OUTPUT release disable" severity failure;
   wait for 100 ns;
   report "HOST_OUTPUT_PASS mode=" & integer'image(mode) & " address=" & integer'image(ad);
  end loop;
 end loop;
 -- D7 retention versus transparent read data, across fabric phases.
 for mode in 0 to 1 loop
  if mode=0 then ism<='0'; a<=x"0"; else ism<='1'; a<=x"8"; end if;
  for latch_mode in 0 to 1 loop
   if latch_mode=0 then capture_d7<='0'; else capture_d7<='1'; end if;
   for polarity in 0 to 1 loop
    for phase in 0 to 20 loop
     dev_n<='1'; reset_n<='0'; wait for 50 ns; reset_n<='1';
     if polarity=0 then rd<=x"55"; else rd<=x"AA"; end if;
     wait for 50 ns; wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0'; wait for 25 ns;
     assert oe='1' and dout=rd report "D7 initial read" severity failure;
     if polarity=0 then rd<=x"AA"; else rd<=x"55"; end if;
     wait for 1 ns;
     assert dout(6 downto 0)=rd(6 downto 0) and oe='1' report "D7 low bits transparency" severity failure;
     if latch_mode=0 then
      assert dout(7)=rd(7) report "D7 transparent mode" severity failure;
     else
      assert dout(7)/=rd(7) report "D7 retention" severity failure;
     end if;
     dev_n<='1'; wait for 1 ns;
     assert oe='0' and dout=rd report "D7 release" severity failure;
     wait for 50 ns; dev_n<='0'; wait for 25 ns;
     assert oe='1' and dout=rd report "D7 fresh capture" severity failure;
     reset_n<='0'; wait for 1 ns;
     assert oe='0' and dout=rd report "D7 reset" severity failure;
     dev_n<='1'; wait for 50 ns;
     report "D7_PASS mode=" & integer'image(mode) & " latch=" & integer'image(latch_mode) & " polarity=" & integer'image(polarity) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
 end loop;
 -- Logical bus ownership during consecutive transactions.
 capture_d7<='0'; enable<='0'; q3<='0';
 for mode in 0 to 1 loop
  if mode=0 then ism<='0'; else ism<='1'; end if;
  for seq in 0 to 3 loop
   first_read:=seq<2; second_read:=seq mod 2=0;
   for gap_index in 0 to 5 loop
    case gap_index is
     when 0 => idle_gap:=5 ns;
     when 1 => idle_gap:=10 ns;
     when 2 => idle_gap:=15 ns;
     when 3 => idle_gap:=20 ns;
     when 4 => idle_gap:=40 ns;
     when others => idle_gap:=80 ns;
    end case;
    for phase in 0 to 20 loop
     dev_n<='1'; reset_n<='0'; wait for 50 ns; reset_n<='1';
     if first_read then
      if mode=0 then a<=x"E"; else a<=x"C"; end if;
     else
      if mode=0 then a<=x"F"; else a<=x"4"; end if;
     end if;
     if mode=0 then
      if first_read then turn_first<=x"E"; else turn_first<=x"F"; end if;
      if second_read then turn_second<=x"C"; else turn_second<=x"D"; end if;
     else
      if first_read then turn_first<=x"C"; else turn_first<=x"4"; end if;
      if second_read then turn_second<=x"A"; else turn_second<=x"2"; end if;
     end if;
     if first_read then turn_first_write<='0'; else turn_first_write<='1'; end if;
     if second_read then turn_second_write<='0'; else turn_second_write<='1'; end if;
     turn_monitor<=true;
     rd<=x"A5"; di<=x"36"; wait for 50 ns;
     wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=first_read report "TURN first ownership" severity failure;
     if first_read then assert dout=x"A5" report "TURN first read" severity failure; end if;
     wait for 99 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN idle ownership" severity failure;
     if second_read then
      if mode=0 then a<=x"C"; else a<=x"A"; end if;
     else
      if mode=0 then a<=x"D"; else a<=x"2"; end if;
     end if;
     rd<=x"5A"; di<=x"C9"; wait for idle_gap-1 ns;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=second_read report "TURN second ownership" severity failure;
     if second_read then assert dout=x"5A" report "TURN second read" severity failure; end if;
     wait for 99 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN final release" severity failure;
     wait for 100 ns;
     if turn_count=2 and not turn_bad then
      report "TURN_CAPTURE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
     else
      report "TURN_CAPTURE_FAIL mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase) & " count=" & integer'image(turn_count) & " bad=" & boolean'image(turn_bad);
      assert idle_gap<15 ns report "TURN mandatory transaction capture" severity failure;
     end if;
     turn_monitor<=false;
     report "TURN_OE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
 end loop;
 -- Q3-enabled consecutive transactions with Q3 low at /DEV release.
 capture_d7<='0'; enable<='1'; q3<='0';
 for mode in 0 to 1 loop
  if mode=0 then ism<='0'; else ism<='1'; end if;
  for seq in 0 to 3 loop
   first_read:=seq<2; second_read:=seq mod 2=0;
   for gap_index in 0 to 5 loop
    case gap_index is
     when 0 => idle_gap:=5 ns;
     when 1 => idle_gap:=10 ns;
     when 2 => idle_gap:=15 ns;
     when 3 => idle_gap:=20 ns;
     when 4 => idle_gap:=40 ns;
     when others => idle_gap:=80 ns;
    end case;
    for phase in 0 to 20 loop
     dev_n<='1'; reset_n<='0'; wait for 50 ns; reset_n<='1';
     if first_read then
      if mode=0 then a<=x"E"; else a<=x"C"; end if;
     else
      if mode=0 then a<=x"F"; else a<=x"4"; end if;
     end if;
     if mode=0 then
      if first_read then turn_first<=x"E"; else turn_first<=x"F"; end if;
      if second_read then turn_second<=x"C"; else turn_second<=x"D"; end if;
     else
      if first_read then turn_first<=x"C"; else turn_first<=x"4"; end if;
      if second_read then turn_second<=x"A"; else turn_second<=x"2"; end if;
     end if;
     if first_read then turn_first_write<='0'; else turn_first_write<='1'; end if;
     if second_read then turn_second_write<='0'; else turn_second_write<='1'; end if;
     turn_monitor<=true;
     rd<=x"A5"; di<=x"36"; wait for 50 ns;
     wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=first_read report "TURN first ownership" severity failure;
     if first_read then assert dout=x"A5" report "TURN first read" severity failure; end if;
     wait for 99 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN idle ownership" severity failure;
     if second_read then
      if mode=0 then a<=x"C"; else a<=x"A"; end if;
     else
      if mode=0 then a<=x"D"; else a<=x"2"; end if;
     end if;
     rd<=x"5A";
     -- Preserve the specified 10 ns write-data hold after qualifying /DEV release.
     if idle_gap>=15 ns then
      wait for 9 ns; di<=x"C9"; wait for idle_gap-10 ns;
     else
      di<=x"C9"; wait for idle_gap-1 ns;
     end if;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=second_read report "TURN second ownership" severity failure;
     if second_read then assert dout=x"5A" report "TURN second read" severity failure; end if;
     wait for 99 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN final release" severity failure;
     wait for 100 ns;
     if turn_count=2 and not turn_bad then
      report "Q3_TURN_CAPTURE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
     else
      report "Q3_TURN_CAPTURE_FAIL mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase) & " count=" & integer'image(turn_count) & " bad=" & boolean'image(turn_bad);
      assert idle_gap<15 ns report "TURN mandatory transaction capture" severity failure;
     end if;
     turn_monitor<=false;
     report "Q3_TURN_OE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
 end loop;
 -- Consecutive transactions with active Q3 edges and qualified DEV release.
 capture_d7<='0'; enable<='1'; q3<='0';
 for mode in 0 to 1 loop
  if mode=0 then ism<='0'; else ism<='1'; end if;
  for seq in 0 to 3 loop
   first_read:=seq<2; second_read:=seq mod 2=0;
   for gap_index in 2 to 5 loop
    case gap_index is


     when 2 => idle_gap:=15 ns;
     when 3 => idle_gap:=20 ns;
     when 4 => idle_gap:=40 ns;
     when others => idle_gap:=80 ns;
    end case;
    for phase in 0 to 20 loop
     dev_n<='1'; reset_n<='0'; wait for 50 ns; reset_n<='1';
     if first_read then
      if mode=0 then a<=x"E"; else a<=x"C"; end if;
     else
      if mode=0 then a<=x"F"; else a<=x"4"; end if;
     end if;
     if mode=0 then
      if first_read then turn_first<=x"E"; else turn_first<=x"F"; end if;
      if second_read then turn_second<=x"C"; else turn_second<=x"D"; end if;
     else
      if first_read then turn_first<=x"C"; else turn_first<=x"4"; end if;
      if second_read then turn_second<=x"A"; else turn_second<=x"2"; end if;
     end if;
     if first_read then turn_first_write<='0'; else turn_first_write<='1'; end if;
     if second_read then turn_second_write<='0'; else turn_second_write<='1'; end if;
     turn_monitor<=true;
     rd<=x"A5"; di<=x"36"; wait for 50 ns;
     wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=first_read report "TURN first ownership" severity failure;
     if first_read then assert dout=x"A5" report "TURN first read" severity failure; end if;
     wait for 29 ns; q3<='1'; wait for 40 ns; q3<='0'; wait for 30 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN idle ownership" severity failure;
     if second_read then
      if mode=0 then a<=x"C"; else a<=x"A"; end if;
     else
      if mode=0 then a<=x"D"; else a<=x"2"; end if;
     end if;
     rd<=x"5A";
     -- Preserve the specified 10 ns write-data hold after qualifying /DEV release.
     if idle_gap>=15 ns then
      wait for 9 ns; di<=x"C9"; wait for idle_gap-10 ns;
     else
      di<=x"C9"; wait for idle_gap-1 ns;
     end if;
     dev_n<='0'; wait for 1 ns;
     assert (oe='1')=second_read report "TURN second ownership" severity failure;
     if second_read then assert dout=x"5A" report "TURN second read" severity failure; end if;
     wait for 29 ns; q3<='1'; wait for 40 ns; q3<='0'; wait for 30 ns; dev_n<='1'; wait for 1 ns;
     assert oe='0' report "TURN final release" severity failure;
     wait for 100 ns;
     if turn_count=2 and not turn_bad then
      report "ACTIVE_Q3_TURN_CAPTURE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
     else
      report "ACTIVE_Q3_TURN_CAPTURE_FAIL mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase) & " count=" & integer'image(turn_count) & " bad=" & boolean'image(turn_bad);
      assert idle_gap<15 ns report "TURN mandatory transaction capture" severity failure;
     end if;
     turn_monitor<=false;
     report "ACTIVE_Q3_TURN_OE_PASS mode=" & integer'image(mode) & " seq=" & integer'image(seq) & " gap=" & time'image(idle_gap) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
 end loop;
 -- Phase sweep of first versus final qualifying edge with distinct bytes.
  enable<='1'; capture_d7<='0';
  for mode in 0 to 1 loop
   for release_high in 0 to 1 loop
    for phase in 0 to 20 loop
     dev_n<='1'; q3<='0'; reset_n<='0'; wait for 50 ns; reset_n<='1';
     if mode=0 then ism<='0'; a<=x"F"; else ism<='1'; a<=x"4"; end if;
     di<=x"36"; wait for 50 ns;
     wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0'; wait for 50 ns; q3<='1'; wait for 50 ns;
     q3<='0'; di<=x"C9"; wait for 50 ns; q3<='1'; wait for 50 ns;
     if release_high=0 then q3<='0'; end if;
     di<=x"A5"; wait for 50 ns; dev_n<='1';
     wait until access_s='1' for 100 ns;
     assert access_s='1' and write_s='1' and aa=a report "EDGE_SELECT metadata" severity failure;
     if mode=1 then pattern:=x"36";
     elsif release_high=1 then pattern:=x"C9";
     else pattern:=x"A5"; end if;
     assert wd=pattern report "EDGE_SELECT mismatch mode=" & integer'image(mode) & " high=" & integer'image(release_high) & " phase=" & integer'image(phase) & " actual=" & to_hstring(wd) severity failure;
     wait for 50 ns; q3<='0'; wait for 50 ns;
     assert access_s='0' and write_s='0' report "EDGE_SELECT duplicate completion" severity failure;
     report "EDGE_SELECT_PASS mode=" & integer'image(mode) & " high=" & integer'image(release_high) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
  -- IWM specification boundary: address setup, data setup/hold, DEV and reset.
  half_clk<=5208333 fs; enable<='1'; ism<='0'; capture_d7<='0';
  stress_delay<=0 ns; skew_case<=0; data_skew<=0; q3<='0';
  for phase in 0 to 20 loop
   dev_n<='1'; reset_n<='0'; a<=x"E"; di<=x"00";
   wait for 500 ns; reset_n<='1'; wait for 450 ns;
   wait until rising_edge(clk); wait for phase*500 ps;
   a<=x"F"; wait for 40 ns; dev_n<='0';
   wait for 150 ns; di<=x"A5"; wait for 50 ns; dev_n<='1';
   wait for 10 ns; di<=x"5A";
   wait until access_s='1' for 100 ns;
   assert access_s='1' and write_s='1' and aa=x"F" and wd=x"A5"
    report "IWM_SPEC_BOUNDARY phase=" & integer'image(phase) severity failure;
   wait for 450 ns;
   report "IWM_SPEC_BOUNDARY_PASS phase=" & integer'image(phase);
  end loop;
  -- Address retention around DEV release; negative offsets are exploratory
  -- with respect to the original electrical specification, not metadata.
  for direction in 0 to 1 loop
   for offset_index in 0 to 5 loop
    case offset_index is
     when 0 => idle_gap:=-2 ns;
     when 1 => idle_gap:=-1 ns;
     when 2 => idle_gap:=0 ns;
     when 3 => idle_gap:=1 ns;
     when 4 => idle_gap:=5 ns;
     when others => idle_gap:=10 ns;
    end case;
    for phase in 0 to 20 loop
     reset_n<='0'; dev_n<='1'; q3<='0'; wait for 500 ns; reset_n<='1';
     if direction=0 then a<=x"E"; else a<=x"F"; end if;
     di<=x"A5"; wait for 450 ns;
     wait until rising_edge(clk); wait for phase*500 ps;
     dev_n<='0';
     if idle_gap<0 ns then
      wait for 200 ns+idle_gap; a<=x"1"; wait for -idle_gap; dev_n<='1';
     else
      wait for 200 ns; dev_n<='1'; wait for idle_gap; a<=x"1";
     end if;
     wait until access_s='1' for 100 ns;
     assert access_s='1' report "ADDR_RETENTION missing completion" severity failure;
     if direction=0 then
      assert aa=x"E" and write_s='0' report "ADDR_RETENTION read metadata" severity failure;
     else
      assert aa=x"F" and write_s='1' and wd=x"A5" report "ADDR_RETENTION write metadata" severity failure;
     end if;
     wait for 450 ns;
     report "ADDR_RETENTION_PASS direction=" & integer'image(direction) & " offset=" & time'image(idle_gap) & " phase=" & integer'image(phase);
    end loop;
   end loop;
  end loop;
  report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
