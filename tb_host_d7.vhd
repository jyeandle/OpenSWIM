library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_host_d7 is end;
architecture test of tb_host_d7 is
 signal clk : std_logic := '0';
 signal reset_n, dev_n, capture : std_logic := '0';
 signal rd, dout : std_logic_vector(7 downto 0) := x"12";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_host_bus port map(clk,reset_n,dev_n,'0',"0000",x"00",rd,dout,open,open,open,open,open,capture);
 process
 variable initial_byte, next_byte, expected : std_logic_vector(7 downto 0);
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 dev_n<='1'; step; reset_n<='1'; capture<='1'; step;
 dev_n<='0'; step; rd<=x"B4"; step;
 assert dout=x"34" report "D7 not held" severity failure;
 dev_n<='1'; step; assert dout=x"B4" severity failure;
 capture<='0'; dev_n<='0'; step; rd<=x"56"; step;
 assert dout=x"56" report "Legacy read changed" severity failure;
 dev_n<='1'; step;
 for enabled in 0 to 1 loop
 for initial_msb in 0 to 1 loop
 for next_value in 0 to 255 loop
  initial_byte:=std_logic_vector(to_unsigned(initial_msb*128+18,8));
  next_byte:=std_logic_vector(to_unsigned(next_value,8));
  if enabled=1 then capture<='1'; else capture<='0'; end if;
  rd<=initial_byte; step;
  dev_n<='0'; step;
  rd<=next_byte; step;
  expected:=next_byte;
  if enabled=1 then expected(7):=initial_byte(7); end if;
  assert dout=expected report "MSB hold matrix mismatch" severity failure;
  dev_n<='1'; step;
  assert dout=next_byte report "MSB hold leaked beyond select" severity failure;
 end loop;
 end loop;
 end loop;
 report "MSB_HOLD_MATRIX_PASS=1024" severity note;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
