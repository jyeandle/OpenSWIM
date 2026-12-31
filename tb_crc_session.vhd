library ieee;
use ieee.std_logic_1164.all;
entity tb_crc_session is end;
architecture test of tb_crc_session is
 signal clk : std_logic := '0';
 signal rst, init, active, writing, tick, valid : std_logic := '0';
 signal ok0, ok1 : std_logic;
begin
 clk <= not clk after 5 ns;
 legacy: entity work.swim_ism_mfm generic map(false)
 port map(clk,rst,init,active,writing,tick,'0',x"FF",valid,'0','0',open,open,open,ok0,open,open,open);
 experimental: entity work.swim_ism_mfm generic map(true)
 port map(clk,rst,init,active,writing,tick,'0',x"FF",valid,'0','0',open,open,open,ok1,open,open,open);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; active<='1'; writing<='1'; tick<='1'; valid<='1';
 -- FFFF followed by FF FF yields zero residue; each byte occupies 16 ticks.
 step; for i in 1 to 16 loop step; end loop;
 assert ok0='1' and ok1='1' report "CRC zero residue" severity failure;
 tick<='0'; valid<='0'; writing<='0'; step;
 assert ok0='1' and ok1='1' report "active direction change retains CRC" severity failure;
 active<='0'; step;
 assert ok0='1' and ok1='0' report "session reset policy mismatch" severity failure;
 init<='1'; step;
 assert ok0='0' and ok1='0' report "FIFO init must reset both CRCs" severity failure;
 report "REGRESSION_PASS" severity note; std.env.stop; wait;
 end process;
end;
