library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_unlock_gating is end;
architecture test of tb_iwm_unlock_gating is
 signal clk,rst,strobe,mw,tw,motor,ism : std_logic := '0';
 signal a : std_logic_vector(3 downto 0):=x"0";
 signal d,wd : std_logic_vector(7 downto 0):=x"00";
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_iwm_control generic map(MOTOR_TICKS=>32)
 port map(clk=>clk,reset=>rst,fclk_tick=>'1',active=>not ism,access_strobe=>strobe,address=>a,host_data=>d,rx_data=>x"00",tx_handshake=>x"FF",sense=>'0',read_data=>open,mode_reg=>open,tx_data=>wd,phases=>open,motor_enabled=>motor,drive1=>open,drive2=>open,mode_write=>mw,tx_write=>tw,serial_write_mode=>open,serial_read=>open);
 unlock: entity work.swim_mode_switch port map(clk,rst,mw,wd(6),'0',ism);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure bus_access(ad:std_logic_vector(3 downto 0); v:std_logic_vector(7 downto 0):=x"00"; route:std_logic:='X') is
 begin a<=ad; d<=v; strobe<='1'; wait for 1 ns;
 if route='1' then assert mw='1' and tw='0' severity failure;
 elsif route='0' then assert mw='0' and tw='1' severity failure; end if;
 step; strobe<='0'; step; end;
 begin
 rst<='1'; step; rst<='0'; step;
 bus_access(x"9"); bus_access(x"8"); bus_access(x"D");
 bus_access(x"F",x"57",'0'); bus_access(x"F",x"17",'0');
 bus_access(x"F",x"57",'0'); bus_access(x"F",x"57",'0');
 assert ism='0' and motor='1' report "countdown unlock incorrectly accepted" severity failure;
 for i in 1 to 32 loop step; end loop;
 assert motor='0' severity failure;
 bus_access(x"F",x"57",'1'); assert ism='0' severity failure;
 bus_access(x"F",x"17",'1'); assert ism='0' severity failure;
 bus_access(x"F",x"57",'1'); assert ism='0' severity failure;
 bus_access(x"F",x"57",'1'); assert ism='1' report "valid unlock failed" severity failure;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
