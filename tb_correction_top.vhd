library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_correction_top is end;
architecture test of tb_correction_top is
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
 dut:entity work.swim_top generic map(FCLK_HZ=>host,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true,EXPERIMENTAL_CORRECTION=>true)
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
 access_bus(x"3",x"30"); access_bus(x"3",x"40"); access_bus(x"3",x"00"); access_bus(x"3",x"0C");
 for i in 4 to 15 loop access_bus(x"3",x"00"); end loop;
 access_bus(x"5",x"10"); access_bus(x"7",x"08");
 for i in 1 to 10 loop word(x"AAAA"); end loop;
 word(x"4489"); wait for 2 us;
 access_bus(x"6",x"08");
 if k=0 then expected:=x"FA"; else expected:=x"E5"; end if;
 for i in 0 to 3 loop
 a<=x"8"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=expected report "host correction mismatch: " & to_hstring(dout) severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 -- Repeat acquisition after reset with a non-mark termination.
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 assert ism='1' severity failure;
 access_bus(x"6",x"00");
 access_bus(x"3",x"30"); access_bus(x"3",x"40"); access_bus(x"3",x"00"); access_bus(x"3",x"0C");
 for i in 4 to 15 loop access_bus(x"3",x"00"); end loop;
 access_bus(x"5",x"10"); access_bus(x"7",x"08");
 for i in 1 to 10 loop word(x"AAAA"); end loop;
 word(x"A492"); wait for 60 us;
 access_bus(x"6",x"08");
 for i in 0 to 3 loop
 a<=x"8"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
 assert oe='1' and dout=x"00" report "unqualified flux produced correction" severity failure;
 dev_n<='1'; wait for 150 ns;
 end loop;
 -- Alternate transition offsets while preserving nominal 1 us channel cells.
 reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
 access_bus(x"D",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"00"); access_bus(x"F",x"40"); access_bus(x"F",x"40");
 access_bus(x"6",x"00");
 access_bus(x"3",x"30"); access_bus(x"3",x"40"); access_bus(x"3",x"00"); access_bus(x"3",x"0C");
 for i in 4 to 15 loop access_bus(x"3",x"00"); end loop;
 access_bus(x"5",x"10"); access_bus(x"7",x"08");
 for i in 0 to 79 loop
  if i mod 2=0 then wait for 400 ns; else wait for 500 ns; end if;
  rd<='0'; wait for 100 ns; rd<='1';
  if i mod 2=0 then wait for 1500 ns; else wait for 1400 ns; end if;
 end loop;
 word(x"4489"); wait for 2 us; access_bus(x"6",x"08");
 for i in 0 to 3 loop
  a<=x"8"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
  assert oe='1' severity failure;
  case i is
   when 0 => first_byte:=dout;
   when 1 => second_byte:=dout; assert first_byte/=second_byte report "asymmetric corrections identical" severity failure;
   when 2 => assert dout=first_byte severity failure;
   when others => assert dout=second_byte severity failure;
  end case;
  dev_n<='1'; wait for 150 ns;
 end loop;
 if k=0 then
  assert first_byte=x"07" and second_byte=x"ED" report "Mac asymmetric correction mismatch" severity failure;
 else
  assert first_byte=x"F1" and second_byte=x"D9" report "Apple II asymmetric correction mismatch" severity failure;
 end if;
 report "asymmetric correction platform " & integer'image(k) & ": " & to_hstring(first_byte) & "/" & to_hstring(second_byte);
 done(k)<='1'; wait;
 end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
