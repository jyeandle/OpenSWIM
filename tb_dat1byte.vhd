library ieee;
use ieee.std_logic_1164.all;
entity tb_dat1byte is end;
architecture test of tb_dat1byte is
 signal clk : std_logic := '0';
 signal reset, selected, access_s, enter_ism, push, pop : std_logic := '0';
 signal a : std_logic_vector(3 downto 0) := x"F";
 signal di, dout : std_logic_vector(7 downto 0) := x"00";
 signal dat : std_logic;
begin
 clk <= not clk after 5 ns;
 dut: entity work.swim_ism_registers port map(
 clk=>clk, reset=>reset, selected=>selected, access_strobe=>access_s,
 enter_ism=>enter_ism, address=>a, data_in=>di, data_out=>dout,
 rx_push=>push, rx_mark=>'0', tx_pop=>pop, sense=>'0', rddata=>'0',
 crc_ok=>'0', write_error=>'0', rx_data=>x"55", external_errors=>x"00",
 tx_data=>open, tx_mark=>open, tx_valid=>open, crc_request=>open,
 fifo_init=>open, exit_ism=>open, mode=>open, setup=>open, phases=>open,
 params=>open, iwm_config=>open, dat1byte=>dat);
 process
 procedure step is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure bus_access(ad:std_logic_vector(3 downto 0); d:std_logic_vector(7 downto 0)) is
 begin a<=ad; di<=d; access_s<='1'; step; access_s<='0'; a<=x"F"; wait for 1 ns; end;
 procedure check(expected:std_logic) is begin
 wait for 1 ns; assert dat=expected report "DAT1BYTE mismatch" severity failure;
 if selected='1' and reset='0' then assert dat=dout(7) report "handshake mismatch" severity failure; end if;
 end;
 begin
 reset<='1'; step; check('0'); reset<='0'; check('0');
 selected<='1'; enter_ism<='1'; step; enter_ism<='0'; check('0');
 bus_access(x"7",x"08"); check('0');
 push<='1'; step; check('1'); step; push<='0'; check('1');
 bus_access(x"8",x"00"); check('1'); bus_access(x"8",x"00"); check('0');
 bus_access(x"7",x"10"); check('1');
 bus_access(x"0",x"AA"); check('1'); bus_access(x"0",x"55"); check('0');
 pop<='1'; step; check('1'); step; pop<='0'; check('1');
 selected<='0'; check('0'); selected<='1'; check('1');
 reset<='1'; check('0'); step; check('0');
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
end;
