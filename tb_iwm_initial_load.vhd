library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_initial_load is end;
architecture test of tb_iwm_initial_load is
 signal mode:std_logic:='1';
 signal clk,rst,en,ft,cell,wr,pulse,ready,under:std_logic:='0';
 signal d:std_logic_vector(7 downto 0):=x"D5";
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>en,write_mode=>mode,cell_tick=>cell,flux_event=>'0',rx_read=>'0',tx_write=>wr,tx_data=>d,rx_data=>open,rx_ready=>open,rx_overrun=>open,tx_ready=>ready,tx_underrun=>under,wr_pulse=>pulse,initial_load_enable=>'1',initial_fclk_tick=>ft);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure tick is begin ft<='1'; step; ft<='0'; step; end;
 procedure bitcell(v:std_logic) is begin cell<='1'; step; assert pulse=v and under='0' severity failure; cell<='0'; step; end;
 constant first:std_logic_vector(7 downto 0):=x"D5";
 constant second:std_logic_vector(7 downto 0):=x"96";
 begin
 rst<='1'; step; rst<='0'; en<='1'; step;
 wr<='1'; step; wr<='0'; assert ready='0' severity failure;
 for i in 1 to 7 loop tick; assert ready='0' and pulse='0' and under='0' severity failure; end loop;
 ft<='1'; step; assert ready='1' and pulse='0' severity failure; ft<='0'; step;
 ft<='1'; step; assert pulse='1' severity failure; ft<='0'; step;
 for b in 6 downto 0 loop
 bitcell(first(b));
 if b=5 then d<=second; wr<='1'; step; wr<='0'; step; end if;
 end loop;
 for b in 7 downto 0 loop bitcell(second(b)); end loop;
 cell<='1'; step; assert under='1' severity failure;
 -- Replacement immediately before, on, or after initial load.
 for arrival in 7 to 9 loop
  rst<='1'; en<='0'; cell<='0'; step; rst<='0'; en<='1'; step;
  d<=first; wr<='1'; step; wr<='0'; step;
  for i in 1 to 9 loop
   if i=arrival then d<=second; wr<='1'; end if;
   ft<='1'; step;
   if i=9 then assert pulse='1' severity failure; else assert pulse='0' severity failure; end if;
   assert under='0' severity failure; ft<='0'; wr<='0'; step;
  end loop;
  if arrival=7 then
   assert ready='1' severity failure;
   for b in 6 downto 0 loop bitcell(second(b)); end loop;
  else
   assert ready='0' severity failure;
   for b in 6 downto 0 loop bitcell(first(b)); end loop;
   for b in 7 downto 0 loop bitcell(second(b)); end loop;
  end if;
  assert ready='1' severity failure;
 end loop;
 -- Cancel pending load at every pre-load count, by reset, session exit,
 -- or disable (the serializer interface used on IWM-to-ISM transition).
 for reason in 0 to 2 loop
  for offset in 0 to 7 loop
   rst<='1'; en<='0'; mode<='1'; cell<='0'; step;
   rst<='0'; en<='1'; step;
   d<=first; wr<='1'; step; wr<='0'; step;
   for i in 1 to offset loop tick; end loop;
   case reason is
    when 0=>rst<='1';
    when 1=>mode<='0';
    when others=>en<='0';
   end case;
   step; assert ready='1' and under='0' and pulse='0' severity failure;
   rst<='0'; en<='1'; mode<='1'; step;
   for i in 1 to 10 loop tick; assert ready='1' and pulse='0' and under='0' severity failure; end loop;
   d<=second; wr<='1'; step; wr<='0'; step;
   for i in 1 to 7 loop tick; assert ready='0' severity failure; end loop;
   ft<='1'; step; assert ready='1' and pulse='0' severity failure; ft<='0'; step;
   ft<='1'; step; assert pulse='1' severity failure; ft<='0'; step;
   for b in 6 downto 0 loop bitcell(second(b)); end loop;
  end loop;
 end loop;
 -- Characterize the current first-bit phase policy when cell tick
 -- coincides with initial parallel load. D7 is emitted one FCLK after load.
 rst<='1'; en<='0'; mode<='1'; cell<='0'; step;
 rst<='0'; en<='1'; step;
 d<=first; wr<='1'; step; wr<='0'; step;
 for i in 1 to 7 loop
  ft<='1'; cell<='1'; step;
  assert pulse='0' and under='0' and ready='0' severity failure;
  ft<='0'; cell<='0'; step;
 end loop;
 ft<='1'; cell<='1'; step;
 assert pulse='0' and ready='1' and under='0' report "coincident load/cell policy" severity failure;
 ft<='0'; cell<='0'; step;
 ft<='1'; cell<='1'; step; assert pulse='1' severity failure; ft<='0'; cell<='0'; step;
 for b in 6 downto 0 loop bitcell(first(b)); end loop;
 cell<='1'; step; assert under='1' severity failure;
 -- Cancel after parallel load but before D7, including coincident
 -- cancellation and ninth FCLK tick. Cancellation must take priority.
 for reason in 0 to 2 loop
  for coincident in 0 to 1 loop
   rst<='1'; en<='0'; mode<='1'; cell<='0'; ft<='0'; step;
   rst<='0'; en<='1'; step;
   d<=first; wr<='1'; step; wr<='0'; step;
   for i in 1 to 8 loop tick; end loop;
   assert ready='1' and pulse='0' and under='0' severity failure;
   case reason is
    when 0=>rst<='1';
    when 1=>mode<='0';
    when others=>en<='0';
   end case;
   if coincident=1 then ft<='1'; cell<='1'; end if;
   step;
   assert pulse='0' and ready='1' and under='0' report "cancel before D7" severity failure;
   ft<='0'; cell<='0'; step;
   rst<='0'; en<='1'; mode<='1'; step;
   for i in 1 to 10 loop
    ft<='1'; step; assert pulse='0' and ready='1' and under='0' severity failure;
    ft<='0'; step;
   end loop;
   d<=second; wr<='1'; step; wr<='0'; step;
   for i in 1 to 7 loop tick; assert ready='0' severity failure; end loop;
   ft<='1'; step; assert ready='1' and pulse='0' severity failure; ft<='0'; step;
   ft<='1'; step; assert pulse='1' severity failure; ft<='0'; step;
   for b in 6 downto 0 loop bitcell(second(b)); end loop;
  end loop;
 end loop;
 -- IWM handshake bit 7 is holding latch availability, not shifter idle.
 rst<='1'; en<='0'; mode<='1'; ft<='0'; cell<='0'; step;
 rst<='0'; en<='1'; step; assert ready='1' severity failure;
 d<=first; wr<='1'; step; assert ready='0' severity failure; wr<='0'; step;
 for i in 1 to 7 loop tick; assert ready='0' severity failure; end loop;
 ft<='1'; step; assert ready='1' and pulse='0' severity failure; ft<='0'; step;
 ft<='1'; step; assert ready='1' and pulse='1' severity failure; ft<='0'; step;
 d<=second; wr<='1'; step; assert ready='0' severity failure; wr<='0'; step;
 for b in 6 downto 0 loop
  bitcell(first(b)); assert ready='0' report "holding latch released before transfer" severity failure;
 end loop;
 bitcell(second(7)); assert ready='1' report "holding latch not released at transfer" severity failure;
 for b in 6 downto 0 loop bitcell(second(b)); assert ready='1' severity failure; end loop;
 -- Simultaneous refill and subsequent byte-load boundary.
 for occupied in 0 to 1 loop
  rst<='1'; en<='0'; mode<='1'; cell<='0'; ft<='0'; step;
  rst<='0'; en<='1'; step;
  d<=first; wr<='1'; step; wr<='0'; step;
  for i in 1 to 8 loop tick; end loop;
  ft<='1'; step; assert pulse='1' severity failure; ft<='0'; step;
  if occupied=1 then d<=second; wr<='1'; step; wr<='0'; step; end if;
  for b in 6 downto 0 loop bitcell(first(b)); end loop;
  d<=x"A3"; wr<='1'; cell<='1'; step;
  assert pulse='1' and under='0' severity failure;
  if occupied=1 then assert ready='0' severity failure;
  else assert ready='1' severity failure; end if;
  wr<='0'; cell<='0'; step;
  if occupied=1 then
   for b in 6 downto 0 loop bitcell(second(b)); assert ready='0' severity failure; end loop;
   bitcell('1'); assert ready='1' severity failure;
  end if;
  for b in 6 downto 0 loop
   case b is when 5|1|0=>bitcell('1'); when others=>bitcell('0'); end case;
  end loop;
  cell<='1'; step; assert under='1' severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
