library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_host_phase is end;
architecture test of tb_host_phase is
 constant T : time := 10416666 fs;
 signal clk : std_logic := '0';
 signal rst_n, dev : std_logic := '1';
 signal addr, completed : std_logic_vector(3 downto 0) := x"1";
 signal din, wd : std_logic_vector(7 downto 0) := x"A5";
 signal access_s, wr, oe : std_logic;
 signal read_test : std_logic := '0';
 signal dout : std_logic_vector(7 downto 0);
 signal count : natural := 0;
 signal expected_addr : std_logic_vector(3 downto 0) := x"1";
 signal expected_data : std_logic_vector(7 downto 0) := x"A5";
begin
 clk<=not clk after T/2;
 dut: entity work.swim_host_bus port map(clk,rst_n,dev,'0',addr,din,x"5A",dout,wd,oe,access_s,wr,completed);
 process(oe,dev) begin
 if dev='0' and read_test='0' then assert oe='0' report "host output enabled during write" severity failure; end if;
 end process;
 process(clk) begin
 if rising_edge(clk) and access_s='1' then
 if read_test='1' then
 assert completed=expected_addr and wr='0' report "read metadata mismatch" severity failure;
 else
 assert completed=expected_addr and wd=expected_data and wr='1' report "host phase metadata mismatch" severity failure;
 end if;
 count<=count+1;
 end if;
 end process;
 process
 variable before : natural;
 begin
 rst_n<='0'; wait for 3*T; rst_n<='1'; wait for 3*T;
 for width in 1 to 4 loop
 for phase in 0 to 15 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count;
 din<=std_logic_vector(to_unsigned(width*16+phase,8));
 expected_data<=std_logic_vector(to_unsigned(width*16+phase,8));
 wait for 2*T;
 dev<='0'; wait for width*T; dev<='1';
 wait for 6*T;
 assert count=before+1 report "host phase transaction missing or duplicated" severity failure;
 assert oe='0' report "write transaction drove host bus" severity failure;
 end loop;
 end loop;
 -- Characterize half-cycle pulses: exactly eight of sixteen phases
 -- intersect a rising sample edge in this ideal digital model.
 for phase in 0 to 15 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count;
 dev<='0'; wait for T/2; dev<='1';
 wait for 6*T;
 if phase<8 then
 assert count=before report "unexpected subcycle capture" severity failure;
 else
 assert count=before+1 report "expected subcycle capture missing" severity failure;
 end if;
 end loop;
 -- Apple T03/T04: address setup 15 ns, data setup 35 ns,
 -- data hold 10 ns, address may change immediately after DEV rises.
 -- Use 100 ns select and 520 ns recovery as exploratory durations.
 for phase in 0 to 15 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count;
 addr<=x"3"; expected_addr<=x"3";
 din<=x"00"; expected_data<=std_logic_vector(to_unsigned(128+phase,8));
 wait for 15 ns;
 dev<='0'; wait for 65 ns;
 din<=expected_data; wait for 35 ns;
 dev<='1'; addr<=x"1";
 wait for 10 ns; din<=x"FF";
 wait for 520 ns;
 assert count=before+1 report "Apple write window transaction missing or duplicated" severity failure;
 end loop;
 -- T05 exploratory bus-only read access, fixed read data.
 read_test<='1'; addr<=x"0"; expected_addr<=x"0";
 for phase in 0 to 15 loop
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 before:=count;
 dev<='0'; wait for 95 ns;
 assert oe='1' and dout=x"5A" report "read access deadline failed" severity failure;
 wait for 5 ns; dev<='1'; wait for 1 ns;
 assert oe='0' report "read output enable did not release" severity failure;
 wait for 520 ns;
 assert count=before+1 report "read transaction missing or duplicated" severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
