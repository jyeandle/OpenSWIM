library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_marginal_counter is end;
architecture test of tb_marginal_counter is
 signal clk : std_logic := '0';
 signal rst,en,ev,marg,err : std_logic := '0';
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_marginal_counter port map(clk,rst,en,ev,marg,err);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable code,kind,run : natural;
 variable expected : std_logic;
 begin
 -- Exhaust all six-event sequences over idle, normal, marginal,
 -- reset and disable (5**6 sequences).
 for seq in 0 to 15624 loop
  rst<='1'; step; rst<='0'; en<='1'; run:=0; code:=seq;
  for i in 1 to 6 loop
   kind:=code mod 5; code:=code/5;
   rst<='0'; en<='1'; ev<='0'; marg<='0'; expected:='0';
   case kind is
    when 0 => null;
    when 1 => ev<='1'; run:=0;
    when 2 => ev<='1'; marg<='1';
      if run=2 then expected:='1'; end if;
      if run<3 then run:=run+1; end if;
    when 3 => rst<='1'; ev<='1'; marg<='1'; run:=0;
    when others => en<='0'; ev<='1'; marg<='1'; run:=0;
   end case;
   step;
   assert err=expected report "marginal sequence " & integer'image(seq) & " event " & integer'image(i) severity failure;
  end loop;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
