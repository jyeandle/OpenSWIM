library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_initial_load_native is end;
architecture test of tb_iwm_initial_load_native is
 signal clk:std_logic:='0';
 signal done:std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms:for k in 0 to 1 generate
 function hz return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/hz;
 signal fclk,ft,rst,en,wr,ready,under,pulse:std_logic:='0';
 begin
 fclk<=not fclk after hp/2;
 sync:entity work.swim_fclk_sync port map(clk,rst,fclk,ft);
 dut:entity work.swim_iwm_serial port map(clk=>clk,reset=>rst,enable=>en,write_mode=>en,cell_tick=>'0',flux_event=>'0',rx_read=>'0',tx_write=>wr,tx_data=>x"D5",rx_data=>open,rx_ready=>open,rx_overrun=>open,tx_ready=>ready,tx_underrun=>under,wr_pulse=>pulse,initial_load_enable=>'1',initial_fclk_tick=>ft);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable n:natural;
 variable start:time;
 variable tick_seen:std_logic;
 begin
 for phase in 0 to 7 loop
 rst<='1'; en<='0'; step; rst<='0'; en<='1'; wait for 4*hp;
 wait until rising_edge(fclk); wait for phase*hp/8;
 wr<='1'; step; wr<='0'; start:=now; n:=0;
 assert ready='0' severity failure;
 while n<8 loop
 wait until rising_edge(clk); tick_seen:=ft; wait for 1 ns;
 if tick_seen='1' then n:=n+1; end if;
 if n<8 then assert ready='0' severity failure; else assert ready='1' severity failure; end if;
 assert under='0' severity failure;
 assert pulse='0' severity failure;
 end loop;
 assert now-start>=7*hp-25 ns and now-start<=8*hp+25 ns report "native load latency" severity failure;
 loop
 wait until rising_edge(clk); tick_seen:=ft; wait for 1 ns;
 if tick_seen='1' then assert pulse='1' severity failure; exit; end if;
 assert pulse='0' severity failure;
 end loop;
 end loop;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 100 us; assert false report "timeout" severity failure; wait; end process;
end;
