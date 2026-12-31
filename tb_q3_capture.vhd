library ieee;
use ieee.std_logic_1164.all;
entity tb_q3_capture is end;
architecture test of tb_q3_capture is
 signal clk,reset_n,q3,enable : std_logic := '0';
 signal dev_n,ism : std_logic := '1';
 signal a,aa : std_logic_vector(3 downto 0) := x"4";
 signal di,wd : std_logic_vector(7 downto 0) := x"00";
 signal oe,access_s,write_s : std_logic;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_host_bus port map(clk=>clk,reset_n=>reset_n,dev_n=>dev_n,
 ism_selected=>ism,address=>a,data_in=>di,read_data=>x"00",data_out=>open,
 write_data=>wd,data_oe=>oe,access_strobe=>access_s,write_strobe=>write_s,
 access_address=>aa,q3_in=>q3,q3_enable=>enable);
 process
 procedure txn(ad:std_logic_vector(3 downto 0); en,mode,edge_present:std_logic;
 expected:std_logic_vector(7 downto 0); expected_write:std_logic) is begin
 a<=ad; enable<=en; ism<=mode; q3<='0'; di<=x"11"; wait for 50 ns;
 dev_n<='0'; wait for 50 ns;
 di<=x"A5"; wait for 20 ns; q3<=edge_present; wait for 30 ns;
 q3<='0'; di<=x"3C"; wait for 30 ns; q3<=edge_present; wait for 30 ns;
 q3<='0'; di<=x"69"; wait for 50 ns; dev_n<='1';
 wait until access_s='1' for 100 ns;
 assert access_s='1' and write_s=expected_write and aa=ad report "transaction metadata" severity failure;
 if expected_write='1' then assert wd=expected report "Q3 write byte mismatch" severity failure; end if;
 wait for 100 ns;
 end;
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 txn(x"4",'1','1','1',x"A5",'1');
 txn(x"4",'1','1','0',x"69",'1');
 txn(x"4",'0','1','1',x"69",'1');
 txn(x"C",'1','1','1',x"00",'0');
 txn(x"4",'1','1','1',x"A5",'1');
 txn(x"4",'0','1','0',x"69",'1');
 txn(x"F",'0','0','1',x"69",'1');
 reset_n<='0'; wait for 20 ns; reset_n<='1'; wait for 100 ns;
 txn(x"4",'1','1','0',x"69",'1');
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
