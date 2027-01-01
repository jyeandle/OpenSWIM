library ieee;
use ieee.std_logic_1164.all;
entity tb_q3_edge_capture is end;
architecture test of tb_q3_edge_capture is
 signal q3,rst,dev : std_logic := '0';
 signal din,dout : std_logic_vector(7 downto 0) := x"00";
 signal selected,toggle : std_logic;
begin
 dut: entity work.swim_q3_edge_capture port map(q3,rst,dev,din,dout,selected,toggle);
 process
 begin
 wait for 20 ns;
 assert toggle='0' and selected='0' and dout=x"00" severity failure;
 rst<='1'; dev<='0'; din<=x"A5"; wait for 40 ns;
 q3<='1'; wait for 1 ns; dev<='1'; wait for 10 ns;
 assert toggle='1' and selected='1' and dout=x"A5" report "selected edge snapshot mismatch" severity failure;
 din<=x"5A"; wait for 260 ns;
 assert dout=x"A5" and selected='1' severity failure;
 q3<='0'; wait for 200 ns;
 q3<='1'; wait for 1 ns; dev<='0'; wait for 10 ns;
 assert toggle='0' and selected='0' and dout=x"5A" report "unselected edge snapshot mismatch" severity failure;
 rst<='0'; wait for 1 ns;
 assert toggle='0' and selected='0' and dout=x"00" severity failure;
 rst<='1'; wait for 20 ns;
 assert toggle='0' and dout=x"00" report "reset release fabricated event" severity failure;
 q3<='0'; wait for 200 ns; din<=x"C3"; wait for 40 ns;
 q3<='1'; wait for 1 ns;
 assert toggle='1' and selected='1' and dout=x"C3" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
