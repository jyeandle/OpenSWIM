library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_iwm_msb_mode is end;
architecture test of tb_iwm_msb_mode is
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
 signal last_low_change : time := 0 ns;
 signal last_d7_lead : time := 0 ns;
 signal d7_edges : natural := 0;
begin
 fclk<=not fclk after hp/2;
 dut: entity work.swim_top generic map(FCLK_HZ=>host,EXPERIMENTAL_D7_CAPTURE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true)
 port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>pin,sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>open,wrdata=>open,ism_mode=>open,motor_state=>motor,q3_in=>'0');
 process(dout)
 begin
  if dout(6 downto 0)'event then last_low_change<=now; end if;
  if dout(7)'event and dout(7)='1' and oe='1' and a=x"0" then
   if dout(6 downto 0)'event then last_d7_lead<=0 ns;
   else last_d7_lead<=now-last_low_change; end if;
   d7_edges<=d7_edges+1;
  end if;
 end process;
 process
 procedure access_bus(ad,data: std_logic_vector) is
 begin a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns; end;
 variable cell : time;
 variable edges_before : natural;
 constant pattern : std_logic_vector(7 downto 0):=x"D5";
 begin
 for timing in 0 to 3 loop
 case timing is when 0=>cell:=56*hp; when 1=>cell:=28*hp; when 2=>cell:=64*hp; when others=>cell:=32*hp; end case;
 for mode in 0 to 3 loop
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(timing*8+mode,8)));
 access_bus(x"E",x"00"); access_bus(x"C",x"00");
 a<=x"9"; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1';
 wait until motor='1' for 1 us; assert motor='1' severity failure;
 a<=x"0"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(7)='0' report "initial MSB not clear" severity failure;
 edges_before:=d7_edges;
 for b in 7 downto 0 loop
 wait for cell/2; if pattern(b)='1' then pin<='0'; end if;
 wait for 100 ns; pin<='1'; wait for cell/2-100 ns;
 end loop;
 wait for 500 ns;
 if mode mod 2=1 then
 assert dout=x"55" report "MSB latch mode did not hold zero" severity failure;
 else
 assert dout=x"D5" report "MSB changed incorrectly with latch disabled" severity failure;
 assert d7_edges>edges_before report "missing transparent D7 transition" severity failure;
 assert last_d7_lead>=50 ns report "D7 lower-bit precedence below 50 ns" severity failure;
 report "D7_PRECEDENCE platform=" & integer'image(k) & " timing=" & integer'image(timing) & " mode=" & integer'image(mode) & " lead=" & time'image(last_d7_lead);
 end if;
 dev_n<='1'; wait for 150 ns;
 dev_n<='0'; wait for 100 ns;
 assert dout=x"D5" report "read begun before ready consumed new byte" severity failure;
 dev_n<='1'; wait for 150 ns;
 -- A valid read must consume the generation; a subsequent poll must not repeat it.
 dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(7)='0' report "valid read failed to acknowledge received byte: platform=" & integer'image(k) & " timing=" & integer'image(timing) & " mode=" & integer'image(mode) severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 end loop;
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; std.env.finish; wait; end process;
 process begin wait for 2 ms; assert false report "timeout" severity failure; wait; end process;
end;
