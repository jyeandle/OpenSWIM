library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_serial is end;
architecture test of tb_iwm_serial is
 signal clk : std_logic := '0';
 signal reset, enable, writing, cell, flux, rd, wr : std_logic := '0';
 signal tx, rx : std_logic_vector(7 downto 0) := x"D5";
 signal ready, overrun, space, underrun, pulse : std_logic;
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_serial port map(clk,reset,enable,writing,cell,flux,rd,wr,tx,rx,ready,overrun,space,underrun,pulse);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 constant pattern : std_logic_vector(7 downto 0) := x"D5";
 begin
 reset<='1'; step; reset<='0'; enable<='1';
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 assert ready='1' and rx=pattern report "RX framing failed" severity failure;
 rd<='1'; step; rd<='0'; assert ready='0' severity failure;
 -- Receive a byte, then acknowledge it on the exact edge completing another.
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 assert ready='1' and rx=pattern severity failure;
 for i in 7 downto 0 loop
  cell<='1'; flux<='1';
  if i=0 then rd<='1'; end if;
  step; cell<='0'; flux<='0'; rd<='0'; step;
 end loop;
 assert ready='1' and rx=x"FF" and overrun='0' report "Simultaneous RX and acknowledgment lost byte" severity failure;
 -- Without acknowledgment, the next completed byte replaces the latch and flags overrun.
 for i in 7 downto 0 loop cell<='1'; flux<=pattern(i); step; cell<='0'; flux<='0'; step; end loop;
 assert ready='1' and rx=pattern and overrun='1' report "RX overrun policy mismatch" severity failure;
 rd<='1'; step; rd<='0';
 assert ready='0' and overrun='1' report "Read acknowledgment unexpectedly cleared sticky overrun" severity failure;
 writing<='1'; wr<='1'; step; wr<='0';
 for i in 7 downto 0 loop cell<='1'; step; assert pulse=pattern(i) report "TX bit mismatch" severity failure; cell<='0'; step; end loop;
 cell<='1'; step; assert underrun='1' severity failure;
 -- Sticky underrun, full holding register, and same-edge refill.
 cell<='0'; tx<=x"FF"; wr<='1'; step; wr<='0';
 assert space='0' and underrun='1' report "TX occupied/sticky underrun" severity failure;
 tx<=x"81"; wr<='1'; step; wr<='0';
 assert space='0' report "TX full buffer changed readiness" severity failure;
 -- Transfer 81 and accept C3 on the same edge.
 tx<=x"C3"; wr<='1'; cell<='1'; step; wr<='0';
 assert pulse='1' and space='0' report "TX simultaneous transfer/refill" severity failure;
 for i in 6 downto 0 loop
  step;
  if i=0 then assert pulse='1' severity failure;
  else assert pulse='0' report "TX latest buffered byte mismatch" severity failure; end if;
 end loop;
 for i in 7 downto 0 loop
  step;
  assert space='1' report "TX ready after queued transfer" severity failure;
  if i>=6 or i<=1 then assert pulse='1' severity failure;
  else assert pulse='0' report "TX refill data mismatch" severity failure; end if;
 end loop;
 assert underrun='1' report "TX underrun unexpectedly cleared" severity failure;
 cell<='0'; writing<='0'; step;
 assert underrun='0' and space='1' report "TX exit write mode recovery" severity failure;
 report "IWM serial smoke test passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
