library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_iwm_receive_timing is end;
architecture test of tb_iwm_receive_timing is
 constant cp : time := 1 sec/96000000;
 signal clk : std_logic := '0';
 signal done : std_logic_vector(7 downto 0) := (others=>'0');
begin
 clk<=not clk after cp/2;
 cases: for k in 0 to 7 generate
  function host return positive is
  begin if k<4 then return 15667200; else return 14318000; end if; end;
  function periods return positive is
  begin case k mod 4 is when 0=>return 56; when 1=>return 28; when 2=>return 64; when others=>return 32; end case; end;
  constant cycles : positive := positive(integer(96000000.0*real(periods)/real(host)));
  signal rst : std_logic := '1';
  signal en : std_logic := '0';
  signal pin : std_logic := '1';
  signal tick, bit_out, collision : std_logic;
 begin
  dut: entity work.swim_flux_recovery generic map(cycles,true) port map(clk,rst,en,pin,tick,bit_out,collision);
  process
   procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
   procedure cell(expected : std_logic) is
    variable n : natural := 0;
   begin
    loop
     step; n:=n+1;
     if expected='1' and n=cycles/2-3 then pin<='0'; end if;
     if expected='1' and n=cycles/2+1 then pin<='1'; end if;
     assert collision='0' report "unexpected collision" severity failure;
     exit when tick='1';
     assert n<=cycles+2 report "missing receive tick" severity failure;
    end loop;
    assert bit_out=expected report "incorrect recovered bit" severity failure;
    if expected='0' then assert n=cycles report "incorrect empty cell interval" severity failure;
    else assert abs(integer(n)-cycles)<=1 report "unexpected phase correction" severity failure; end if;
   end;
  begin
   step; rst<='0'; step; en<='1';
   for i in 1 to 8 loop cell('0'); cell('1'); cell('1'); cell('0'); end loop;
   en<='0'; step; assert tick='0' severity failure;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done=x"FF"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 1 ms; assert false report "timeout" severity failure; wait; end process;
end;
