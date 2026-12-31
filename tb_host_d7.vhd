library ieee;
use ieee.std_logic_1164.all;
entity tb_host_d7 is end;
architecture test of tb_host_d7 is
 signal clk : std_logic := '0';
 signal reset_n, dev_n, capture : std_logic := '0';
 signal rd, dout : std_logic_vector(7 downto 0) := x"12";
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_host_bus port map(clk,reset_n,dev_n,'0',"0000",x"00",rd,dout,open,open,open,open,open,capture);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 dev_n<='1'; step; reset_n<='1'; capture<='1'; step;
 dev_n<='0'; step; rd<=x"B4"; step;
 assert dout=x"34" report "D7 not held" severity failure;
 dev_n<='1'; step; assert dout=x"B4" severity failure;
 capture<='0'; dev_n<='0'; step; rd<=x"56"; step;
 assert dout=x"56" report "Legacy read changed" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
