library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_iwm_top_sync_q3 is end;
architecture test of tb_iwm_top_sync_q3 is
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0) := "00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms: for k in 0 to 1 generate
  function host return positive is
  begin if k=0 then return 15667200; else return 14318000; end if; end;
  constant hp : time := 1 sec/host;
  function qhalf return time is begin if k=0 then return 4*hp; else return 250 ns; end if; end;
  signal fclk, reset_n : std_logic := '0';
  signal q3 : std_logic := '0';
  signal dev_n : std_logic := '1';
  signal a : std_logic_vector(3 downto 0) := x"0";
  signal di, dout : std_logic_vector(7 downto 0) := x"00";
  signal oe, wr, wp, ism : std_logic;
  signal pulse_count : natural := 0;
  signal inhibit_monitor : std_logic := '0';
 begin
  fclk<=not fclk after hp/2;
  q3<=not q3 after qhalf;
  dut: entity work.swim_top generic map(FCLK_HZ=>host,ALLOW_WRITE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true,EXPERIMENTAL_SYNC_TX=>true)
   port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>'1',sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>wr,wrdata=>wp,ism_mode=>ism,q3_in=>q3);
  process(wp)
  begin
   if rising_edge(wp) then pulse_count<=pulse_count+1; report "SYNC_PULSE platform=" & integer'image(k) & " at=" & time'image(now) severity note; end if;
  end process;
  process(clk)
  begin
   if rising_edge(clk) and inhibit_monitor='1' then
    assert wr='0' and wp='0' report "transient write output during underrun" severity failure;
   end if;
  end process;
  process
   procedure access_bus(ad : std_logic_vector(3 downto 0); data : std_logic_vector(7 downto 0)) is
   begin wait until falling_edge(q3); a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns; end;
   variable periods : positive;
   variable previous, session_start : time;
   variable refill_start : time;
   variable before_refill : natural;
  begin
   for mode in 0 to 3 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8,8)));
    access_bus(x"E",x"00"); access_bus(x"9",x"00");
    access_bus(x"D",x"00"); access_bus(x"F",x"FF"); session_start:=now;
    assert wr='1' and ism='0' report "IWM write session not enabled" severity failure;
    case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
    for bit_index in 1 to 8 loop
     wait until rising_edge(wp) for 10 us;
     assert wp='1' report "missing IWM output pulse" severity failure;
     if bit_index>1 then assert abs(now-previous-periods*hp)<30 ns report "incorrect integrated IWM cell duration" severity failure; end if;
     previous:=now;
    end loop;
    wait for 2*periods*hp;
    assert wr='1' and wp='0' report "synchronous empty buffer inhibited session" severity failure;
    -- Observe a sustained empty-buffer interval on the actual output pins.
    before_refill:=pulse_count;
    for gap in 1 to 128 loop
     wait for periods*hp;
     assert wr='1' and pulse_count=before_refill
      report "synchronous zero extension interrupted write session" severity failure;
    end loop;
    for phase in 0 to 7 loop
    refill_start:=now; before_refill:=pulse_count;
    report "SYNC_REFILL platform=" & integer'image(k) & " mode=" & integer'image(mode) & " session_age=" & time'image(now-session_start) severity note;
    -- Vary refill timing relative to Q3 without a recurrence constraint.
    wait for phase*qhalf/4;
    a<=x"F"; di<=x"FF"; wait for 30 ns; dev_n<='0';
    -- A full Q3 period plus margin guarantees a qualifying OR rising edge.
    wait for 2*qhalf+30 ns; dev_n<='1'; wait for 150 ns;
    report "SYNC_REFILL_RETURN elapsed=" & time'image(now-refill_start) & " wrreq=" & std_logic'image(wr) & " q3=" & std_logic'image(q3) severity note;
    -- Count from before the host transaction, including pulses during it.
    if pulse_count<before_refill+8 then
     wait until pulse_count>=before_refill+8 for 10*periods*hp;
    end if;
    assert pulse_count=before_refill+8 and wr='1'
     report "synchronous refill count mismatch platform=" & integer'image(k) & " mode=" & integer'image(mode) & " count=" & integer'image(pulse_count-before_refill) severity failure;
    wait for periods*hp;
    assert pulse_count=before_refill+8 and wr='1' report "unexpected extra refill pulse" severity failure;
    end loop;
    access_bus(x"E",x"00");
    assert wr='0' report "IWM write session did not terminate" severity failure;
   end loop;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 6 ms; assert false report "timeout" severity failure; wait; end process;
end;
