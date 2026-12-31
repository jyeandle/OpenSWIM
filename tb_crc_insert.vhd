library ieee;
use ieee.std_logic_1164.all;
entity tb_crc_insert is end;
architecture test of tb_crc_insert is
 signal clk : std_logic := '0';
 signal rst, active, tick, valid, req, pop, channel, err : std_logic := '0';
 signal data : std_logic_vector(7 downto 0) := x"12";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_ism_mfm port map(clk,rst,'0',active,'1',tick,'0',data,valid,'0',req,pop,channel,err,open,open,open,open);
 process
 constant high_byte : std_logic_vector(7 downto 0) := x"0E";
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure word(expected : std_logic_vector(7 downto 0); fifo : std_logic) is
 variable actual : std_logic_vector(7 downto 0);
 begin
 for i in 15 downto 0 loop
 wait until rising_edge(clk);
 if i=15 then assert pop=fifo report "FIFO precedence" severity failure; end if;
 wait for 1 ns;
 assert err='0' report "unexpected underrun" severity failure;
 if i mod 2=0 then actual(i/2):=channel; end if;
 end loop;
 assert actual=expected report "CRC serialization byte mismatch" severity failure;
 end;
 begin
 rst<='1'; step; rst<='0'; active<='1'; tick<='1'; valid<='1'; req<='1';
 word(x"12",'1'); req<='0'; data<=x"34";
 word(x"34",'1'); valid<='0'; req<='1';
 -- Request on the high-byte acceptance edge must survive.
 wait until rising_edge(clk); assert pop='0' severity failure; wait for 1 ns;
 assert err='0' severity failure; req<='0';
 -- First CRC high byte is 0x0E; its first channel bit is a clock bit.
 for i in 14 downto 0 loop
 step;
 if i mod 2=0 then assert channel=high_byte(i/2) severity failure; end if;
 end loop;
 word(x"C9",'0'); word(x"0E",'0'); word(x"C9",'0');
 active<='0'; step;
 report "REGRESSION_PASS" severity note; std.env.stop; wait;
 end process;
end;
