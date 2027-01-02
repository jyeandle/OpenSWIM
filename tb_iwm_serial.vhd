library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_serial is end;
architecture test of tb_iwm_serial is
 signal clk : std_logic := '0';
 signal reset, enable, writing, cell, flux, rd, wr : std_logic := '0';
 signal tx, rx : std_logic_vector(7 downto 0) := x"D5";
 signal timed_window, window_open : std_logic := '0';
 signal sync_tx : std_logic := '0';
 signal delayed_clear, clear_tick : std_logic := '0';
 signal freeze_tick : std_logic := '0';
 signal sync_rx : std_logic := '0';
 signal ready, overrun, space, underrun, pulse : std_logic;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_serial port map(clk,reset,enable,writing,cell,flux,rd,wr,tx,rx,ready,overrun,space,underrun,pulse,synchronous_rx=>sync_rx,freeze_clk_tick=>freeze_tick,delayed_rx_clear=>delayed_clear,clear_fclk_tick=>clear_tick,synchronous_tx=>sync_tx,timed_tx_window=>timed_window,tx_window_open=>window_open);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure publication(v : std_logic_vector(7 downto 0)) is
 begin
  -- One idle clock has already elapsed after the final cell.
  for n in 1 to 5 loop
   assert ready='0' and rx=('0' & v(6 downto 0)) report "premature publication" severity failure;
   step;
  end loop;
  assert ready='1' and rx=v report "publication deadline" severity failure;
 end;
 constant pattern : std_logic_vector(7 downto 0) := x"D5";
 begin
 reset<='1'; step; reset<='0'; enable<='1';
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
 assert ready='1' and rx=pattern report "RX framing failed" severity failure;
 rd<='1'; step; rd<='0'; assert ready='0' severity failure;
 -- Receive a byte, then acknowledge it on the exact edge completing another.
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
 assert ready='1' and rx=pattern severity failure;
 for i in 7 downto 0 loop
  cell<='1'; flux<='1';
  if i=0 then rd<='1'; end if;
  step; cell<='0'; flux<='0'; rd<='0'; step;
 end loop;
 publication(x"FF");
 assert ready='1' and rx=x"FF" and overrun='0' report "Simultaneous RX and acknowledgment lost byte" severity failure;
 -- Without acknowledgment, the next completed byte replaces the latch and flags overrun.
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
 assert ready='1' and rx=pattern and overrun='1' report "RX overrun policy mismatch" severity failure;
 rd<='1'; step; rd<='0';
 assert ready='0' and overrun='1' report "Read acknowledgment unexpectedly cleared sticky overrun" severity failure;
 writing<='1'; tx<=x"AA"; wr<='1'; step;
 assert space='0' report "pending buffer not full" severity failure;
 tx<=pattern; step; wr<='0';
 assert space='0' report "overwrite changed occupancy" severity failure;
 for i in 7 downto 0 loop cell<='1'; step; assert pulse=pattern(i) report "TX bit mismatch" severity failure; cell<='0'; step; end loop;
 cell<='1'; step; assert underrun='1' severity failure;
 cell<='0'; tx<=x"FF"; wr<='1'; step; wr<='0';
 for i in 1 to 16 loop
  cell<='1'; step; assert pulse='0' and underrun='1' report "underrun restarted transmission" severity failure;
  cell<='0'; step;
 end loop;
 writing<='0'; step; assert underrun='0' severity failure;
 writing<='1'; tx<=pattern; wr<='1'; cell<='1'; step;
 assert pulse=pattern(7) and underrun='0' and space='1' report "first byte at cell boundary" severity failure;
 wr<='0'; cell<='0'; step;
 for i in 6 downto 0 loop cell<='1'; step; assert pulse=pattern(i) report "restarted TX mismatch" severity failure; cell<='0'; step; end loop;
 -- Compare the isolated candidate against the retained asynchronous model.
 for mode in 0 to 1 loop
  reset<='1'; writing<='0'; cell<='0'; flux<='0'; rd<='0'; step;
  reset<='0'; if mode=1 then sync_rx<='1'; else sync_rx<='0'; end if;
  for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
  assert ready='1' and rx=pattern severity failure;
  for i in 1 to 10 loop step; assert ready='1' severity failure; end loop;
  cell<='1'; step; cell<='0';
  if mode=1 then
   assert ready='1' severity failure; step;
   cell<='1'; step; cell<='0'; assert ready='1' severity failure;
   for n in 1 to 4 loop freeze_tick<='1'; step; freeze_tick<='0';
    if n<4 then assert ready='1' severity failure; else assert ready='0' severity failure; end if;
    step;
   end loop;
  else assert ready='1' and rx=pattern report "asynchronous availability lost" severity failure; end if;
  step;
  rd<='1'; step; rd<='0'; assert ready='0' severity failure;
 end loop;
 reset<='1'; step; reset<='0'; sync_rx<='0'; delayed_clear<='1';
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
 rd<='1'; step; rd<='0';
 for n in 1 to 14 loop
  clear_tick<='1'; step; clear_tick<='0';
  if n<14 then assert ready='1' and rx=pattern severity failure; else assert ready='0' severity failure; end if;
  step;
 end loop;
 -- A replacement generation must survive the older delayed clear.
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 publication(pattern);
 rd<='1'; step; rd<='0';
 for i in 7 downto 0 loop cell<='1'; flux<='1'; step; cell<='0'; flux<='0'; step; end loop;
 publication(x"FF");
 for n in 1 to 14 loop clear_tick<='1'; step; clear_tick<='0'; step; end loop;
 assert ready='1' and rx=x"FF" report "old delayed clear destroyed replacement" severity failure;
 -- Synchronous candidate: FF, two empty cells, then another FF.
 reset<='1'; step; reset<='0'; writing<='1'; sync_tx<='1';
 tx<=x"FF"; wr<='1'; step; wr<='0';
 for i in 1 to 10 loop
  cell<='1'; step;
  if i<=8 then assert pulse='1' severity failure; else assert pulse='0' severity failure; end if;
  assert underrun='0' report "synchronous zero extension underrun" severity failure;
  cell<='0'; step;
 end loop;
 wr<='1'; step; wr<='0';
 for i in 1 to 8 loop cell<='1'; step; assert pulse='1' and underrun='0' severity failure; cell<='0'; step; end loop;
 -- Window qualification is independent of the external Q3 scheduler.
 reset<='1'; step; reset<='0'; timed_window<='1'; window_open<='0';
 tx<=x"FF"; wr<='1'; step; wr<='0'; assert space='1' severity failure;
 window_open<='1'; tx<=x"AA"; wr<='1'; step; tx<=pattern; step; wr<='0';
 window_open<='0'; tx<=x"FF"; wr<='1'; step; wr<='0';
 for i in 7 downto 0 loop
  cell<='1'; step; assert pulse=pattern(i) report "window last accepted byte mismatch" severity failure;
  cell<='0'; step;
 end loop;
 report "IWM serial smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
