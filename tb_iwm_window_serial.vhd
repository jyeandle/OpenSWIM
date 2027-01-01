library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_window_serial is end;
architecture test of tb_iwm_window_serial is
 signal clk : std_logic := '0';
 signal rst,en,q3,win,cell,wr,pulse,under,space : std_logic := '0';
 signal tx : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after 5 ns;
 scheduler: entity work.swim_iwm_window port map(clk,rst,en,q3,win);
 serial: entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>en,write_mode=>en,cell_tick=>cell,flux_event=>'0',rx_read=>'0',tx_write=>wr,tx_data=>tx,rx_data=>open,rx_ready=>open,rx_overrun=>open,tx_ready=>space,tx_underrun=>under,wr_pulse=>pulse,synchronous_tx=>'1',timed_tx_window=>'1',tx_window_open=>win);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure advance is begin q3<='1'; step; q3<='0'; step; end;
 procedure write_byte(v:std_logic_vector(7 downto 0)) is begin tx<=v; wr<='1'; step; wr<='0'; step; end;
 constant pattern:std_logic_vector(7 downto 0):=x"D5";
 begin
 rst<='1'; step; rst<='0'; en<='1'; step;
 assert win='1' severity failure;
 write_byte(x"AA");
 for n in 1 to 3 loop advance; end loop;
 assert win='1' severity failure; write_byte(pattern);
 advance; assert win='0' severity failure; write_byte(x"FF");
 for n in 5 to 8 loop advance; end loop;
 assert win='1' severity failure;
 for b in 7 downto 0 loop
  cell<='1'; step; assert pulse=pattern(b) and under='0' severity failure; cell<='0'; step;
  for n in 1 to 8 loop advance; end loop;
 end loop;
 for b in 1 to 2 loop cell<='1'; step; assert pulse='0' and under='0' severity failure; cell<='0'; step; for n in 1 to 8 loop advance; end loop; end loop;
 write_byte(x"FF"); cell<='1'; step; assert pulse='1' and under='0' severity failure;
 en<='0'; cell<='0'; step; assert win='0' severity failure;
 -- Exercise writes coincident with each scheduler transition.
 -- The serializer samples the pre-edge window state.
 for boundary in 0 to 1 loop
  rst<='1'; step; rst<='0'; en<='1'; step;
  write_byte(x"AA");
  if boundary=0 then
   for n in 1 to 3 loop advance; end loop;
   assert win='1' severity failure;
  else
   for n in 1 to 7 loop advance; end loop;
   assert win='0' severity failure;
  end if;
  tx<=pattern; wr<='1'; q3<='1'; step;
  wr<='0'; q3<='0'; step;
  for b in 7 downto 0 loop
   cell<='1'; step;
   if boundary=0 then
    assert pulse=pattern(b) report "closing-edge write not accepted" severity failure;
   else
    if b mod 2=1 then assert pulse='1' report "opening-edge write replaced prior byte" severity failure;
    else assert pulse='0' report "opening-edge write replaced prior byte" severity failure; end if;
   end if;
   cell<='0'; step;
  end loop;
  en<='0'; step;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
