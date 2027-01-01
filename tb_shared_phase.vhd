library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_shared_phase is end;
architecture test of tb_shared_phase is
 signal clk,fclk,reset_n : std_logic := '0';
 signal dev_n : std_logic := '1';
 signal a,p,po,expected,expected_oe : std_logic_vector(3 downto 0) := "0000";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,ism,wr,wp : std_logic;
 signal monitor : boolean := false;
begin
 clk<=not clk after 5 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_top
 generic map(CLK_HZ=>100000000,EXPERIMENTAL_SHARED_PHASE=>true)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,
 host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>'1',sense=>'0',
 phases=>p,phases_oe=>po,drive1=>open,drive2=>open,wrreq=>wr,wrdata=>wp,ism_mode=>ism);
 process(p,po,monitor,expected,expected_oe) begin
 if monitor then assert p=expected and po=expected_oe report "phase data or direction discontinuity" severity failure; end if;
 end process;
 assert reset_n/='1' or (wr='0' and wp='0') report "write protection" severity failure;
 process
 procedure bus_access(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 variable pattern,other,mask : std_logic_vector(3 downto 0);
 begin
 for n in 0 to 15 loop
 reset_n<='0'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
 assert p="0000" and po="1111" and ism='0' report "reset" severity failure;
 pattern:=std_logic_vector(to_unsigned(n,4)); other:=not pattern;
 for i in 0 to 3 loop
 bus_access(std_logic_vector(to_unsigned(i,3)) & pattern(i),x"00");
 end loop;
 assert p=pattern report "IWM phase pattern " & integer'image(n) severity failure;
 expected<=pattern; expected_oe<="1111"; monitor<=true; wait for 1 ns;
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' and p=pattern and po="1111" report "ISM entry" severity failure;
 monitor<=false; wait for 1 ns;
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=("1111" & pattern) report "shared latch readback" severity failure;
 dev_n<='1'; wait for 150 ns;
 bus_access(x"4","1111" & other); assert p=other severity failure;
 expected<=other; expected_oe<="1111"; monitor<=true; wait for 1 ns;
 bus_access(x"6",x"40");
 assert ism='0' and p=other and po="1111" report "IWM return" severity failure;
 monitor<=false; wait for 1 ns;
 bus_access(x"0",x"00"); assert p=(other(3 downto 1)&'0') report "IWM update after return" severity failure;
 end loop;
 -- Every direction/data combination, including return to ISM without reset.
 for d in 0 to 15 loop
 for n in 0 to 15 loop
 reset_n<='0'; wait for 100 ns; reset_n<='1'; wait for 100 ns;
 mask:=std_logic_vector(to_unsigned(d,4));
 pattern:=std_logic_vector(to_unsigned(n,4));
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' severity failure;
 bus_access(x"4",mask & pattern);
 assert p=pattern and po=mask report "mixed phase write" severity failure;
 -- Direction changes intentionally at mode boundaries; verify settled values.
 bus_access(x"6",x"40");
 assert ism='0' and p=pattern and po="1111" report "mixed IWM entry: forced outputs" severity failure;
 bus_access(x"D",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"00"); bus_access(x"F",x"40"); bus_access(x"F",x"40");
 assert ism='1' and p=pattern and po=mask report "mixed ISM reentry: restored mask" severity failure;
 a<=x"C"; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=(mask & pattern) report "mixed phase readback" severity failure;
 dev_n<='1'; wait for 150 ns;
 monitor<=false; wait for 1 ns;
 end loop;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
