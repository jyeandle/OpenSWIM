library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_iwm_top_timing is end;
architecture test of tb_iwm_top_timing is
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0) := "00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms: for k in 0 to 1 generate
  function host return positive is
  begin if k=0 then return 15667200; else return 14318000; end if; end;
  constant hp : time := 1 sec/host;
  signal fclk, reset_n : std_logic := '0';
  signal dev_n : std_logic := '1';
  signal a : std_logic_vector(3 downto 0) := x"0";
  signal di, dout : std_logic_vector(7 downto 0) := x"00";
  signal oe, wr, wp, ism : std_logic;
  signal pulse_count : natural := 0;
  signal first_pulse_time : time := 0 ns;
  signal inhibit_monitor : std_logic := '0';
 begin
  fclk<=not fclk after hp/2;
  dut: entity work.swim_top generic map(FCLK_HZ=>host,ALLOW_WRITE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true)
   port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>'1',sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>wr,wrdata=>wp,ism_mode=>ism,q3_in=>'0');
  process(wp,reset_n)
  begin
   if reset_n='0' then pulse_count<=0; first_pulse_time<=0 ns;
   elsif rising_edge(wp) then
    if pulse_count=0 then first_pulse_time<=now; end if;
    pulse_count<=pulse_count+1;
   end if;
  end process;
  process(clk)
  begin
   if rising_edge(clk) and inhibit_monitor='1' then
    assert wr='0' and wp='0' report "transient write output during underrun" severity failure;
   end if;
  end process;
  process
   variable last_release : time;
   procedure access_bus(ad : std_logic_vector(3 downto 0); data : std_logic_vector(7 downto 0)) is
   begin a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; last_release:=now; wait for 150 ns; end;
   variable periods : positive;
   variable previous : time;
  begin
   for mode in 0 to 3 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    assert wr='1' and ism='0' report "IWM write session not enabled" severity failure;
    -- Poll handshake using live Q6-off decode, before initial load.
    a<=x"C"; wait for 20 ns; dev_n<='0'; wait for 70 ns;
    assert oe='1' and dout(7)='0' and dout(6)='1' report "initial holding register handshake" severity failure;
    -- Keep the read selected across the load boundary.
    wait for 8*hp;
    assert oe='1' and dout(7)='1' and dout(6)='1' report "holding register not ready after initial load" severity failure;
    dev_n<='1'; wait for 100 ns;
    case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
    assert pulse_count<=1 severity failure;
    for bit_index in 1 to 8 loop
     if bit_index=1 and pulse_count=1 then previous:=first_pulse_time;
     else wait until rising_edge(wp) for 10 us;
      assert wp='1' report "missing IWM output pulse" severity failure;
      if bit_index=1 then previous:=now; end if;
     end if;
     if bit_index=1 then
      assert previous-last_release>=8*hp-30 ns report "first pulse precedes initial load" severity failure;
      assert previous-last_release<=9*hp+150 ns report "first pulse exceeds load plus cell interval" severity failure;
     else assert abs(now-previous-periods*hp)<30 ns report "incorrect integrated IWM cell duration" severity failure; end if;
     if bit_index/=1 then previous:=now; end if;
    end loop;
    wait for 2*periods*hp;
    assert wr='0' and wp='0' report "IWM underrun did not inhibit physical outputs" severity failure;
    inhibit_monitor<='1';
    access_bus(x"F",x"FF");
    assert wr='0' report "late refill reenabled write request" severity failure;
    wait for 2*periods*hp;
    assert wr='0' and wp='0' report "late refill escaped underrun inhibition" severity failure;
    access_bus(x"E",x"00");
    inhibit_monitor<='0';
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    assert wr='1' report "new write session did not recover" severity failure;
    wait until rising_edge(wp) for 10 us;
    assert wp='1' report "new write session missing pulse" severity failure;
    assert now-last_release>=7*hp-30 ns and now-last_release<=(8+periods)*hp+150 ns report "restart initial load timing" severity failure;
    access_bus(x"E",x"00");
    assert wr='0' report "IWM write session did not terminate" severity failure;
   end loop;
   -- Host-visible holding-latch availability during two continuous bytes.
   for mode in 0 to 3 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    wait until rising_edge(wp) for 10 us;
    assert wp='1' severity failure; previous:=now;
    a<=x"C"; wait for 20 ns; dev_n<='0'; wait for 70 ns;
    assert oe='1' and dout(7)='1' and dout(6)='1' severity failure;
    dev_n<='1'; wait for 100 ns;
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    a<=x"C"; wait for 20 ns; dev_n<='0'; wait for 70 ns;
    assert oe='1' and dout(7)='0' and dout(6)='1' severity failure;
    for b in 2 to 16 loop
     wait until rising_edge(wp) for 10 us;
     assert wp='1' and abs(now-previous-periods*hp)<30 ns report "handshake poll disturbed serialization" severity failure;
     previous:=now; wait for 30 ns;
     assert oe='1' and wr='1' and dout(6)='1' severity failure;
     if b<=8 then assert dout(7)='0' report "early holding latch release" severity failure;
     else assert dout(7)='1' report "holding latch not released at second byte" severity failure; end if;
    end loop;
    dev_n<='1'; wait for 100 ns;
    access_bus(x"E",x"00");
   end loop;
   -- Late refill before the next byte boundary, with native FCLK timing.
   for mode in 0 to 3 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    wait until rising_edge(wp) for 10 us;
    assert wp='1' severity failure;
    for b in 2 to 8 loop
     wait until rising_edge(wp) for 10 us; assert wp='1' severity failure;
    end loop;
    previous:=now;
    -- Complete host write shortly before the next cell, leaving time
    -- for the sampled bus transaction pipeline.
    wait for periods*hp-600 ns;
    access_bus(x"F",x"FF");
    a<=x"C"; wait for 20 ns; dev_n<='0'; wait for 70 ns;
    assert oe='1' and dout(7)='0' and dout(6)='1' report "late refill not buffered" severity failure;
    for b in 1 to 8 loop
     wait until rising_edge(wp) for 10 us;
     assert wp='1' and abs(now-previous-periods*hp)<30 ns report "late refill disrupted byte spacing" severity failure;
     previous:=now; wait for 30 ns;
     assert oe='1' and dout(7)='1' and dout(6)='1' and wr='1' severity failure;
    end loop;
    dev_n<='1'; wait for 100 ns; access_bus(x"E",x"00");
   end loop;
   -- Sweep external DEV release lead time without the access_bus
   -- procedure's fixed post-release delay. Q3 is held low.
   for mode in 0 to 3 loop
    for lead in 1 to 4 loop
     reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
     access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
     access_bus(x"E",x"00"); access_bus(x"9",x"00");
     case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
     access_bus(x"D",x"00"); access_bus(x"F",x"FF");
     for b in 1 to 8 loop
      wait until rising_edge(wp) for 10 us; assert wp='1' severity failure;
     end loop;
     previous:=now;
     wait for periods*hp-lead*100 ns-200 ns;
     a<=x"F"; di<=x"FF"; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1';
     for b in 1 to 8 loop
      wait until rising_edge(wp) for 10 us;
      assert wp='1' and abs(now-previous-periods*hp)<30 ns report "DEV release lead sweep failed: "&integer'image(lead*100)&" ns" severity failure;
      previous:=now;
     end loop;
     access_bus(x"E",x"00");
    end loop;
   end loop;
   -- Characterize near-boundary capture without assuming external
   -- capture and internal serializer acceptance are simultaneous.
   for mode in 0 to 3 loop
    for lead in 5 to 10 loop
     reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
     access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
     access_bus(x"E",x"00"); access_bus(x"9",x"00");
     case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
     access_bus(x"D",x"00"); access_bus(x"F",x"FF");
     for b in 1 to 8 loop
      wait until rising_edge(wp) for 10 us; assert wp='1' severity failure;
     end loop;
     previous:=now;
     wait for periods*hp-lead*5 ns-200 ns;
     a<=x"F"; di<=x"FF"; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1';
     wait for 200 ns;
     if pulse_count=9 then
      assert wr='1' severity failure;
      report "near boundary accepted platform="&integer'image(k)&" mode="&integer'image(mode)&" lead_ns="&integer'image(lead*5) severity note;
      for b in 10 to 16 loop
       wait until rising_edge(wp) for 10 us; assert wp='1' severity failure;
      end loop;
     else
      assert pulse_count=8 and wr='0' and wp='0' report "invalid near-boundary outcome" severity failure;
      report "near boundary underrun platform="&integer'image(k)&" mode="&integer'image(mode)&" lead_ns="&integer'image(lead*5) severity note;
      wait for 2*periods*hp;
      assert pulse_count=8 and wr='0' severity failure;
     end if;
     access_bus(x"E",x"00");
    end loop;
   end loop;
   -- Cancel an initial pending load through host Q7-off or reset.
   for reason in 0 to 1 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",x"1B");
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    if reason=0 then
     access_bus(x"E",x"00");
    else
     reset_n<='0'; wait for 200 ns;
    end if;
    assert wr='0' and wp='0' report "cancelled initial write remains enabled" severity failure;
    inhibit_monitor<='1'; wait for 10 us; inhibit_monitor<='0';
    if reason=1 then
     reset_n<='1'; wait for 200 ns;
     access_bus(x"D",x"00"); access_bus(x"F",x"1B");
     access_bus(x"E",x"00"); access_bus(x"9",x"00");
    end if;
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    wait until rising_edge(wp) for 10 us;
    assert wp='1' and now-last_release>=7*hp-30 ns and now-last_release<=40*hp+150 ns report "cancel restart timing" severity failure;
    access_bus(x"E",x"00");
   end loop;
   -- An active or underrun IWM session must not leak into ISM entry.
   for reason in 0 to 1 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",x"1B");
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    access_bus(x"D",x"00"); access_bus(x"F",x"FF");
    if reason=1 then wait for 50 us; assert wr='0' severity failure; end if;
    access_bus(x"E",x"00"); access_bus(x"8",x"00");
    assert wr='0' severity failure;
    -- Reset cancels the motor delay before programming the unlock sequence.
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00");
    access_bus(x"F",x"57"); access_bus(x"F",x"17");
    access_bus(x"F",x"57"); access_bus(x"F",x"57");
    assert ism='1' report "ISM entry after IWM write cancellation failed" severity failure;
    inhibit_monitor<='1'; wait for 20 us; inhibit_monitor<='0';
   end loop;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 4 ms; assert false report "timeout" severity failure; wait; end process;
end;
