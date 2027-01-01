library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_iwm_msb_mode is end;
architecture test of tb_iwm_msb_mode is
 constant cp : time := 1 sec/96000000;
 constant hp : time := 1 sec/15667200;
 constant cell : time := 32*hp;
 signal clk,fclk,reset_n : std_logic := '0';
 signal dev_n,pin : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,motor : std_logic;
begin
 clk<=not clk after cp/2; fclk<=not fclk after hp/2;
 dut: entity work.swim_top generic map(EXPERIMENTAL_D7_CAPTURE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>pin,sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>open,wrdata=>open,ism_mode=>open,motor_state=>motor,q3_in=>'0');
 process
 procedure access_bus(ad,data: std_logic_vector) is
 begin a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns; end;
 constant pattern : std_logic_vector(7 downto 0):=x"D5";
 begin
 for mode in 0 to 3 loop
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(24+mode,8)));
 access_bus(x"E",x"00"); access_bus(x"C",x"00");
 a<=x"9"; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1';
 wait until motor='1' for 1 us; assert motor='1' severity failure;
 a<=x"0"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(7)='0' report "initial MSB not clear" severity failure;
 for b in 7 downto 0 loop
 wait for cell/2; if pattern(b)='1' then pin<='0'; end if;
 wait for 100 ns; pin<='1'; wait for cell/2-100 ns;
 end loop;
 wait for 500 ns;
 if mode mod 2=1 then
 assert dout=x"55" report "MSB latch mode did not hold zero" severity failure;
 else
 assert dout=x"D5" report "MSB changed incorrectly with latch disabled" severity failure;
 end if;
 dev_n<='1'; wait for 150 ns;
 dev_n<='0'; wait for 100 ns;
 assert dout=x"D5" report "read begun before ready consumed new byte" severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
