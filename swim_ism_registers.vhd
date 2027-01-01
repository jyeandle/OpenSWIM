library ieee;
use ieee.std_logic_1164.all;
entity swim_ism_registers is
 generic(EXPERIMENTAL_PHASE_READBACK : boolean := false; EXPERIMENTAL_SHARED_PHASE : boolean := false);
 port(clk, reset, selected, access_strobe, enter_ism : in std_logic;
 address : in std_logic_vector(3 downto 0);
 data_in : in std_logic_vector(7 downto 0);
 data_out : out std_logic_vector(7 downto 0);
 rx_push, rx_mark, tx_pop, sense, rddata, crc_ok, write_error : in std_logic;
 rx_data : in std_logic_vector(7 downto 0);
 external_errors : in std_logic_vector(7 downto 0);
 tx_data : out std_logic_vector(7 downto 0);
 tx_mark, tx_valid, crc_request, fifo_init, exit_ism : out std_logic;
 mode, setup, phases : out std_logic_vector(7 downto 0);
 params : out std_logic_vector(127 downto 0);
 iwm_config : out std_logic_vector(7 downto 5);
 live_address : in std_logic_vector(3 downto 0) := "0000";
 separate_live : in std_logic := '0';
 dat1byte : out std_logic := '0';
 phase_in : in std_logic_vector(3 downto 0) := "0000";
 effective_motor : in std_logic := '0'; use_effective_motor : in std_logic := '0';
 correction_read_enable : in std_logic := '0';
 correction_even, correction_odd : in std_logic_vector(7 downto 0) := x"00");
end;
architecture rtl of swim_ism_registers is
 signal p : std_logic_vector(7 downto 0) := x"F0";
 signal m,s,e,pr : std_logic_vector(7 downto 0) := (others=>'0');
 signal q,d : std_logic_vector(8 downto 0);
 signal n : natural range 0 to 2;
 signal wr,rd,st,cl,init,ov,un,err : std_logic;
 signal cfg : std_logic_vector(7 downto 5) := "000";
 signal la : std_logic_vector(3 downto 0);
 signal phase_read : std_logic_vector(7 downto 0);
 signal correction_select, correction_read : std_logic := '0';
 signal correction_data : std_logic_vector(7 downto 0);
 signal hs : std_logic_vector(7 downto 0);
begin
 iwm_config<=cfg; mode<=m; setup<=s; phases<=p; fifo_init<=init;
 st<= '1' when selected='1' and access_strobe='1' and address=x"7" else '0';
 cl<= '1' when selected='1' and access_strobe='1' and address=x"6" else '0';
 err<=write_error or (m(4) and (ov or un or external_errors(6) or external_errors(5) or external_errors(4) or external_errors(3))); 
 u_mode: entity work.swim_ism_mode port map(clk,reset,enter_ism,st,cl,err,data_in,m,init,exit_ism);
 u_params: entity work.swim_ism_params port map(clk,reset,access_strobe,selected,address,data_in,pr,params);
 wr<= '1' when selected='1' and m(4)='1' and access_strobe='1' and (address=x"0" or address=x"1") else rx_push when selected='1' and m(4)='0' and m(3)='1' else '0';
 rd<=tx_pop when selected='1' and m(4)='1' and m(3)='1' else '1' when selected='1' and m(4)='0' and access_strobe='1' and (address=x"9" or (address=x"8" and correction_read='0')) else '0';
 d<=address(0)&data_in when m(4)='1' else rx_mark&rx_data;
 u_fifo: entity work.swim_ism_fifo port map(clk,reset,init,wr,rd,d,q,n,ov,un);
 tx_data<=q(7 downto 0); tx_mark<=q(8); tx_valid<='1' when n>0 and m(4)='1' else '0';
 crc_request<='1' when selected='1' and access_strobe='1' and address=x"2" and m(4)='1' and m(3)='1' else '0';
 hs(7)<='1' when (m(4)='1' and n<2) or (m(4)='0' and n>0) else '0';
 dat1byte <= hs(7) and selected and not reset;
 hs(6)<='1' when (m(4)='1' and n=0) or (m(4)='0' and n=2) else '0';
 hs(5)<='1' when e/=x"00" else '0';
 hs(4)<=effective_motor when use_effective_motor='1' else m(7); hs(3)<=sense; hs(2)<=rddata; hs(1)<=not crc_ok; hs(0)<=q(8) when n>0 else '0';
 la<=live_address when separate_live='1' else address;
 phase_read(7 downto 4) <= p(7 downto 4);
 phase_bits: for i in 0 to 3 generate
 phase_read(i) <= phase_in(i) when EXPERIMENTAL_PHASE_READBACK and p(i+4)='0' else p(i);
 end generate;
 correction_read <= correction_read_enable and not m(3) and not m(4);
 correction_data <= q(7 downto 0) when correction_read='0' else correction_even when correction_select='0' else correction_odd;
 with la select data_out<=correction_data when x"8", q(7 downto 0) when x"9", e when x"A", pr when x"B", phase_read when x"C", s when x"D", m when x"E", hs when x"F", x"FF" when others;
 process(clk) variable v:std_logic_vector(7 downto 0); begin
 if rising_edge(clk) then
 if reset='1' then correction_select<='0'; cfg<="000"; s<=x"00"; p<=x"F0"; e<=x"00";
 else
 v:=e;
 if selected='0' or m(3)='1' then correction_select<='0';
 elsif selected='1' and access_strobe='1' and address=x"8" and correction_read='1' then correction_select<=not correction_select; end if;
 -- In IWM mode, phase soft switches update the same output latch.
 if EXPERIMENTAL_SHARED_PHASE and selected='0' and access_strobe='1' then
 case address is
 when x"0"|x"1"=>p(0)<=address(0);
 when x"2"|x"3"=>p(1)<=address(0);
 when x"4"|x"5"=>p(2)<=address(0);
 when x"6"|x"7"=>p(3)<=address(0);
 when others=>null;
 end case;
 end if;

 if selected='1' then
 if access_strobe='1' then
 case address is
 when x"2"=>if m(3)='0' then cfg<=data_in(7 downto 5); end if;
 when x"4"=>p<=data_in;
 when x"5"=>s<=data_in;
 when x"A"=>v:=x"00";
 when others=>null;
 end case;
 end if;
 -- First error wins; simultaneous priority is provisional.
 if e=x"00" and not (access_strobe='1' and address=x"A") then
 if un='1' then v(0):='1';
 elsif ov='1' then v(2):='1';
 else
 for i in 0 to 6 loop
 if external_errors(i)='1' then v(i):='1'; exit; end if;
 end loop;
 end if;
 end if;
 end if;
 v(7):='0';
 e<=v;
 end if;
 end if;
 end process;
end;
