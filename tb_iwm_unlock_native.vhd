library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_unlock_native is end;
architecture test of tb_iwm_unlock_native is
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms: for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/host;
 function qhalf return time is begin if k=0 then return 4*hp; else return 250 ns; end if; end;
 signal wr,wp:std_logic;
 signal fclk,q3,reset_n,ism:std_logic:='0';
 signal dev_n:std_logic:='1';
 signal a:std_logic_vector(3 downto 0):=x"0";
 signal d:std_logic_vector(7 downto 0):=x"00";
 begin
 fclk<=not fclk after hp/2;
 q3<=not q3 after qhalf;
 dut: entity work.swim_top generic map(FCLK_HZ=>host,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true,ALLOW_WRITE=>true,IWM_MOTOR_TICKS=>256)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>d,host_data_out=>open,host_data_oe=>open,rddata_n=>'1',sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>wr,wrdata=>wp,ism_mode=>ism,q3_in=>q3);
 process
 procedure bus_access(ad:std_logic_vector(3 downto 0); v:std_logic_vector(7 downto 0); offset:time) is
 begin wait until falling_edge(q3); wait for offset; a<=ad; d<=v; wait for 30 ns; dev_n<='0'; wait for 2*qhalf+30 ns; dev_n<='1'; wait for 150 ns; end;
 begin
 for phase in 0 to 7 loop
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 bus_access(x"9",x"00",phase*qhalf/4); bus_access(x"8",x"00",phase*qhalf/4); bus_access(x"D",x"00",phase*qhalf/4);
 bus_access(x"F",x"57",phase*qhalf/4); bus_access(x"F",x"17",phase*qhalf/4); bus_access(x"F",x"57",phase*qhalf/4); bus_access(x"F",x"57",phase*qhalf/4);
 assert ism='0' report "native countdown unlock accepted" severity failure;
 wait for 256*hp+1 us;
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"17",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='1' report "native unlock failed" severity failure;
 end loop;
 -- Direct transition after a real asynchronous write and motor expiry.
 for phase in 0 to 7 loop
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 bus_access(x"D",x"00",phase*qhalf/4); bus_access(x"F",x"1B",phase*qhalf/4);
 bus_access(x"E",x"00",phase*qhalf/4); bus_access(x"9",x"00",phase*qhalf/4);
 bus_access(x"D",x"00",phase*qhalf/4); bus_access(x"F",x"FF",phase*qhalf/4);
 assert wr='1' and ism='0' report "IWM write not active" severity failure;
 bus_access(x"E",x"00",phase*qhalf/4); bus_access(x"8",x"00",phase*qhalf/4);
 wait for 256*hp+1 us;
 assert wr='0' and wp='0' severity failure;
 bus_access(x"D",x"00",phase*qhalf/4);
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"17",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='0' severity failure;
 bus_access(x"F",x"57",phase*qhalf/4); assert ism='1' severity failure;
 for n in 1 to 1000 loop
 wait until rising_edge(clk);
 assert wr='0' and wp='0' report "residual IWM write after direct ISM entry" severity failure;
 end loop;
 end loop;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
