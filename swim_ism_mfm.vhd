library ieee;
use ieee.std_logic_1164.all;
entity swim_ism_mfm is
 generic(SESSION_CRC_RESET : boolean := false);
 port(clk, reset, init, active, writing, bit_tick, channel_in : in std_logic;
 tx_data : in std_logic_vector(7 downto 0);
 tx_valid, tx_mark, crc_request : in std_logic;
 tx_pop, channel_out, write_error, crc_ok, rx_push, rx_mark : out std_logic;
 rx_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_ism_mfm is
 signal rv, rm, previous_data, pending : std_logic := '0';
 signal rd, enc_data, crc_data : std_logic_vector(7 downto 0);
 signal crc, saved, raw, sh : std_logic_vector(15 downto 0) := (others=>'0');
 signal enc_mark, last_data, crc_valid, take_fifo, take_crc : std_logic;
 signal left_bits : natural range 0 to 15 := 0;
 signal crc_stage : natural range 0 to 1 := 0;
 signal rst, rx_enable : std_logic;
 signal crc_reset : std_logic;
begin
 crc_reset <= rst or not active when SESSION_CRC_RESET else rst;
 rst<=reset or init; rx_enable<=active and not writing;
 u_rx: entity work.swim_mfm_rx port map(clk,rst,rx_enable,bit_tick,channel_in,rd,rv,rm);
 rx_data<=rd; rx_push<=rv and rx_enable; rx_mark<=rm;
 take_fifo<='1' when rst='0' and active='1' and writing='1' and bit_tick='1' and left_bits=0 and crc_stage=0 and tx_valid='1' else '0';
 take_crc<='1' when rst='0' and active='1' and writing='1' and bit_tick='1' and left_bits=0 and (crc_stage=1 or (pending='1' and tx_valid='0')) else '0';
 enc_data<=saved(7 downto 0) when crc_stage=1 else crc(15 downto 8) when take_crc='1' else tx_data;
 enc_mark<=tx_mark when take_fifo='1' else '0';
 u_enc: entity work.swim_mfm_encoder port map(enc_data,previous_data,enc_mark,raw,last_data);
 crc_data<=tx_data when writing='1' else rd;
 crc_valid<=take_fifo when writing='1' else rv and rx_enable;
 u_crc: entity work.swim_crc port map(clk,crc_reset,'0',crc_valid,x"FFFF",crc_data,crc);
 crc_ok<='1' when crc=x"0000" else '0'; tx_pop<=take_fifo and not rst;
 process(clk) begin
 if rising_edge(clk) then
 write_error<='0'; channel_out<='0';
 if rst='1' or active='0' or writing='0' then
 left_bits<=0; previous_data<='0'; pending<='0'; crc_stage<=0; sh<=(others=>'0');
 else
 if crc_request='1' then pending<='1'; end if;
 if bit_tick='1' then
 if left_bits>0 then channel_out<=sh(15); sh<=sh(14 downto 0)&'0'; left_bits<=left_bits-1;
 elsif take_fifo='1' or take_crc='1' then
 channel_out<=raw(15); sh<=raw(14 downto 0)&'0'; left_bits<=15; previous_data<=last_data;
 if take_crc='1' then
 if crc_stage=0 then saved<=crc; crc_stage<=1; pending<=crc_request; else crc_stage<=0; end if;
 end if;
 else write_error<='1'; end if;
 end if;
 end if;
 end if;
 end process;
end;
