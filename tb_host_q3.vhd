library ieee;
use ieee.std_logic_1164.all;
entity tb_host_q3 is end;
architecture test of tb_host_q3 is
 constant T : time := 10416666 fs;
 signal clk : std_logic := '0';
 signal rst_n, dev : std_logic := '1';
 signal q3, en : std_logic := '0';
 signal din, wd : std_logic_vector(7 downto 0) := x"00";
 signal access_s, wr : std_logic;
 signal db,de,dw,dm : std_logic;
 signal df : std_logic_vector(7 downto 0);
 signal begin_count,end_count : natural := 0;
 signal count : natural := 0;
 signal check_release_byte : std_logic := '0';
 signal release_byte : std_logic_vector(7 downto 0) := x"00";
 signal expected : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after T/2;
 dut: entity work.swim_host_bus port map(clk=>clk,reset_n=>rst_n,dev_n=>dev,ism_selected=>'0',address=>x"1",data_in=>din,read_data=>x"00",data_out=>open,write_data=>wd,data_oe=>open,access_strobe=>access_s,write_strobe=>wr,access_address=>open,q3=>q3,q3_capture_enable=>en,decoder_begin=>db,decoder_end=>de,decoder_write=>dw,decoder_q3_mode=>dm,decoder_fallback=>df);
 process(clk)
 variable pending : boolean := false;
 variable mode_q : std_logic := '0';
 begin
 if rising_edge(clk) then
 if rst_n='0' then pending:=false;
 else
 if db='1' then
 assert not pending and dw='1' and dm=en report "decoder begin metadata mismatch" severity failure;
 pending:=true; mode_q:=dm; begin_count<=begin_count+1;
 end if;
 if de='1' then
 assert pending and dw='1' and dm=mode_q report "decoder end metadata mismatch" severity failure;
 if check_release_byte='1' then
 assert df=release_byte report "decoder fallback mismatch against release byte: actual=" & to_hstring(df) & " expected=" & to_hstring(release_byte) severity failure;
 else
 assert df=din report "decoder fallback mismatch for stable release data: actual=" & to_hstring(df) & " live=" & to_hstring(din) severity failure;
 end if;
 pending:=false; end_count<=end_count+1;
 end if;
 assert not (db='1' and de='1') report "overlapping decoder boundaries" severity failure;
 end if;
 end if;
 end process;
 process(clk) begin
 if rising_edge(clk) and access_s='1' then
 assert wr='1' and wd=expected report "Q3 capture or fallback mismatch" severity failure;
 count<=count+1;
 end if;
 end process;
 process
 variable before : natural;
 begin
 rst_n<='0'; wait for 3*T; rst_n<='1'; wait for 520 ns;
 for phase in 0 to 15 loop
 for mode in 0 to 2 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count;
 if mode=2 then en<='0'; else en<='1'; end if;
 if mode=0 then expected<=x"A5"; else expected<=x"5A"; end if;
 q3<='0'; din<=x"A5"; wait for 40 ns;
 dev<='0'; wait for 80 ns;
 if mode/=1 then q3<='1'; end if;
 wait for 20 ns; din<=x"5A"; wait for 40 ns;
 dev<='1'; wait for 220 ns; q3<='0'; wait for 520 ns;
 assert count=before+1 report "Q3 transaction missing or duplicated" severity failure;
 end loop;
 end loop;
 before:=count; en<='1'; din<=x"A5"; dev<='0'; wait for 80 ns;
 q3<='1'; wait for 20 ns; rst_n<='0'; dev<='1'; q3<='0';
 wait for 3*T; rst_n<='1'; wait for 520 ns;
 assert count=before report "reset emitted aborted transaction" severity failure;
 expected<=x"5A"; din<=x"5A"; wait for 40 ns; dev<='0'; wait for 100 ns;
 dev<='1'; wait for 520 ns;
 assert count=before+1 report "post-reset fallback missing" severity failure;
 -- Q3 already high at select assertion must not count as a new edge.
 before:=count; en<='1'; q3<='1'; din<=x"A5"; wait for 80 ns;
 expected<=x"5A"; dev<='0'; wait for 60 ns;
 din<=x"5A"; wait for 40 ns; dev<='1'; wait for 520 ns;
 assert count=before+1 report "preexisting Q3 high fallback missing" severity failure;
 q3<='0'; wait for 520 ns;
 -- Q3 rising after select release must not contaminate the next transaction.
 before:=count; expected<=x"5A"; dev<='0'; wait for 100 ns;
 check_release_byte<='1'; release_byte<=x"5A";
 dev<='1'; wait for 20 ns; q3<='1'; din<=x"A5"; wait for 520 ns;
 check_release_byte<='0';
 assert count=before+1 report "post-select Q3 transaction mismatch" severity failure;
 before:=count; din<=x"5A"; wait for 40 ns; dev<='0'; wait for 100 ns;
 dev<='1'; wait for 520 ns;
 assert count=before+1 report "stale Q3 capture leaked into next transaction" severity failure;
 -- Characterize a Q3 edge 1 ns before DEV release. The sampled
 -- implementation captures Q3 only if a fabric rising edge lies in
 -- that interval. This is an intentional limitation test, not compliance.
 q3<='0'; wait for 520 ns;
 for phase in 0 to 15 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count; en<='1'; din<=x"A5"; dev<='0';
 wait for 10*T-1 ns; q3<='1';
 -- The Q3-associated byte is stable through release; distinguish
 -- capture source using a later test with legal data hold windows.
 expected<=x"A5"; wait for 1 ns; dev<='1';
 wait for 520 ns;
 assert count=before+1 report "near-boundary Q3 lost transaction" severity failure;
 q3<='0'; wait for 520 ns;
 end loop;
 -- Apple write data setup 35 ns and hold 10 ns at DEV release.
 check_release_byte<='1'; en<='0'; q3<='0';
 for phase in 0 to 15 loop
 before:=count; din<=x"00"; expected<=x"96"; release_byte<=x"96";
 dev<='0'; wait for 60 ns;
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 din<=x"96"; wait for 35 ns; dev<='1';
 wait for 10 ns; din<=x"69"; wait for 520 ns;
 assert count=before+1 report "minimum hold transaction missing" severity failure;
 end loop;
 check_release_byte<='0';
 -- Change live mode after decoder start; observed metadata must
 -- retain the initial mode through completion.
 for mode in 0 to 1 loop
 before:=count; q3<='0'; din<=x"5A"; expected<=x"5A";
 if mode=0 then en<='0'; else en<='1'; end if;
 wait for 40 ns; dev<='0'; wait for 60 ns;
 en<=not en; wait for 40 ns; dev<='1'; wait for 520 ns;
 assert count=before+1 report "mode change transaction missing" severity failure;
 end loop;
 assert end_count=count report "decoder end/access count mismatch" severity failure;
 assert begin_count=end_count+1 report "decoder begin count mismatch (one reset abort expected)" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
