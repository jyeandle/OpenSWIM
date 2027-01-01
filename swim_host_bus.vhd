library ieee;
use ieee.std_logic_1164.all;
-- Provisional oversampled /DEV interface; optional sampled Q3 rising edge.
entity swim_host_bus is
 port(clk, reset_n, dev_n, ism_selected : in std_logic;
      address : in std_logic_vector(3 downto 0);
      data_in, read_data : in std_logic_vector(7 downto 0);
      data_out, write_data : out std_logic_vector(7 downto 0);
      data_oe, access_strobe, write_strobe : out std_logic;
      access_address : out std_logic_vector(3 downto 0);
      capture_d7 : in std_logic := '0';
      rx_token : in std_logic_vector(32 downto 0) := (others=>'0');
      completed_token : out std_logic_vector(32 downto 0) := (others=>'0');
      q3_in : in std_logic := '0'; q3_enable : in std_logic := '0');
end;
architecture rtl of swim_host_bus is
 -- Half-cycle input snapshot; candidate pending physical timing qualification.
 signal half_dev, half_q3 : std_logic := '1';
 signal half_data : std_logic_vector(7 downto 0) := (others=>'0');
 signal d1,d2,prev : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := (others=>'0');
 signal a1,a2 : std_logic_vector(3 downto 0) := (others=>'0');
 signal w1,w2 : std_logic := '0';
 signal iwm_q3 : std_logic := '0';
 signal iwm_q3_end1,iwm_q3_end2 : std_logic := '0';
 signal sample1,sample2 : std_logic_vector(7 downto 0) := (others=>'0');
 signal token1, token2, token_active : std_logic_vector(32 downto 0) := (others=>'0');
 signal q3_prev,q3_valid : std_logic := '0';
 signal q3_end_valid1,q3_end_valid2 : std_logic := '0';
 signal q3_end_byte1,q3_end_byte2 : std_logic_vector(7 downto 0) := (others=>'0');
 signal q3_byte : std_logic_vector(7 downto 0) := (others=>'0');
 signal wr : std_logic := '0';
 signal sampled : std_logic_vector(7 downto 0) := (others=>'0');
 signal held_d7, captured : std_logic := '0';
begin
 data_out <= held_d7 & read_data(6 downto 0) when captured='1' and dev_n='0' else read_data;
 data_oe <= '1' when reset_n='1' and dev_n='0' and
 ((ism_selected='1' and address(3)='1') or
 (ism_selected='0' and address(0)='0')) else '0';
 process(clk,reset_n)
 begin
  if reset_n='0' then half_dev<='1'; half_q3<='0'; half_data<=(others=>'0');
  elsif falling_edge(clk) then half_dev<=dev_n; half_q3<=q3_in; half_data<=data_in;
  end if;
 end process;
 process(clk,reset_n) begin
 if reset_n='0' then
 d1<='1'; d2<='1'; prev<='1'; a<=(others=>'0'); wr<='0';
 held_d7<='0'; captured<='0'; q3_prev<='0'; q3_valid<='0'; q3_byte<=(others=>'0');
 q3_end_valid1<='0'; q3_end_valid2<='0'; q3_end_byte1<=(others=>'0'); q3_end_byte2<=(others=>'0');
 token1<=(others=>'0'); token2<=(others=>'0'); token_active<=(others=>'0'); completed_token<=(others=>'0');
 a1<=(others=>'0'); a2<=(others=>'0'); w1<='0'; w2<='0'; iwm_q3<='0'; iwm_q3_end1<='0'; iwm_q3_end2<='0';
 sample1<=(others=>'0'); sample2<=(others=>'0');
 sampled<=(others=>'0'); access_strobe<='0'; write_strobe<='0';
 access_address<=(others=>'0'); write_data<=(others=>'0');
 elsif rising_edge(clk) then
 d1<=dev_n; d2<=d1; prev<=d2;
 q3_prev<=q3_in;
 -- Snapshot at sampled release, aligned with d1/d2 completion pipeline.
 if dev_n='1' and d1='0' then
 iwm_q3_end1<=iwm_q3;
 q3_end_valid1<=q3_valid; q3_end_byte1<=q3_byte;
 -- IWM: a rising /DEV qualifies only if the previous OR level was low.
 if iwm_q3='1' and w1='1' and q3_prev='0' then
 q3_end_valid1<='1';
 if half_dev='1' or (half_dev='0' and half_q3='1') then q3_end_byte1<=half_data;
 else q3_end_byte1<=data_in; end if;
 end if;
 end if;
 iwm_q3_end2<=iwm_q3_end1;
 q3_end_valid2<=q3_end_valid1; q3_end_byte2<=q3_end_byte1;
 -- Capture the first sampled rising edge during a qualified write.
 if dev_n='0' and d1='1' then
 q3_valid<='0';
 if q3_enable='1' and ism_selected='1' and address(3)='0' and q3_in='1' and q3_prev='0' then
 if half_dev='0' and half_q3='1' then q3_byte<=half_data;
 else q3_byte<=data_in; end if;
 q3_valid<='1'; end if;
 elsif dev_n='0' and q3_enable='1' and w1='1' and (q3_valid='0' or iwm_q3='1') and q3_in='1' and q3_prev='0' then
 if half_dev='0' and half_q3='1' then q3_byte<=half_data;
 else q3_byte<=data_in; end if;
 q3_valid<='1';
 end if;
 -- Pipeline transaction metadata alongside the sampled select.
 if dev_n='0' and d1='1' then
 iwm_q3<=not ism_selected and q3_enable;
 token1<=rx_token;
 a1<=address; w1<=(ism_selected and not address(3)) or (not ism_selected and address(0));
 end if;
 token2<=token1;
 a2<=a1; w2<=w1;
 if dev_n='0' then sample1<=data_in; end if;
 sample2<=sample1;
 -- Experimental first sampled /DEV-low capture; not a physical edge latch.
 if dev_n='1' then captured<='0';
 elsif d1='1' then held_d7<=read_data(7); captured<=capture_d7; end if;
 access_strobe<='0'; write_strobe<='0';
 if prev='1' and d2='0' then
 token_active<=token2;
 a<=a2;
 wr<=w2;
 end if;
 if d2='0' then sampled<=sample2; end if;
 if prev='0' and d2='1' then
 completed_token<=token_active;
 access_address<=a;
 if q3_end_valid2='1' and wr='1' then write_data<=q3_end_byte2; else write_data<=sampled; end if;
 if iwm_q3_end2='1' and wr='1' and q3_end_valid2='0' then
 -- No sampled OR rising edge: suppress write transaction side effects.
 access_strobe<='0'; write_strobe<='0';
 else access_strobe<='1'; write_strobe<=wr; end if;
 end if;
 end if;
 end process;
end;
