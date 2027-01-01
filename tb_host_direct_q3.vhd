library ieee;
use ieee.std_logic_1164.all;
entity tb_host_direct_q3 is end;
architecture test of tb_host_direct_q3 is
 signal clk : std_logic := '0';
 signal rst,q3,en : std_logic := '0';
 signal dev : std_logic := '1';
 signal addr,oa : std_logic_vector(3 downto 0) := x"1";
 signal din,dout,wd : std_logic_vector(7 downto 0) := x"00";
 signal oe,access_s,write_s,fault : std_logic;
 signal count : natural := 0;
 signal faults : natural := 0;
 signal allow_fault : std_logic := '0';
 signal expected : std_logic_vector(7 downto 0) := x"A5";
 signal expected_write : std_logic := '1';
begin
 clk<=not clk after 5208333 fs;
 dut: entity work.swim_host_bus generic map(DIRECT_Q3=>true)
 port map(clk=>clk,reset_n=>rst,dev_n=>dev,ism_selected=>'0',
 address=>addr,data_in=>din,read_data=>x"96",data_out=>dout,
 write_data=>wd,data_oe=>oe,access_strobe=>access_s,write_strobe=>write_s,
 access_address=>oa,q3=>q3,q3_capture_enable=>en,q3_fault=>fault);
 process(clk) begin
 if rising_edge(clk) and rst='1' then
 if fault='1' then
 assert allow_fault='1' report "unexpected Q3 fault" severity failure;
 faults<=faults+1;
 assert access_s='0' and write_s='0' report "fault leaked completion" severity failure;
 end if;
 if access_s='1' then
 assert write_s=expected_write severity failure;
 if expected_write='1' then
 assert wd=expected and oa=x"1" severity failure;
 end if;
 count<=count+1;
 else assert write_s='0' severity failure;
 end if;
 end if;
 end process;
 process begin
 wait for 40 ns; rst<='1'; wait for 520 ns;
 en<='1'; din<=x"A5"; dev<='0'; wait for 80 ns;
 q3<='1'; wait for 40 ns; din<=x"5A"; wait for 40 ns; dev<='1';
 wait for 520 ns; q3<='0'; assert count=1 severity failure;
 en<='0'; expected<=x"3C"; din<=x"3C"; wait for 40 ns;
 dev<='0'; wait for 140 ns; dev<='1'; wait for 520 ns;
 assert count=2 severity failure;
 en<='1'; expected_write<='0'; addr<=x"0"; wait for 40 ns;
 dev<='0'; wait for 1 ns; assert oe='1' and dout=x"96" severity failure;
 wait for 139 ns; dev<='1'; wait for 1 ns; assert oe='0' severity failure;
 wait for 520 ns; assert count=3 severity failure;
 -- Reset during a selected synchronous write must abort completion.
 expected_write<='1'; addr<=x"1"; din<=x"A5"; wait for 40 ns;
 dev<='0'; wait for 80 ns; q3<='1'; wait for 1 ns;
 rst<='0'; dev<='1'; wait for 40 ns;
 assert oe='0' and access_s='0' and write_s='0' severity failure;
 rst<='1'; wait for 520 ns; q3<='0'; wait for 520 ns;
 assert count=3 report "reset leaked host completion" severity failure;
 -- Clean synchronous fallback following reset.
 expected<=x"69"; din<=x"69"; wait for 40 ns;
 dev<='0'; wait for 140 ns; dev<='1'; wait for 520 ns;
 assert count=4 report "post-reset host completion missing" severity failure;
 -- Two selected Q3 events must reject the transaction.
 allow_fault<='1'; din<=x"69"; wait for 40 ns; dev<='0';
 wait for 80 ns; q3<='1'; wait for 280 ns; q3<='0';
 wait for 200 ns; q3<='1'; wait for 80 ns; dev<='1';
 wait for 520 ns; q3<='0';
 assert count=4 and faults=1 report "duplicate Q3 event not rejected" severity failure;
 allow_fault<='0'; wait for 520 ns;
 -- A fault must not poison the next legal transaction.
 expected<=x"72"; din<=x"72"; wait for 40 ns;
 dev<='0'; wait for 140 ns; dev<='1'; wait for 520 ns;
 assert count=5 and faults=1 report "post-fault recovery failed" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
