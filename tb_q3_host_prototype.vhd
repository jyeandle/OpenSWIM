library ieee;
use ieee.std_logic_1164.all;
entity tb_q3_host_prototype is
 generic(GUARD_CYCLES : positive := 4; EARLY_DELIVERY : boolean := false; DIRECT_DELIVERY : boolean := false);
end;
architecture test of tb_q3_host_prototype is
 constant T : time := 10416666 fs;
 signal clk : std_logic := '0';
 signal rst,q3,b,e,m,c,f : std_logic := '0';
 signal dev : std_logic := '1';
 signal hd,fd,d : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after T/2;
 dut: entity work.swim_q3_host_prototype
 generic map(GUARD_CYCLES, EARLY_DELIVERY, DIRECT_DELIVERY)
 port map(clk,rst,q3,dev,hd,b,e,m,fd,c,f,d);
 process
 variable released_at, latency, min_latency, max_latency : time;
 variable deadline_misses : natural := 0;
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 min_latency:=time'high; max_latency:=0 ns;
 step; rst<='1'; step;
 for phase in 0 to 15 loop
 for mode in 0 to 2 loop
 for release_edges in 2 to 4 loop
 q3<='0'; dev<='1'; wait for 200 ns;
 hd<=x"A5"; fd<=x"5A";
 if mode=2 then m<='0'; else m<='1'; end if;
 dev<='0'; b<='1'; step; b<='0';
 wait for 60 ns;
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 if mode/=1 then q3<='1'; end if;
 wait for 1 ns; dev<='1'; released_at:=now;
 -- Sweep modeled release detector latency independently of Q3 phase.
 for i in 1 to release_edges-1 loop step; end loop;
 e<='1'; step; e<='0';
 if mode=2 then
 assert c='1' and f='0' and d=x"5A" report "async completion failed" severity failure;
 else
 assert c='0' and f='0' severity failure;
 for i in 1 to GUARD_CYCLES loop
 step;
 if i<GUARD_CYCLES then assert c='0' and f='0' severity failure; end if;
 end loop;
 assert c='1' and f='0' report "sync completion failed" severity failure;
 if mode=0 then assert d=x"A5" report "near-boundary Q3 lost: phase=" & integer'image(phase) & " release_edges=" & integer'image(release_edges) & " guard=" & integer'image(GUARD_CYCLES) & " early=" & boolean'image(EARLY_DELIVERY) & " actual=" & to_hstring(d) severity failure;
 else assert d=x"5A" report "fallback failed" severity failure; end if;
 end if;
 latency:=now-released_at-1 ns;
 if mode/=2 then
 if latency>55 ns then deadline_misses:=deadline_misses+1; end if;
 if latency<min_latency then min_latency:=latency; end if;
 if latency>max_latency then max_latency:=latency; end if;
 report "Q3_SYNC_LATENCY phase=" & integer'image(phase) & " release_edges=" & integer'image(release_edges) & " mode=" & integer'image(mode) & " latency=" & time'image(latency) severity note;
 else
 report "Q3_ASYNC_LATENCY phase=" & integer'image(phase) & " latency=" & time'image(latency) severity note;
 end if;
 step; assert c='0' and f='0' severity failure;
 wait for 300 ns;
 end loop;
 end loop;
 end loop;
 report "Q3_SYNC_LATENCY_RANGE " & time'image(min_latency) & " to " & time'image(max_latency) severity note;
 report "Q3_SYNC_DEADLINE_MISSES " & integer'image(deadline_misses) & " of 96 (55 ns modeled threshold)" severity note;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
