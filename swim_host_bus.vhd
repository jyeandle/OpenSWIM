library ieee;
use ieee.std_logic_1164.all;
-- Provisional oversampled /DEV interface. Optional sampled Q3 capture; physical edge timing not qualified.
entity swim_host_bus is
 generic(DIRECT_Q3 : boolean := false);
 port(clk, reset_n, dev_n, ism_selected : in std_logic;
      address : in std_logic_vector(3 downto 0);
      data_in, read_data : in std_logic_vector(7 downto 0);
      data_out, write_data : out std_logic_vector(7 downto 0);
      data_oe, access_strobe, write_strobe : out std_logic;
      access_address : out std_logic_vector(3 downto 0);
      capture_d7 : in std_logic := '0';
      rx_token : in std_logic_vector(32 downto 0) := (others=>'0');
      completed_token : out std_logic_vector(32 downto 0) := (others=>'0');
      q3 : in std_logic := '0';
      q3_capture_enable : in std_logic := '0';
      decoder_begin, decoder_end : out std_logic := '0';
      decoder_write, decoder_q3_mode : out std_logic := '0';
      decoder_fallback : out std_logic_vector(7 downto 0) := (others=>'0');
      decoder_address : out std_logic_vector(3 downto 0) := (others=>'0');
      decoder_token : out std_logic_vector(32 downto 0) := (others=>'0');
      q3_fault : out std_logic := '0');
end;
architecture rtl of swim_host_bus is
 signal d1,d2,prev : std_logic := '1';
 signal a : std_logic_vector(3 downto 0) := (others=>'0');
 signal a1,a2 : std_logic_vector(3 downto 0) := (others=>'0');
 signal w1,w2 : std_logic := '0';
 signal qm1,qm2 : std_logic := '0';
 signal sample1,sample2 : std_logic_vector(7 downto 0) := (others=>'0');
 signal token1, token2, token_active : std_logic_vector(32 downto 0) := (others=>'0');
 signal wr : std_logic := '0';
 signal sampled : std_logic_vector(7 downto 0) := (others=>'0');
 signal held_d7, captured : std_logic := '0';
 signal q3_prev, q3_seen : std_logic := '0';
 signal q3_data : std_logic_vector(7 downto 0) := (others=>'0');
 signal q3_valid1,q3_valid2 : std_logic := '0';
 signal q3_data1,q3_data2 : std_logic_vector(7 downto 0) := (others=>'0');
 signal direct_done,direct_fault,direct_mode : std_logic := '0';
 signal direct_data : std_logic_vector(7 downto 0);
 signal direct_address : std_logic_vector(3 downto 0);
 signal direct_token : std_logic_vector(32 downto 0);
 signal legacy_access,legacy_write : std_logic := '0';
 signal legacy_address : std_logic_vector(3 downto 0);
 signal legacy_data : std_logic_vector(7 downto 0);
 signal legacy_token : std_logic_vector(32 downto 0);
 signal deferred : std_logic := '0';
begin
 direct_path: if DIRECT_Q3 generate
 candidate: entity work.swim_q3_host_prototype
 generic map(GUARD_CYCLES=>1,DIRECT_DELIVERY=>true)
 port map(clk,reset_n,q3,dev_n,data_in,decoder_begin,decoder_end,
 decoder_q3_mode and decoder_write,decoder_fallback,direct_done,direct_fault,direct_data);
 process(clk,reset_n) begin
 if reset_n='0' then deferred<='0'; direct_address<=(others=>'0'); direct_token<=(others=>'0');
 elsif rising_edge(clk) then
 if direct_done='1' or direct_fault='1' then deferred<='0'; end if;
 if decoder_begin='1' then
 deferred<=decoder_q3_mode and decoder_write;
 direct_address<=decoder_address; direct_token<=decoder_token;
 end if;
 end if;
 end process;
 end generate;
 direct_mode<=deferred when DIRECT_Q3 else '0';
 q3_fault<=direct_fault when DIRECT_Q3 else '0';
 access_strobe<=direct_done when direct_mode='1' else legacy_access;
 write_strobe<=direct_done when direct_mode='1' else legacy_write;
 access_address<=direct_address when direct_mode='1' else legacy_address;
 completed_token<=direct_token when direct_mode='1' else legacy_token;
 write_data<=direct_data when direct_mode='1' else legacy_data;
 -- Experimental observation ports: pre-register transaction boundaries.
 decoder_begin <= reset_n and prev and not d2;
 decoder_end <= reset_n and not prev and d2;
 decoder_write <= w2;
 decoder_q3_mode <= qm2;
 decoder_fallback <= sampled;
 decoder_address <= a2;
 decoder_token <= token2;
 data_out <= held_d7 & read_data(6 downto 0) when captured='1' and dev_n='0' else read_data;
 data_oe <= '1' when reset_n='1' and dev_n='0' and
 ((ism_selected='1' and address(3)='1') or
 (ism_selected='0' and address(0)='0')) else '0';
 process(clk,reset_n) begin
 if reset_n='0' then
 q3_prev<='0'; q3_seen<='0'; q3_data<=(others=>'0');
 q3_valid1<='0'; q3_valid2<='0'; q3_data1<=(others=>'0'); q3_data2<=(others=>'0');
 d1<='1'; d2<='1'; prev<='1'; a<=(others=>'0'); wr<='0';
 held_d7<='0'; captured<='0';
 token1<=(others=>'0'); token2<=(others=>'0'); token_active<=(others=>'0'); legacy_token<=(others=>'0');
 a1<=(others=>'0'); a2<=(others=>'0'); w1<='0'; w2<='0'; qm1<='0'; qm2<='0';
 sample1<=(others=>'0'); sample2<=(others=>'0');
 sampled<=(others=>'0'); legacy_access<='0'; legacy_write<='0';
 legacy_address<=(others=>'0'); legacy_data<=(others=>'0');
 elsif rising_edge(clk) then
 d1<=dev_n; d2<=d1; prev<=d2;
 q3_prev<=q3;
 if dev_n='0' then
   if d1='1' then q3_seen<='0'; end if;
   if q3_capture_enable='1' and q3='1' and q3_prev='0' then
     q3_seen<='1'; q3_data<=data_in;
   end if;
 elsif d1='0' then
   q3_valid1<=q3_seen; q3_data1<=q3_data;
 end if;
 q3_valid2<=q3_valid1; q3_data2<=q3_data1;
 -- Pipeline transaction metadata alongside the sampled select.
 if dev_n='0' and d1='1' then
 token1<=rx_token;
 qm1<=q3_capture_enable;
 a1<=address; w1<=(ism_selected and not address(3)) or (not ism_selected and address(0));
 end if;
 token2<=token1;
 a2<=a1; w2<=w1; qm2<=qm1;
 if dev_n='0' then sample1<=data_in; end if;
 sample2<=sample1;
 -- Experimental first sampled /DEV-low capture; not a physical edge latch.
 if dev_n='1' then captured<='0';
 elsif d1='1' then held_d7<=read_data(7); captured<=capture_d7; end if;
 legacy_access<='0'; legacy_write<='0';
 if prev='1' and d2='0' then
 token_active<=token2;
 a<=a2;
 wr<=w2;
 end if;
 if d2='0' then sampled<=sample2; end if;
 if prev='0' and d2='1' then
 legacy_token<=token_active;
 legacy_address<=a;
 if q3_valid2='1' and not DIRECT_Q3 then legacy_data<=q3_data2; else legacy_data<=sampled; end if;
 legacy_access<='1'; legacy_write<=wr;
 end if;
 end if;
 end process;
end;
