library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_iwm_async_clear_exact is end;
architecture test of tb_iwm_async_clear_exact is
 signal clk : std_logic := '0';
 signal rst,cell,flux,rd,ft : std_logic := '0';
 signal data : std_logic_vector(7 downto 0);
 signal ready : std_logic;
 signal gen : unsigned(31 downto 0);
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>'1',write_mode=>'0',cell_tick=>cell,flux_event=>flux,rx_read=>rd,tx_write=>'0',tx_data=>x"00",rx_data=>data,rx_ready=>ready,rx_overrun=>open,tx_ready=>open,tx_underrun=>open,wr_pulse=>open,rx_generation=>gen,delayed_rx_clear=>'1',clear_fclk_tick=>ft);
 process
 procedure step(c,f,r,t: std_logic) is
 begin
  wait until falling_edge(clk); cell<=c; flux<=f; rd<=r; ft<=t;
  wait until rising_edge(clk); wait for 1 ns;
 end;
 procedure send_byte(v: std_logic_vector(7 downto 0)) is
 begin
  for b in 7 downto 0 loop step('1',v(b),'0','0'); end loop;
  for n in 1 to 6 loop
   assert ready='0' and data=('0' & v(6 downto 0)) report "premature publication" severity failure;
   step('0','0','0','0');
  end loop;
  assert ready='1' and data=v report "publication deadline" severity failure;
 end;
 begin
 for offset in 0 to 13 loop
  rst<='1'; step('0','0','0','0'); rst<='0';
  send_byte(x"D5"); assert ready='1' and data=x"D5" severity failure;
  step('0','0','1','0');
  for n in 1 to 13 loop
   -- Idle FPGA cycles do not advance the FCLK timer.
   for idle in 1 to offset loop
    step('0','0','0','0'); assert ready='1' severity failure;
   end loop;
   -- Repeated read requests must not restart the same generation timer.
   step('0','0','1','1');
   assert ready='1' and data=x"D5" report "clear before tick 14" severity failure;
  end loop;
  step('0','0','1','1');
  assert ready='0' report "clear not on tick 14" severity failure;
 end loop;
 -- Replacement generation must survive the previous generation's deadline.
 rst<='1'; step('0','0','0','0'); rst<='0';
 send_byte(x"D5"); step('0','0','1','0');
 for n in 1 to 13 loop step('0','0','0','1'); end loop;
 send_byte(x"FF"); step('0','0','0','1');
 assert ready='1' and data=x"FF" report "old deadline cleared replacement" severity failure;
 step('0','0','1','0');
 for n in 1 to 13 loop step('0','0','0','1'); assert ready='1' severity failure; end loop;
 step('0','0','0','1'); assert ready='0' severity failure;
 -- Acknowledge or reset at each pending-publication clock.
 for action in 0 to 1 loop
  for offset in 0 to 5 loop
   rst<='1'; step('0','0','0','0'); rst<='0';
   for b in 7 downto 0 loop
    if b mod 2=1 or b=0 then step('1','1','0','0');
    else step('1','0','0','0'); end if;
   end loop;
   for n in 1 to offset loop step('0','0','0','0'); end loop;
   assert ready='0' and data(7)='0' severity failure;
   if action=0 then
    step('0','0','1','0');
    for n in offset+2 to 6 loop step('0','0','0','0'); end loop;
    assert ready='1' and data=x"AB" report "pending acknowledgment lost byte" severity failure;
   else
    rst<='1'; step('0','0','0','0'); rst<='0';
    for n in 1 to 8 loop
     step('0','0','0','0');
     assert ready='0' and data=x"00" report "reset leaked pending byte" severity failure;
    end loop;
   end if;
   report "PUBLICATION_RACE_PASS action=" & integer'image(action) & " offset=" & integer'image(offset);
  end loop;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
