library ieee;
use ieee.std_logic_1164.all;
entity tb_live_decode is end;
architecture test of tb_live_decode is
 signal clk : std_logic := '0';
 signal rst, st : std_logic := '0';
 signal a, la : std_logic_vector(3 downto 0) := x"0";
 signal rd : std_logic_vector(7 downto 0);
 signal sel, ack : std_logic;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_control generic map(4) port map(clk,rst,'1','1',st,a,x"00",x"A5",x"C0",'1',rd,open,open,open,open,open,open,open,open,open,ack,"000",sel,la,'1');
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst<='1'; step; rst<='0'; a<=x"9"; st<='1'; step; st<='0';
 a<=x"D"; la<=x"C"; st<='1'; wait for 1 ns;
 assert rd=x"A5" and sel='1' and ack='0' severity failure;
 step; st<='0'; la<=x"0"; wait for 1 ns;
 assert rd=x"A0" and sel='0' severity failure;
 a<=x"C"; la<=x"0"; st<='1'; wait for 1 ns;
 assert rd=x"A5" and sel='1' and ack='1' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
