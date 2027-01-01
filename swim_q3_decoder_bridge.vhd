library ieee;
use ieee.std_logic_1164.all;
-- Experimental bridge; does not replace production host strobes.
entity swim_q3_decoder_bridge is
 port(clk,reset_n,q3,dev_n,ism_selected,q3_enable : in std_logic;
      address : in std_logic_vector(3 downto 0);
      host_data : in std_logic_vector(7 downto 0);
      complete,fault : out std_logic;
      result_data : out std_logic_vector(7 downto 0);
      rx_token : in std_logic_vector(32 downto 0) := (others=>'0');
      result_address : out std_logic_vector(3 downto 0) := (others=>'0');
      result_token : out std_logic_vector(32 downto 0) := (others=>'0');
      result_write : out std_logic := '0');
end;
architecture rtl of swim_q3_decoder_bridge is
 signal b,e,w,m : std_logic;
 signal decoded_address : std_logic_vector(3 downto 0);
 signal decoded_token : std_logic_vector(32 downto 0);
 signal address_q : std_logic_vector(3 downto 0) := (others=>'0');
 signal token_q : std_logic_vector(32 downto 0) := (others=>'0');
 signal write_q, busy, done_i, fault_i : std_logic := '0';
 signal fallback : std_logic_vector(7 downto 0);
begin
 complete<=done_i; fault<=fault_i;
 result_address<=address_q; result_token<=token_q; result_write<=write_q;
 process(clk,reset_n) begin
 if reset_n='0' then
 address_q<=(others=>'0'); token_q<=(others=>'0'); write_q<='0'; busy<='0';
 elsif rising_edge(clk) then
 if done_i='1' or fault_i='1' then busy<='0'; end if;
 if b='1' and (busy='0' or done_i='1' or fault_i='1') then
 address_q<=decoded_address; token_q<=decoded_token; write_q<=w; busy<='1';
 end if;
 end if;
 end process;
 decoder: entity work.swim_host_bus
 port map(clk=>clk,reset_n=>reset_n,dev_n=>dev_n,
 ism_selected=>ism_selected,address=>address,data_in=>host_data,
 read_data=>(others=>'0'),data_out=>open,write_data=>open,
 data_oe=>open,access_strobe=>open,write_strobe=>open,access_address=>open,
 q3_capture_enable=>q3_enable,decoder_begin=>b,decoder_end=>e,
 decoder_write=>w,decoder_q3_mode=>m,decoder_fallback=>fallback,rx_token=>rx_token,
 decoder_address=>decoded_address,decoder_token=>decoded_token);
 candidate: entity work.swim_q3_host_prototype
 generic map(GUARD_CYCLES=>1,DIRECT_DELIVERY=>true)
 port map(clk=>clk,reset_n=>reset_n,q3=>q3,dev_n=>dev_n,
 host_data=>host_data,begin_access=>b,end_access=>e,
 synchronous_mode=>m and w,fallback_data=>fallback,
 complete=>done_i,fault=>fault_i,result_data=>result_data);
end;
