library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_correction_registers is end;
architecture test of tb_correction_registers is
 signal clk,rst,enter,st,push:std_logic:='0';
 signal a:std_logic_vector(3 downto 0):=x"0";
 signal di,dout,rx:std_logic_vector(7 downto 0):=x"00";
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_ism_registers port map(clk=>clk,reset=>rst,selected=>'1',access_strobe=>st,enter_ism=>enter,address=>a,data_in=>di,data_out=>dout,rx_push=>push,rx_mark=>'0',tx_pop=>'0',sense=>'0',rddata=>'1',crc_ok=>'1',write_error=>'0',rx_data=>rx,external_errors=>x"00",tx_data=>open,tx_mark=>open,tx_valid=>open,crc_request=>open,fifo_init=>open,exit_ism=>open,mode=>open,setup=>open,phases=>open,params=>open,iwm_config=>open,correction_read_enable=>'1',correction_even=>x"C1",correction_odd=>x"80");
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure access_reg(ad:std_logic_vector(3 downto 0); v:std_logic_vector(7 downto 0)) is
 begin a<=ad; di<=v; st<='1'; tick; st<='0'; tick; end;
 procedure read_reg(ad:std_logic_vector(3 downto 0); expected:std_logic_vector(7 downto 0)) is
 begin a<=ad; wait for 1 ns; assert dout=expected report "unexpected correction/FIFO read" severity failure; st<='1'; tick; st<='0'; tick; end;
 begin
 rst<='1'; tick; rst<='0'; enter<='1'; tick; enter<='0'; tick;
 access_reg(x"7",x"08");
 rx<=x"A5"; push<='1'; tick; rx<=x"96"; tick; push<='0'; tick;
 read_reg(x"8",x"A5");
 access_reg(x"6",x"08");
 read_reg(x"8",x"C1"); read_reg(x"8",x"80"); read_reg(x"8",x"C1");
 read_reg(x"9",x"96");
 a<=x"F"; wait for 1 ns; assert dout(7)='0' report "FIFO not empty" severity failure;
 access_reg(x"7",x"08"); access_reg(x"6",x"08");
 read_reg(x"8",x"C1");
 a<=x"A"; wait for 1 ns; assert dout=x"00" report "correction read raised FIFO error" severity failure;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
