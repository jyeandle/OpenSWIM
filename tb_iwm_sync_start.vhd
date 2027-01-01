library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_sync_start is end;
architecture test of tb_iwm_sync_start is
 signal clk,rst,strobe,session,motor,tw : std_logic := '0';
 signal a : std_logic_vector(3 downto 0):=x"0";
 signal d : std_logic_vector(7 downto 0):=x"00";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_control port map(clk=>clk,reset=>rst,fclk_tick=>'1',active=>'1',access_strobe=>strobe,address=>a,host_data=>d,rx_data=>x"00",tx_handshake=>x"FF",sense=>'0',read_data=>open,mode_reg=>open,tx_data=>open,phases=>open,motor_enabled=>motor,drive1=>open,drive2=>open,mode_write=>open,tx_write=>tw,serial_write_mode=>session,serial_read=>open,strict_sync_start=>'1');
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure bus_access(ad:std_logic_vector(3 downto 0); v:std_logic_vector(7 downto 0):=x"00") is
 begin a<=ad; d<=v; strobe<='1'; step; strobe<='0'; step; end;
 begin
 rst<='1'; step; rst<='0'; step;
 bus_access(x"9"); assert motor='1' severity failure;
 bus_access(x"F"); assert session='0' report "00 to 10 started write" severity failure;
 bus_access(x"D"); assert session='0' report "10 to 11 started write" severity failure;
 bus_access(x"F"); assert session='0' report "11 to 11 started inactive write" severity failure;
 bus_access(x"E"); assert session='0' severity failure;
 bus_access(x"F"); assert session='1' report "01 to 11 failed to start" severity failure;
 bus_access(x"F"); assert session='1' severity failure;
 bus_access(x"C"); assert session='1' report "Q6 clear terminated session" severity failure;
 bus_access(x"D"); assert session='1' severity failure;
 bus_access(x"E"); assert session='0' report "Q7 clear failed to terminate" severity failure;
 rst<='1'; step; rst<='0'; step;
 bus_access(x"D"); bus_access(x"F",x"02"); bus_access(x"E"); bus_access(x"9");
 bus_access(x"C"); bus_access(x"F"); bus_access(x"D");
 assert session='1' report "async start incorrectly restricted" severity failure;
 bus_access(x"E"); assert session='0' severity failure;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
