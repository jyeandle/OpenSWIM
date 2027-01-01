library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_q3_decoder_bridge is end;
architecture test of tb_q3_decoder_bridge is
 constant T : time := 10416666 fs;
 signal clk : std_logic := '0';
 signal rst,dev,q3,en : std_logic := '0';
 signal din,dout,expected : std_logic_vector(7 downto 0) := x"00";
 signal done,fault : std_logic;
 signal addr,expected_addr,result_addr : std_logic_vector(3 downto 0) := x"1";
 signal token,expected_token,result_token : std_logic_vector(32 downto 0) := (others=>'0');
 signal result_write : std_logic;
 signal ism : std_logic := '0';
 signal expected_write : std_logic := '1';
 signal count : natural := 0;
 signal committed : std_logic := '0';
 signal committed_data : std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after T/2;
 dut: entity work.swim_q3_decoder_bridge
 port map(clk,rst,q3,dev,ism,en,addr,din,done,fault,dout,token,result_addr,result_token,result_write);
 process(clk,rst) begin
 if rst='0' then committed<='0'; committed_data<=(others=>'0');
 elsif rising_edge(clk) then
 committed<=done;
 if done='1' then committed_data<=dout; end if;
 end if;
 end process;
 process(clk) begin
 if rising_edge(clk) and rst='1' then
 assert fault='0' report "unexpected bridge fault" severity failure;
 if done='1' then
 assert result_addr=expected_addr and result_token=expected_token and result_write=expected_write report "bridge metadata mismatch" severity failure;
 assert dout=expected report "bridge byte mismatch: " & to_hstring(dout) severity failure;
 count<=count+1;
 end if;
 end if;
 end process;
 process
 variable before : natural;
 variable released, latency, worst : time := 0 ns;
 variable misses : natural := 0;
 variable consumer_worst : time := 0 ns;
 variable consumer_misses : natural := 0;
 begin
 dev<='1'; wait for 3*T; rst<='1'; wait for 520 ns;
 for phase in 0 to 15 loop
 for mode in 0 to 3 loop
 before:=count; q3<='0'; din<=x"A5";
 addr<=std_logic_vector(to_unsigned(2*(phase mod 8)+1,4));
 expected_addr<=std_logic_vector(to_unsigned(2*(phase mod 8)+1,4));
 token<=std_logic_vector(to_unsigned(phase*4+mode+1,33));
 expected_token<=std_logic_vector(to_unsigned(phase*4+mode+1,33));
 if mode=2 then en<='0'; else en<='1'; end if;
 if mode=0 or mode=3 then expected<=x"A5"; else expected<=x"5A"; end if;
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 dev<='0'; wait for 80 ns;
 if mode=0 or mode=2 then q3<='1'; end if;
 wait for 20 ns;
 if mode/=3 then din<=x"5A"; end if;
 wait for 39 ns;
 if mode=3 then q3<='1'; end if;
 wait for 1 ns; dev<='1'; released:=now;
 addr<=x"0"; token<=(others=>'1');
 wait until done='1' for 100 ns;
 assert done='1' report "bridge completion timeout" severity failure;
 latency:=now-released;
 if latency>worst then worst:=latency; end if;
 if latency>55 ns then misses:=misses+1; end if;
 wait until committed='1' for 30 ns;
 assert committed='1' and committed_data=expected report "downstream register capture mismatch" severity failure;
 latency:=now-released;
 if latency>consumer_worst then consumer_worst:=latency; end if;
 if latency>55 ns then consumer_misses:=consumer_misses+1; end if;
 wait for 300 ns; q3<='0'; wait for 520 ns;
 assert count=before+1 report "bridge completion count mismatch" severity failure;
 end loop;
 end loop;
 -- Abort an active synchronous transaction with reset.
 before:=count; en<='1'; din<=x"A5"; dev<='0'; wait for 80 ns;
 q3<='1'; wait for 1 ns; rst<='0'; dev<='1';
 wait for 3*T; rst<='1'; wait for 300 ns; q3<='0'; wait for 520 ns;
 assert count=before report "reset leaked bridge completion" severity failure;
 -- Verify clean fallback after reset.
 expected<=x"3C"; din<=x"3C"; addr<=x"1"; expected_addr<=x"1"; token<=(others=>'0'); expected_token<=(others=>'0'); wait for 40 ns; dev<='0'; wait for 100 ns; dev<='1';
 wait for 520 ns;
 assert count=before+1 report "post-reset bridge fallback missing" severity failure;
 -- ISM write/read direction and full-width token retention.
 ism<='1'; en<='1'; q3<='0';
 for direction in 0 to 1 loop
 before:=count; din<=x"69"; expected<=x"69";
 if direction=0 then
 addr<=x"7"; expected_addr<=x"7"; expected_write<='1';
 else
 addr<=x"8"; expected_addr<=x"8"; expected_write<='0';
 end if;
 token<=(others=>'1'); expected_token<=(others=>'1');
 wait for 40 ns; dev<='0'; wait for 100 ns; dev<='1';
 addr<=x"F"; token<=(others=>'0'); wait for 520 ns;
 assert count=before+1 report "ISM direction completion missing" severity failure;
 end loop;
 report "CONSUMER_MAX_LATENCY " & time'image(consumer_worst) & " DEADLINE_MISSES " & integer'image(consumer_misses) severity note;
 report "BRIDGE_MAX_LATENCY " & time'image(worst) & " DEADLINE_MISSES " & integer'image(misses) severity note;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
