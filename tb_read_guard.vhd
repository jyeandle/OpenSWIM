library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_read_guard is end;
architecture test of tb_read_guard is
 signal clk : std_logic := '0';
 signal rst, complete, rd, ack : std_logic := '0';
 signal dev, enabled, sel, ready : std_logic := '1';
 signal gen : unsigned(31 downto 0) := (others=>'0');
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_read_guard port map(clk,rst,dev,enabled,sel,ready,complete,rd,gen,ack);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure check_ack(expected: std_logic) is begin complete<='1'; rd<='1'; wait for 1 ns; assert ack=expected severity failure; step; complete<='0'; rd<='0'; end;
 begin
 rst<='1'; step; rst<='0'; dev<='0'; step; dev<='1'; step; check_ack('1');
 dev<='0'; step; dev<='1'; step; gen<=gen+1; step;
 dev<='0'; step; dev<='1'; step; check_ack('0'); -- overlapping assertion cannot replace token
 dev<='0'; step; dev<='1'; step; enabled<='0'; step; enabled<='1'; step; check_ack('0');
 ready<='0'; dev<='0'; step; dev<='1'; step; ready<='1'; gen<=gen+1; step; check_ack('0');
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
