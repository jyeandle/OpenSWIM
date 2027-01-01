library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_iwm_async_clear is end;
architecture test of tb_iwm_async_clear is
 constant cp : time := 1 sec/96000000;
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after cp/2;
 platforms: for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp : time := 1 sec/host;
 signal fclk,reset_n : std_logic := '0';
 signal dev_n,pin : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := x"0";
 signal di,dout : std_logic_vector(7 downto 0) := x"00";
 signal oe,motor : std_logic;
begin
 fclk<=not fclk after hp/2;
 dut: entity work.swim_top generic map(FCLK_HZ=>host,EXPERIMENTAL_ASYNC_CLEAR=>true,EXPERIMENTAL_D7_CAPTURE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>pin,sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>open,wrdata=>open,ism_mode=>open,motor_state=>motor,q3_in=>'0');
 process
 procedure access_bus(ad,data: std_logic_vector) is
 begin a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns; end;
 variable cell, read_release, elapsed : time;
 constant pattern : std_logic_vector(7 downto 0):=x"D5";
 begin
 for timing in 0 to 3 loop
 case timing is when 0=>cell:=56*hp; when 1=>cell:=28*hp; when 2=>cell:=64*hp; when others=>cell:=32*hp; end case;
 for mode in 2 to 3 loop
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(timing*8+mode,8)));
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
 read_release:=now; dev_n<='1'; wait for 150 ns;
 -- The qualified read just completed; the delayed clear must not
 -- be immediate. Repeated polling must not restart the same timer.
 dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"D5" report "asynchronous clear occurred prematurely" severity failure;
 dev_n<='1'; wait for 150 ns;
 dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"D5" report "asynchronous clear before 14 FCLK interval" severity failure;
 dev_n<='1'; wait for 150 ns;
 -- Measure first invalid fresh poll relative to qualified read release.
 loop
  dev_n<='0'; wait for 100 ns;
  elapsed:=now-read_release;
  assert oe='1' report "asynchronous poll not driven" severity failure;
  if dout(7)='0' then
   assert elapsed>=12*hp report "asynchronous clear too early" severity failure;
   report "ASYNC_CLEAR_EXPIRY platform=" & integer'image(k) & " timing=" & integer'image(timing) & " mode=" & integer'image(mode) & " elapsed=" & time'image(elapsed) severity note;
   dev_n<='1'; wait for 150 ns; exit;
  end if;
  assert elapsed<=16*hp+250 ns report "asynchronous clear too late or restarted by polling" severity failure;
  dev_n<='1'; wait for 150 ns;
 end loop;
 end loop;
 end loop;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; std.env.finish; wait; end process;
 process begin wait for 2 ms; assert false report "timeout" severity failure; wait; end process;
end;
