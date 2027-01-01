library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_initial_load is end;
architecture test of tb_iwm_initial_load is
 signal clk,rst,en,ft,cell,wr,pulse,ready,under:std_logic:='0';
 signal d:std_logic_vector(7 downto 0):=x"D5";
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>en,write_mode=>en,cell_tick=>cell,flux_event=>'0',rx_read=>'0',tx_write=>wr,tx_data=>d,rx_data=>open,rx_ready=>open,rx_overrun=>open,tx_ready=>ready,tx_underrun=>under,wr_pulse=>pulse,initial_load_enable=>'1',initial_fclk_tick=>ft);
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
 tick; assert ready='1' and pulse='0' severity failure;
 for b in 7 downto 0 loop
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
   ft<='1'; step; ft<='0'; wr<='0'; step;
   assert pulse='0' and under='0' severity failure;
  end loop;
  if arrival=7 then
   assert ready='1' severity failure;
   for b in 7 downto 0 loop bitcell(second(b)); end loop;
  else
   assert ready='0' severity failure;
   for b in 7 downto 0 loop bitcell(first(b)); end loop;
   for b in 7 downto 0 loop bitcell(second(b)); end loop;
  end if;
  assert ready='1' severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
