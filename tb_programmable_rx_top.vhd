library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_programmable_rx_top is end;
architecture test of tb_programmable_rx_top is
 signal clk:std_logic:='0';
 signal done:std_logic_vector(1 downto 0):="00";
begin
 clk<=not clk after (1 sec/96000000)/2;
 platforms:for k in 0 to 1 generate
 function host return positive is begin if k=0 then return 15667200; else return 14318000; end if; end;
 constant hp:time:=1 sec/host;
 signal fclk,reset_n,oe,ism:std_logic:='0';
 signal rd,dev_n:std_logic:='1';
 signal a:std_logic_vector(3 downto 0):=x"0";
 signal di,dout:std_logic_vector(7 downto 0):=x"00";
 begin
 fclk<=not fclk after hp/2;
 dut:entity work.swim_top generic map(FCLK_HZ=>host,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true,EXPERIMENTAL_CORRECTION=>true,EXPERIMENTAL_PROGRAMMABLE_RX=>true)
 port map(clk,reset_n,fclk,dev_n,a,di,dout,oe,rd,'0',open,open,open,open,open,open,ism,open,open,"0000",open,open,open,open,open,'0');
 process
 procedure access_bus(ad:std_logic_vector(3 downto 0); data:std_logic_vector(7 downto 0)) is begin
 a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns;
 end;
 procedure cell(b:std_logic) is begin
 wait for 450 ns; if b='1' then rd<='0'; end if;
 wait for 100 ns; rd<='1'; wait for 450 ns;
 end;
 procedure word(w:std_logic_vector(15 downto 0)) is begin
 for i in 15 downto 0 loop cell(w(i)); end loop;
 end;
 variable expected:std_logic_vector(7 downto 0);
 variable first_byte,second_byte:std_logic_vector(7 downto 0);
 begin
 wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' report "ISM entry" severity failure;
 access_bus(x"6",x"00");
 for i in 0 to 15 loop
 case i is
 when 0=>access_bus(x"3",x"18");
 when 1=>access_bus(x"3",x"40");
 when 2|3|8|9=>access_bus(x"3",x"2E");
 when 4|5|10|11=>access_bus(x"3",x"18");
 when 6=>access_bus(x"3",x"1B");
 when others=>access_bus(x"3",x"00");
 end case;
 end loop;
 access_bus(x"5",x"10"); access_bus(x"7",x"08");
 for i in 1 to 10 loop word(x"AAAA"); end loop;
 word(x"4489"); word(x"AAAA"); word(x"AAAA"); wait for 2 us;
 access_bus(x"6",x"08");
 if k=0 then expected:=x"FA"; else expected:=x"E5"; end if;
 for i in 0 to 3 loop
 a<=x"8"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=expected report "host correction mismatch: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 -- Start a fresh receive session, clear any earlier latched error.
 access_bus(x"5",x"00"); access_bus(x"7",x"08");
 access_bus(x"A",x"00");
 -- Three falling edges: first measured interval is far below SS minimum.
 rd<='0'; wait for 100 ns; rd<='1'; wait for 100 ns;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 100 ns;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 200 ns;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='1' report "receive error handshake missing" severity failure;
 dev_n<='1'; wait for 150 ns;
 -- A subsequent wide interval must not replace the first narrow error.
 wait for 20 us; rd<='0'; wait for 100 ns; rd<='1'; wait for 2 us;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 200 ns;
 a<=x"A"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"10" report "first receive error mismatch: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='0' report "receive error handshake did not clear" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"08");
 -- Flux while ACTION is clear must not latch a receive interval error.
 rd<='0'; wait for 100 ns; rd<='1'; wait for 100 ns;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 100 ns;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 200 ns;
 a<=x"A"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"00" report "inactive receive error: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 -- Independent wide error after restarting ACTION.
 access_bus(x"7",x"08"); access_bus(x"A",x"00");
 rd<='0'; wait for 100 ns; rd<='1'; wait for 20 us;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 2 us;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 200 ns;
 a<=x"A"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"20" report "wide receive error mismatch: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='0' report "wide error did not clear" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"08");
 -- Missing-transition timeout: no second falling edge is supplied.
 access_bus(x"7",x"08"); access_bus(x"A",x"00");
 wait for 20 us;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='0' report "timeout armed before first flux" severity failure;
 dev_n<='1'; wait for 150 ns;
 rd<='0'; wait for 100 ns; rd<='1'; wait for 20 us;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='1' report "missing flux timeout handshake" severity failure;
 dev_n<='1'; wait for 150 ns;
 a<=x"A"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"20" report "missing flux timeout error: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 wait for 20 us;
 a<=x"F"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout(5)='0' report "timeout relatched during silence" severity failure;
 dev_n<='1'; wait for 150 ns;
 access_bus(x"6",x"08");
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
