library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_mfm_flux_combined is end;
architecture test of tb_mfm_flux_combined is
 signal clk : std_logic := '0';
 signal rst, active, tick, channel, collision, push, mark, crc_ok : std_logic := '0';
 signal pin_n : std_logic := '1';
 signal rx : std_logic_vector(7 downto 0);
 signal received : natural := 0;
 function expected(n : natural) return std_logic_vector is
 begin
 case n is
 when 0 to 2 => return x"A1";
 when 3 => return x"FB";
 when 516 => return x"9A";
 when 517 => return x"B4";
 when others => return std_logic_vector(to_unsigned((n-4) mod 256,8));
 end case;
 end;
begin
 clk <= not clk after 5 ns;
 recovery: entity work.swim_flux_recovery generic map(96,true)
 port map(clk,rst,active,pin_n,tick,channel,collision);
 dut: entity work.swim_ism_mfm port map(clk,rst,'0',active,'0',tick,channel,x"00",'0','0','0',open,open,open,crc_ok,push,mark,rx);
 process
 variable prev : std_logic := '0';
 variable cell_index : natural := 0;
 variable cell_length : integer := 96;
 variable offset : integer := 0;
 procedure word(w : std_logic_vector(15 downto 0)) is
 begin
 for i in 15 downto 0 loop
 -- Falling edges avoid stimulus races. Synchronizer detects the pulse
 -- at phase 48 when asserted at phase 45.
 cell_length := 96;
 if cell_index mod 4 = 0 then
 if cell_index < 4144 then cell_length := 97; else cell_length := 95; end if;
 end if;
 offset := integer(cell_index mod 9)-4;
 if (cell_index / 128) mod 2 = 1 then offset := offset+8; end if;
 for c in 0 to cell_length-1 loop
 if w(i)='1' and c>=45+offset and c<49+offset then pin_n<='0'; else pin_n<='1'; end if;
 wait until falling_edge(clk);
 end loop;
 cell_index:=cell_index+1;
 end loop;
 prev:=w(0);
 end;
 procedure send_byte(b : std_logic_vector(7 downto 0)) is
 variable w : std_logic_vector(15 downto 0);
 variable p : std_logic;
 begin
 p:=prev;
 for i in 7 downto 0 loop
 w(2*i+1):=not(p or b(i)); w(2*i):=b(i); p:=b(i);
 end loop;
 word(w);
 end;
 begin
 rst<='1'; wait until falling_edge(clk); wait until falling_edge(clk);
 rst<='0'; active<='1';
 for i in 1 to 3 loop word(x"4489"); end loop;
 send_byte(x"FB");
 for i in 0 to 511 loop send_byte(std_logic_vector(to_unsigned(i mod 256,8))); end loop;
 send_byte(x"9A"); send_byte(x"B4");
 pin_n<='1'; wait for 100 ns;
 assert received=518 report "wrong recovered byte count" severity failure;
 assert crc_ok='1' report "recovered sector CRC mismatch" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process
 begin
 wait until rising_edge(clk); wait for 1 ns;
 if active='1' then
 assert collision='0' report "unexpected flux collision" severity failure;
 if push='1' then
 assert received<518 report "extra recovered byte" severity failure;
 assert rx=expected(received) report "recovered byte mismatch at " & integer'image(received) severity failure;
 if received<3 then assert mark='1' severity failure;
 else assert mark='0' severity failure; end if;
 received<=received+1;
 end if;
 end if;
 end process;
end;
