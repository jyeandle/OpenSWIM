library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_phase_readback is end;
architecture test of tb_phase_readback is
 signal clk : std_logic := '0';
 signal reset, access_s, enter_ism : std_logic := '0';
 signal a : std_logic_vector(3 downto 0) := x"C";
 signal di : std_logic_vector(7 downto 0) := x"00";
 signal pins : std_logic_vector(3 downto 0) := "0000";
 type bytes is array(0 to 1) of std_logic_vector(7 downto 0);
 signal dout, phases : bytes;
begin
 clk <= not clk after 5 ns;
 variants: for k in 0 to 1 generate
 dut: entity work.swim_ism_registers generic map(EXPERIMENTAL_PHASE_READBACK=>k=1)
 port map(clk=>clk, reset=>reset, selected=>'1', access_strobe=>access_s,
 enter_ism=>enter_ism, address=>a, data_in=>di, data_out=>dout(k),
 rx_push=>'0', rx_mark=>'0', tx_pop=>'0', sense=>'0', rddata=>'0',
 crc_ok=>'0', write_error=>'0', rx_data=>x"00", external_errors=>x"00",
 tx_data=>open, tx_mark=>open, tx_valid=>open, crc_request=>open,
 fifo_init=>open, exit_ism=>open, mode=>open, setup=>open, phases=>phases(k),
 params=>open, iwm_config=>open, phase_in=>pins);
 end generate;
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 variable stored, expected : std_logic_vector(7 downto 0);
 begin
 reset<='1'; step; reset<='0'; enter_ism<='1'; step; enter_ism<='0';
 for d in 0 to 15 loop
 for v in 0 to 15 loop
 stored:=std_logic_vector(to_unsigned(d,4)) & std_logic_vector(to_unsigned(v,4));
 a<=x"4"; di<=stored; access_s<='1'; step; access_s<='0'; a<=x"C";
 for x in 0 to 15 loop
 pins<=std_logic_vector(to_unsigned(x,4)); wait for 1 ns;
 expected:=stored;
 for i in 0 to 3 loop
 if stored(i+4)='0' then expected(i):=pins(i); end if;
 end loop;
 assert dout(1)=expected report "experimental readback mismatch" severity failure;
 assert dout(0)=stored report "legacy readback changed" severity failure;
 assert phases(0)=stored and phases(1)=stored report "output latch changed" severity failure;
 end loop;
 end loop;
 end loop;
 reset<='1'; step; pins<="1010"; wait for 1 ns;
 assert dout(0)=x"F0" and dout(1)=x"F0" severity failure;
 assert phases(0)=x"F0" and phases(1)=x"F0" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
