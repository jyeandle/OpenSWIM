library ieee;
use ieee.std_logic_1164.all;
entity tb_ism_q3_short_hold is end;
architecture test of tb_ism_q3_short_hold is
 constant period : time := 1 sec/96000000;
 signal clk,reset_n,q3 : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal di,wd : std_logic_vector(7 downto 0) := x"00";
 signal access_s,write_s : std_logic;
begin
 clk<=not clk after period/2;
 dut: entity work.swim_host_bus port map(clk=>clk,reset_n=>reset_n,dev_n=>dev_n,
 ism_selected=>'1',address=>x"4",data_in=>di,read_data=>x"00",data_out=>open,
 write_data=>wd,data_oe=>open,access_strobe=>access_s,write_strobe=>write_s,
 access_address=>open,q3_in=>q3,q3_enable=>'1');
 process
 variable failures : natural := 0;
 variable valid_byte, late_byte : std_logic_vector(7 downto 0);
 begin
 wait for 100 ns; reset_n<='1'; wait for 100 ns;
 for setup_case in 0 to 1 loop
 for pattern in 0 to 1 loop
 if pattern=0 then valid_byte:=x"A5"; late_byte:=x"3C";
 else valid_byte:=x"00"; late_byte:=x"FF"; end if;
 for edge_kind in 0 to 1 loop
 for phase in 1 to 104 loop
  q3<='0'; di<=x"11"; if edge_kind=0 then dev_n<='0'; end if; wait for 100 ns;
  if setup_case=0 then di<=valid_byte; end if;
  wait until rising_edge(clk);
  if setup_case=1 then
   wait for period + phase*100 ps - 2 ns;
   di<=valid_byte; wait for 2 ns;
  else wait for phase*100 ps; end if;
  q3<='1'; if edge_kind=1 then dev_n<='0'; end if;
  wait for 10 ns; di<=late_byte;
  if edge_kind=0 or edge_kind=1 then
   wait for 20 ns; q3<='0'; wait for 20 ns; q3<='1';
   wait for 40 ns; dev_n<='1';
  end if;
  wait until access_s='1' for 100 ns;
  assert access_s='1' and write_s='1' report "missing transaction" severity failure;
  if wd/=valid_byte then
   failures:=failures+1;
   report "SHORT_HOLD_MISMATCH setup=" & integer'image(setup_case) & " edge=" & integer'image(edge_kind) & " phase=" & integer'image(phase) & " pattern=" & integer'image(pattern) & " actual=" & to_hstring(wd) severity note;
  end if;
  q3<='0'; wait for 100 ns;
 end loop;
 end loop;
 end loop;
 end loop;
 report "SHORT_HOLD_FAILURES=" & integer'image(failures) & "/832" severity note;
 assert failures=0 report "10 ns host capture hold requirement failed" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
