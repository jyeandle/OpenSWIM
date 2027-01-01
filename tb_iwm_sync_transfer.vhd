library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_sync_transfer is end;
architecture test of tb_iwm_sync_transfer is
 signal clk,rst,en,cell,wr,pulse,ready,under : std_logic := '0';
 signal tx : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>en,write_mode=>en,cell_tick=>cell,flux_event=>'0',rx_read=>'0',tx_write=>wr,tx_data=>tx,rx_data=>open,rx_ready=>open,rx_overrun=>open,tx_ready=>ready,tx_underrun=>under,wr_pulse=>pulse,synchronous_tx=>'1');
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure put(v:std_logic_vector(7 downto 0)) is begin tx<=v; wr<='1'; step; assert pulse='0' report "host write emitted disk pulse" severity failure; wr<='0'; step; end;
 procedure bitcell(v:std_logic) is begin cell<='1'; step; assert pulse=v and under='0' report "serialized bit mismatch" severity failure; cell<='0'; step; end;
 constant first:std_logic_vector(7 downto 0):=x"D5";
 constant second:std_logic_vector(7 downto 0):=x"96";
 begin
 for offset in 0 to 7 loop
  rst<='1'; en<='0'; step; rst<='0'; en<='1'; step;
  put(first); assert ready='0' severity failure;
  for b in 7 downto 0 loop
   bitcell(first(b));
   if b=7-offset then
    put(x"AA"); put(second); assert ready='0' severity failure;
   end if;
  end loop;
  for b in 7 downto 0 loop bitcell(second(b)); end loop;
  assert ready='1' severity failure;
  bitcell('0'); bitcell('0');
  en<='0'; step;
 end loop;
 -- Coincident host write and next-byte load: old pending byte wins,
 -- new host byte remains pending for the following eight-cell transfer.
 rst<='1'; en<='0'; step; rst<='0'; en<='1'; step;
 put(first);
 for b in 7 downto 0 loop bitcell(first(b)); end loop;
 put(second);
 tx<=x"FF"; wr<='1'; cell<='1'; step;
 assert pulse=second(7) and ready='0' severity failure;
 wr<='0'; cell<='0'; step;
 for b in 6 downto 0 loop bitcell(second(b)); end loop;
 for b in 7 downto 0 loop bitcell('1'); end loop;
 assert ready='1' severity failure;
 -- Empty holding register: compare arrival before, at and after load.
 for arrival in 0 to 2 loop
  rst<='1'; en<='0'; step; rst<='0'; en<='1'; step;
  put(first);
  for b in 7 downto 0 loop bitcell(first(b)); end loop;
  if arrival=0 then
   put(second); bitcell(second(7));
  elsif arrival=1 then
   tx<=second; wr<='1'; cell<='1'; step;
   assert pulse=second(7) and ready='1' and under='0' severity failure;
   wr<='0'; cell<='0'; step;
  else
   bitcell('0'); put(second); bitcell(second(7));
  end if;
  for b in 6 downto 0 loop bitcell(second(b)); end loop;
  assert ready='1' and under='0' severity failure;
 end loop;
 -- Extended empty interval must not cause sticky underrun.
 rst<='1'; en<='0'; step; rst<='0'; en<='1'; step;
 put(first);
 for b in 7 downto 0 loop bitcell(first(b)); end loop;
 for gap in 1 to 128 loop
  bitcell('0'); assert ready='1' severity failure;
 end loop;
 put(second);
 for b in 7 downto 0 loop bitcell(second(b)); end loop;
 assert ready='1' and under='0' severity failure;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
