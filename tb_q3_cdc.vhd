library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_q3_cdc is
 generic(EARLY_DELIVERY : boolean := false; DIRECT_DELIVERY : boolean := false);
end;
architecture test of tb_q3_cdc is
 constant T : time := 10416666 fs;
 signal clk,q3,rst,dev : std_logic := '0';
 signal din,payload,dout,expected : std_logic_vector(7 downto 0) := x"00";
 signal sel,toggle,valid,outsel,expected_sel : std_logic := '0';
 signal count : natural := 0;
begin
 clk<=not clk after T/2;
 src: entity work.swim_q3_edge_capture port map(q3,rst,dev,din,payload,sel,toggle);
 dst: entity work.swim_q3_cdc generic map(EARLY_DELIVERY, DIRECT_DELIVERY) port map(clk,rst,toggle,sel,payload,valid,outsel,dout);
 process(clk)
 variable previous : std_logic := '0';
 begin
 if rising_edge(clk) then
 if rst='0' then previous:='0';
 else
 assert not (previous='1' and valid='1') report "CDC valid wider than one cycle" severity failure;
 if valid='1' then
 assert dout=expected and outsel=expected_sel report "CDC payload mismatch" severity failure;
 count<=count+1;
 end if;
 previous:=valid;
 end if;
 end if;
 end process;
 process
 variable before : natural;
 begin
 wait for 3*T; rst<='1'; wait for 3*T;
 for phase in 0 to 15 loop
 for mode in 0 to 1 loop
 before:=count;
 expected<=std_logic_vector(to_unsigned(phase*2+mode,8));
 din<=std_logic_vector(to_unsigned(phase*2+mode,8));
 if mode=0 then dev<='0'; expected_sel<='1'; else dev<='1'; expected_sel<='0'; end if;
 wait for 40 ns; wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 q3<='1'; wait for 20 ns; din<=x"FF";
 wait for 260 ns;
 assert count=before+1 report "CDC event missing or duplicated" severity failure;
 q3<='0'; wait for 200 ns;
 end loop;
 end loop;
 before:=count; rst<='0'; wait for 3*T; rst<='1'; wait for 8*T;
 assert count=before report "CDC reset fabricated event" severity failure;
 -- Abort a source event before the destination synchronizer can deliver it.
 for phase in 0 to 15 loop
 before:=count;
 q3<='0'; wait for 200 ns;
 wait until rising_edge(clk); wait for T*(2*phase+1)/32;
 q3<='1'; wait for 1 ns; rst<='0';
 wait for 3*T; rst<='1'; wait for 8*T;
 assert count=before report "aborted CDC event escaped reset" severity failure;
 q3<='0'; wait for 200 ns;
 expected<=x"C3"; expected_sel<='1'; din<=x"C3"; dev<='0';
 wait for 40 ns; q3<='1'; wait for 280 ns;
 assert count=before+1 report "CDC failed to recover after reset" severity failure;
 end loop;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
