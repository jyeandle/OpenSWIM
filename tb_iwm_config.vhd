library ieee;
use ieee.std_logic_1164.all;
entity tb_iwm_config is end;
architecture test of tb_iwm_config is
 signal clk : std_logic := '0';
 signal rst, access_s : std_logic := '0';
 signal a : std_logic_vector(3 downto 0) := x"9";
 signal cfg : std_logic_vector(7 downto 5) := "000";
 signal motor, selected_read : std_logic;
 signal host, mode_value : std_logic_vector(7 downto 0) := x"00";
 signal tx_write : std_logic;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_control generic map(4,4) port map(clk,rst,'1','1',access_s,a,host,x"00",x"00",'0',open,mode_value,open,open,motor,open,open,open,tx_write,open,open,cfg,selected_read);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure access_at(v:std_logic_vector(3 downto 0)) is begin a<=v; access_s<='1'; step; access_s<='0'; end;
 begin
 rst<='1'; step; rst<='0';
 a<=x"0"; wait for 1 ns; assert selected_read='0' severity failure;
 access_at(x"9"); a<=x"0"; wait for 1 ns; assert selected_read='1' severity failure;
 access_at(x"D"); a<=x"0"; wait for 1 ns; assert selected_read='0' severity failure;
 a<=x"C"; wait for 1 ns; assert selected_read='1' severity failure;
 access_at(x"F"); a<=x"C"; wait for 1 ns; assert selected_read='0' severity failure;
 access_at(x"C"); a<=x"E"; wait for 1 ns; assert selected_read='1' severity failure;
 access_at(x"E"); a<=x"1"; wait for 1 ns; assert selected_read='0' severity failure;
 rst<='1'; step; rst<='0';
 cfg<="010"; access_at(x"9"); assert motor='1' severity failure;
 access_at(x"8");
 for i in 1 to 7 loop step; assert motor='1' severity failure; end loop;
 step; assert motor='0' severity failure;
 cfg<="100"; access_at(x"9"); access_at(x"8"); assert motor='1' severity failure;
 access_at(x"A"); assert motor='1' severity failure;
 access_at(x"B"); assert motor='0' severity failure;
 access_at(x"9"); access_at(x"8"); access_at(x"A"); assert motor='0' severity failure;
 rst<='1'; step; rst<='0'; cfg<="010";
 host<=x"20"; access_at(x"D"); access_at(x"F"); assert mode_value=x"20" severity failure;
 access_at(x"9"); access_at(x"8"); assert motor='1' severity failure;
 host<=x"24"; a<=x"F"; access_s<='1'; wait for 1 ns;
 assert tx_write='1' report "countdown write not routed to data" severity failure;
 step; access_s<='0';
 assert mode_value=x"20" and motor='1' report "countdown changed mode" severity failure;
 step; assert motor='0' report "minimum accelerated timer failed" severity failure;
 access_at(x"F"); assert mode_value=x"24" report "mode write after expiry failed" severity failure;
 access_at(x"E"); access_at(x"9"); access_at(x"8"); assert motor='0' report "immediate motor shutdown failed" severity failure;
 report "REGRESSION_PASS" severity note; std.env.stop; wait;
 end process;
end;
