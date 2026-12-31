library ieee;
use ieee.std_logic_1164.all;
entity tb_crc_abort is end;
architecture test of tb_crc_abort is
 signal clk : std_logic := '0';
 signal rst, init, active, writing, tick, valid, req, pop, channel, err : std_logic := '0';
 signal data : std_logic_vector(7 downto 0) := x"12";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_ism_mfm port map(clk,rst,init,active,writing,tick,'0',data,valid,'0',req,pop,channel,err,open,open,open,open);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure word(expected : std_logic_vector(7 downto 0); fifo : std_logic) is
 variable actual : std_logic_vector(7 downto 0);
 begin
 for i in 15 downto 0 loop
 wait until rising_edge(clk);
 if i=15 then assert pop=fifo report "FIFO selection mismatch" severity failure; end if;
 wait for 1 ns;
 assert err='0' severity failure;
 if i mod 2=0 then actual(i/2):=channel; end if;
 end loop;
 assert actual=expected report "serialized byte mismatch" severity failure;
 end;
 procedure start_crc is begin
 rst<='1'; step; rst<='0'; active<='1'; writing<='1'; tick<='1'; valid<='0'; req<='1';
 tick<='0'; step; req<='0'; tick<='1'; word(x"FF",'0');
 end;
 begin
 start_crc;
 valid<='1'; data<=x"12";
 word(x"FF",'0'); word(x"12",'1');
 for scenario in 0 to 3 loop
 start_crc;
 case scenario is
 when 0 => active<='0';
 when 1 => writing<='0';
 when 2 => rst<='1';
 when others => init<='1';
 end case;
 step;
 assert channel='0' and err='0' report "abort output not idle" severity failure;
 active<='1'; writing<='1'; rst<='0'; init<='0'; valid<='1'; data<=x"34";
 word(x"34",'1'); valid<='0'; step;
 assert err='1' report "stale CRC request survived abort" severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.stop; wait;
 end process;
end;
