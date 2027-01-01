library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_write_interval is end;
architecture test of tb_write_interval is
 signal clk,rst,action,accept,valid : std_logic := '0';
 signal nominal : natural range 0 to 777 := 0;
 signal offs : natural range 0 to 30 := 0;
 signal spacing : natural range 0 to 807;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_write_interval port map(clk,rst,action,accept,nominal,offs,spacing,valid);
 process
 variable prior : natural := 0;
 procedure check(n,o,s: natural) is
 begin
 nominal<=n; offs<=o; accept<='1'; wait for 1 ns;
 assert spacing=s and valid='1' severity failure;
 wait until rising_edge(clk); wait for 1 ns; accept<='0'; prior:=o;
 end;
 begin
 rst<='1'; wait until rising_edge(clk); wait for 1 ns;
 rst<='0'; action<='1';
 check(100,14,114); check(126,18,130); check(63,10,55); check(126,14,130);
 nominal<=1; offs<=0; wait for 1 ns;
 assert valid='0' and spacing=0 severity failure;
 check(63,14,63);
 action<='0'; wait until rising_edge(clk); wait for 1 ns;
 action<='1'; check(63,14,77);
 -- Sweep every offset pair and nominal boundary, including invalid intervals.
 for p in 0 to 30 loop
 for o in 0 to 30 loop
 for n in 0 to 31 loop
 check(100,p,100+p-prior);
 nominal<=n; offs<=o; wait for 1 ns;
 if n+o>p then
 assert valid='1' and spacing=n+o-p severity failure;
 else
 assert valid='0' and spacing=0 severity failure;
 end if;
 end loop;
 check(100,p,100+p-prior);
 nominal<=777; offs<=o; wait for 1 ns;
 assert valid='1' and spacing=777+o-p severity failure;
 end loop;
 end loop;
 report "write interval tests passed"; report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
