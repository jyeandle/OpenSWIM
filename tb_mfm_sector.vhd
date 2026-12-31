library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_mfm_sector is end;
architecture test of tb_mfm_sector is
 signal clk : std_logic := '0';
 signal reset, init, active, tick, bit_in : std_logic := '0';
 signal pop, pulse, err, crc_ok, push, mark : std_logic;
 signal rx : std_logic_vector(7 downto 0);
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_ism_mfm port map(clk,reset,init,active,'0',tick,bit_in,x"00",'0','0','0',pop,pulse,err,crc_ok,push,mark,rx);
 process
 variable prev : std_logic := '0';
 procedure word(w: std_logic_vector(15 downto 0); expected: std_logic_vector(7 downto 0); marked: std_logic) is
 begin
 for i in 15 downto 0 loop
 wait until falling_edge(clk); tick<='1'; bit_in<=w(i);
 wait until rising_edge(clk); wait for 1 ns;
 if i=0 then assert push='1' and rx=expected and mark=marked report "byte mismatch: " & to_hstring(expected) severity failure;
 else assert push='0' report "unexpected byte boundary" severity failure; end if;
 end loop;
 prev:=w(0);
 end;
 procedure byte(b: std_logic_vector(7 downto 0)) is
 variable w: std_logic_vector(15 downto 0);
 variable last: std_logic;
 begin
 last:=prev;
 for i in 7 downto 0 loop
 w(2*i+1):=not(last or b(i)); w(2*i):=b(i); last:=b(i);
 end loop;
 word(w,b,'0');
 end;
 procedure restart is begin
 wait until falling_edge(clk); tick<='0'; init<='1';
 wait until rising_edge(clk); wait until falling_edge(clk); init<='0'; prev:='0';
 end;
 procedure sync is begin
 for i in 1 to 3 loop word(x"4489",x"A1",'1'); end loop;
 end;
 procedure check_crc(expected: std_logic) is begin
 wait until falling_edge(clk); tick<='0';
 wait until rising_edge(clk); wait for 1 ns;
 assert crc_ok=expected report "CRC residue mismatch" severity failure;
 end;
 begin
 reset<='1'; wait until rising_edge(clk); wait until falling_edge(clk); reset<='0'; active<='1';
 sync; byte(x"FE"); byte(x"00"); byte(x"00"); byte(x"01"); byte(x"02");
 byte(x"CA"); byte(x"6F"); check_crc('1');
 for corrupt in 0 to 1 loop
 restart; sync; byte(x"FB");
 for i in 0 to 511 loop
 if corrupt=1 and i=255 then byte(x"FE"); else byte(std_logic_vector(to_unsigned(i mod 256,8))); end if;
 end loop;
 byte(x"9A"); byte(x"B4");
 if corrupt=0 then check_crc('1'); else check_crc('0'); end if;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
