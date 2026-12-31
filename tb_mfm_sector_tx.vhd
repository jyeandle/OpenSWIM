library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_mfm_sector_tx is end;
architecture test of tb_mfm_sector_tx is
 signal clk : std_logic := '0';
 signal rst, init, active, tick, valid, mark, req, pop, channel, err : std_logic := '0';
 signal data : std_logic_vector(7 downto 0) := x"00";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_ism_mfm port map(clk,rst,init,active,'1',tick,'0',data,valid,mark,req,pop,channel,err,open,open,open,open);
 process
 variable prev : std_logic := '0';
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure word(b: std_logic_vector(7 downto 0); fifo, marked: std_logic) is
 variable expected: std_logic_vector(15 downto 0);
 begin
 data<=b; valid<=fifo; mark<=marked;
 for i in 7 downto 0 loop
 expected(2*i+1):=not(prev or b(i)); expected(2*i):=b(i); prev:=b(i);
 end loop;
 if marked='1' then expected:=x"4489"; end if;
 for i in 15 downto 0 loop
 wait until rising_edge(clk);
 if i=15 then assert pop=fifo report "FIFO acceptance mismatch" severity failure;
 else assert pop='0' report "extra FIFO acceptance" severity failure; end if;
 wait for 1 ns;
 assert channel=expected(i) report "MFM channel mismatch for " & to_hstring(b) severity failure;
 assert err='0' report "unexpected underrun" severity failure;
 end loop;
 end;
 procedure restart is begin
 active<='0'; tick<='0'; valid<='0'; req<='0'; init<='1'; step;
 init<='0'; active<='1'; tick<='1'; prev:='0';
 end;
 procedure sync is begin
 for i in 1 to 3 loop word(x"A1",'1','1'); end loop;
 end;
 begin
 rst<='1'; step; rst<='0'; restart;
 sync; word(x"FE",'1','0'); word(x"00",'1','0'); word(x"00",'1','0'); word(x"01",'1','0');
 req<='1'; word(x"02",'1','0'); req<='0';
 word(x"CA",'0','0'); word(x"6F",'0','0');
 restart; sync; word(x"FB",'1','0');
 for i in 0 to 511 loop
 if i=511 then req<='1'; end if;
 word(std_logic_vector(to_unsigned(i mod 256,8)),'1','0');
 end loop;
 req<='0'; word(x"9A",'0','0'); word(x"B4",'0','0');
 valid<='0'; step; assert err='1' report "missing underrun after final CRC" severity failure;
 active<='0'; step; assert err='0' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
