library ieee;
use ieee.std_logic_1164.all;
entity tb_q3_associate is end;
architecture test of tb_q3_associate is
 signal clk : std_logic := '0';
 signal rst,b,e,m,q,s,c,f : std_logic := '0';
 signal fd,qd,d : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_q3_associate port map(clk,rst,b,e,m,fd,q,s,qd,c,f,d);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure start_access(mode : std_logic) is begin
 m<=mode; b<='1'; step; b<='0'; end;
 procedure finish_access is begin e<='1'; step; e<='0'; end;
 begin
 step; rst<='1'; step; fd<=x"5A"; qd<=x"A5"; s<='1';
 -- Q3 delivery before, at, and up to four cycles after release.
 for offset in -1 to 4 loop
 start_access('1');
 if offset=-1 then q<='1'; step; q<='0'; end if;
 if offset=0 then q<='1'; end if;
 finish_access; q<='0';
 assert c='0' and f='0' severity failure;
 for i in 1 to 4 loop
 if offset=i then q<='1'; end if;
 step; q<='0';
 if i<4 then assert c='0' and f='0' severity failure;
 else assert c='1' and f='0' and d=x"A5" report "Q3 association offset failed" severity failure; end if;
 end loop;
 step; assert c='0' severity failure;
 end loop;
 start_access('1'); finish_access;
 for i in 1 to 4 loop step; end loop;
 assert c='1' and d=x"5A" severity failure;
 start_access('0'); q<='1'; step; q<='0'; finish_access;
 assert c='1' and d=x"5A" severity failure;
 start_access('1'); q<='1'; step; q<='0'; step; q<='1'; step; q<='0'; finish_access;
 for i in 1 to 4 loop step; end loop;
 assert f='1' and c='0' report "duplicate event not rejected" severity failure;
 start_access('1'); b<='1'; step; b<='0'; finish_access;
 for i in 1 to 4 loop step; end loop;
 assert f='1' and c='0' report "overlap not rejected" severity failure;
 start_access('1'); finish_access; step; rst<='0'; step; rst<='1';
 for i in 1 to 6 loop step; assert c='0' and f='0' severity failure; end loop;
 start_access('0'); finish_access; assert c='1' and d=x"5A" severity failure;
 -- Coincident transaction start and Q3 delivery.
 m<='1'; b<='1'; q<='1'; step; b<='0'; q<='0';
 finish_access;
 for i in 1 to 4 loop step; end loop;
 assert c='1' and f='0' and d=x"A5" report "coincident start event lost" severity failure;
 -- Unselected event must not replace fallback.
 start_access('1'); s<='0'; q<='1'; step; q<='0'; s<='1';
 finish_access; for i in 1 to 4 loop step; end loop;
 assert c='1' and f='0' and d=x"5A" report "unselected event accepted" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
