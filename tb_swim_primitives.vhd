library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_swim_primitives is end;
architecture test of tb_swim_primitives is
  signal clk : std_logic := '0';
  signal rst, wr, b6, ex, sel, valid, load, mark, prev, last : std_logic := '0';
  signal d, md : std_logic_vector(7 downto 0) := x"00";
  signal crc, raw : std_logic_vector(15 downto 0);
begin
 watchdog: process begin wait for 9 ms; assert false report "testbench timeout" severity failure; wait; end process;

  clk<=not clk after 5 ns;
  m: entity work.swim_mode_switch port map(clk,rst,wr,b6,ex,sel);
  c: entity work.swim_crc port map(clk,rst,load,valid,x"FFFF",d,crc);
  e: entity work.swim_mfm_encoder port map(md,prev,mark,raw,last);
  process
    procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
    procedure mode_write(b: std_logic) is begin wr<='1'; b6<=b; tick; wr<='0'; end;
  begin
    rst<='1'; tick; rst<='0'; assert sel='0' severity failure;
    mode_write('1'); mode_write('0'); mode_write('1'); assert sel='0' severity failure;
    mode_write('1'); assert sel='1' severity failure;
    ex<='1'; tick; ex<='0'; assert sel='0' severity failure;
    for i in 49 to 57 loop d<=std_logic_vector(to_unsigned(i,8)); valid<='1'; tick; end loop;
    valid<='0'; assert crc=x"29B1" report "CRC check failed" severity failure;
    md<=x"A1"; mark<='1'; wait for 1 ns; assert raw=x"4489" severity failure;
    md<=x"C2"; wait for 1 ns; assert raw=x"5224" severity failure;
    md<=x"00"; mark<='0'; wait for 1 ns; assert raw=x"AAAA" severity failure;
    report "Primitive checks passed"; report "REGRESSION_PASS" severity note; std.env.finish;
  end process;
end architecture;
