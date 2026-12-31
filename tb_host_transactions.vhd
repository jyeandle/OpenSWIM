library ieee;
use ieee.std_logic_1164.all;
entity tb_host_transactions is end;
architecture test of tb_host_transactions is
 signal clk : std_logic := '0';
 signal rst_n, dev : std_logic := '1';
 signal addr, completed : std_logic_vector(3 downto 0) := x"1";
 signal din, wd : std_logic_vector(7 downto 0) := x"A5";
 signal access_s, wr : std_logic;
 signal token_in, token_out : std_logic_vector(32 downto 0) := (others=>'0');
 signal count : natural := 0;
begin
 clk<=not clk after 5 ns;
 dut: entity work.swim_host_bus port map(clk,rst_n,dev,'0',addr,din,x"00",open,wd,open,access_s,wr,completed,'0',token_in,token_out);
 process(clk) begin
 if rising_edge(clk) and access_s='1' then
  if count=0 then assert completed=x"1" and wd=x"A5" and token_out(7 downto 0)=x"12" and wr='1' severity failure;
  elsif count=1 then assert completed=x"3" and wd=x"5A" and token_out(7 downto 0)=x"34" and wr='1' severity failure;
  else assert false report "Unexpected transaction" severity failure; end if;
  count<=count+1;
 end if;
 end process;
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 begin
 rst_n<='0'; step; rst_n<='1'; step;
 token_in(7 downto 0)<=x"12"; dev<='0'; step; dev<='1'; step;
 token_in(7 downto 0)<=x"34"; addr<=x"3"; din<=x"5A"; dev<='0'; step; dev<='1';
 for i in 1 to 8 loop step; end loop;
 assert count=2 severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
