library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_gcr_stream is end;
architecture test of tb_gcr_stream is
 type codes is array(0 to 63) of std_logic_vector(7 downto 0);
 constant code: codes := (x"96",x"97",x"9A",x"9B",x"9D",x"9E",x"9F",x"A6",x"A7",x"AB",x"AC",x"AD",x"AE",x"AF",x"B2",x"B3",x"B4",x"B5",x"B6",x"B7",x"B9",x"BA",x"BB",x"BC",x"BD",x"BE",x"BF",x"CB",x"CD",x"CE",x"CF",x"D3",x"D6",x"D7",x"D9",x"DA",x"DB",x"DC",x"DD",x"DE",x"DF",x"E5",x"E6",x"E7",x"E9",x"EA",x"EB",x"EC",x"ED",x"EE",x"EF",x"F2",x"F3",x"F4",x"F5",x"F6",x"F7",x"F9",x"FA",x"FB",x"FC",x"FD",x"FE",x"FF");
 signal clk: std_logic := '0';
 signal rst, active, tick, valid, pop, channel, err, push: std_logic := '0';
 signal data, received: std_logic_vector(7 downto 0) := x"00";
begin
 clk<=not clk after 5 ns;
 tx: entity work.swim_ism_gcr port map(clk,rst,active,'1',tick,'0',data,valid,pop,channel,err,open,open);
 rx: entity work.swim_ism_gcr port map(clk,rst,active,'0',tick,channel,x"00",'0',open,open,open,push,received);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure word(b: std_logic_vector(7 downto 0); first: boolean := false) is
 begin
 data<=b; valid<='1';
 for i in 7 downto 0 loop
 wait until rising_edge(clk);
 if i=7 then assert pop='1' report "missing GCR acceptance" severity failure;
 else assert pop='0' report "extra GCR acceptance" severity failure; end if;
 wait for 1 ns;
 assert channel=b(i) and err='0' report "GCR transmit mismatch" severity failure;
 if i=7 and not first then assert push='1' report "missing receive byte" severity failure;
 else assert push='0' report "unexpected receive boundary" severity failure; end if;
 end loop;
 end;
 procedure checked_word(b: std_logic_vector(7 downto 0)) is
 begin
 -- Check prior byte at first edge separately via the monitor below.
 word(b); 
 end;
 begin
 rst<='1'; step; rst<='0'; active<='1'; tick<='1';
 word(x"D5",true); checked_word(x"AA"); checked_word(x"AD");
 for i in 0 to 703 loop checked_word(code(i mod 64)); end loop;
 checked_word(x"DE"); checked_word(x"AA");
 valid<='0'; step;
 assert push='1' and received=x"AA" and err='1' report "final byte or underrun mismatch" severity failure;
 active<='0'; step; assert err='0' and push='0' severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 -- RX is one clock behind TX. Compare every received byte to the source stream.
 process
 variable n: natural := 0;
 variable expected: std_logic_vector(7 downto 0);
 begin
 wait until rising_edge(clk); wait for 1 ns;
 if push='1' then
 case n is
 when 0 => expected:=x"D5";
 when 1 => expected:=x"AA";
 when 2 => expected:=x"AD";
 when 707 => expected:=x"DE";
 when 708 => expected:=x"AA";
 when others => assert n>=3 and n<=706 severity failure; expected:=code((n-3) mod 64);
 end case;
 assert received=expected report "GCR receive data mismatch" severity failure;
 n:=n+1;
 end if;
 end process;
end;
