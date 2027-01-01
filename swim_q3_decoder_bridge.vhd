library ieee;
use ieee.std_logic_1164.all;
-- Experimental bridge; does not replace production host strobes.
entity swim_q3_decoder_bridge is
 port(clk,reset_n,q3,dev_n,ism_selected,q3_enable : in std_logic;
      address : in std_logic_vector(3 downto 0);
      host_data : in std_logic_vector(7 downto 0);
      complete,fault : out std_logic;
      result_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_q3_decoder_bridge is
 signal b,e,w,m : std_logic;
 signal fallback : std_logic_vector(7 downto 0);
begin
 decoder: entity work.swim_host_bus
 port map(clk=>clk,reset_n=>reset_n,dev_n=>dev_n,
 ism_selected=>ism_selected,address=>address,data_in=>host_data,
 read_data=>(others=>'0'),data_out=>open,write_data=>open,
 data_oe=>open,access_strobe=>open,write_strobe=>open,access_address=>open,
 q3_capture_enable=>q3_enable,decoder_begin=>b,decoder_end=>e,
 decoder_write=>w,decoder_q3_mode=>m,decoder_fallback=>fallback);
 candidate: entity work.swim_q3_host_prototype
 generic map(GUARD_CYCLES=>1,DIRECT_DELIVERY=>true)
 port map(clk=>clk,reset_n=>reset_n,q3=>q3,dev_n=>dev_n,
 host_data=>host_data,begin_access=>b,end_access=>e,
 synchronous_mode=>m and w,fallback_data=>fallback,
 complete=>complete,fault=>fault,result_data=>result_data);
end;
