library ieee;
use ieee.std_logic_1164.all;
-- Logical adapter interface only; no physical pinout or electrical qualification.
entity swim_board is
 generic(ALLOW_WRITE : boolean := true;
 EXPERIMENTAL_PHASE_READBACK : boolean := true;
 EXPERIMENTAL_SHARED_PHASE : boolean := true;
 EXPERIMENTAL_ISM_MOTOR_TIMER : boolean := true;
 EXPERIMENTAL_Q3_CAPTURE : boolean := true;
 PROGRAMMABLE_MFM : boolean := true; FCLK_HZ : positive := 15667200;
 EXPERIMENTAL_D7_CAPTURE : boolean := false;
 EXPERIMENTAL_SYNC_TX : boolean := false;
 EXPERIMENTAL_SYNC_RX : boolean := false;
 EXPERIMENTAL_ASYNC_CLEAR : boolean := false);
 port(clk, host_reset_n, run_ok, fclk, dev_n : in std_logic;
 address : in std_logic_vector(3 downto 0);
 host_rx : in std_logic_vector(7 downto 0);
 host_tx : out std_logic_vector(7 downto 0);
 host_tx_oe_n : out std_logic;
 phase_rx : in std_logic_vector(3 downto 0);
 phase_tx, phase_tx_oe_n : out std_logic_vector(3 downto 0);
 q3_rx, rddata_n, sense : in std_logic;
 q3_tx, q3_tx_oe_n : out std_logic;
 motor_n, drive1_n, drive2_n, drive35_n, hdsel, dat1byte : out std_logic;
 fixed_tx_oe_n, core_wrreq, core_wrdata, fpga_ready : out std_logic);
end;
architecture rtl of swim_board is
 signal ready : std_logic_vector(2 downto 0) := (others=>'0');
 signal core_ready : std_logic_vector(2 downto 0) := (others=>'0');
 signal core_reset_n : std_logic;
 signal permit, bus_oe, q_oe, motor, d1,d2, wr, wd : std_logic;
 signal p_oe : std_logic_vector(3 downto 0);
begin
 -- Ready is independent of RUN_OK to avoid a circular startup dependency.
 process(clk,host_reset_n) begin
 if host_reset_n='0' then ready<=(others=>'0');
 elsif rising_edge(clk) then ready<=ready(1 downto 0)&'1'; end if;
 end process;
 fpga_ready<=ready(2);
 -- Core reset is independent of the wrapper readiness handshake.
 process(clk,host_reset_n,run_ok) begin
 if host_reset_n='0' or run_ok='0' then core_ready<=(others=>'0');
 elsif rising_edge(clk) then core_ready<=core_ready(1 downto 0)&'1'; end if;
 end process;
 core_reset_n<=core_ready(2);
 permit<=run_ok and host_reset_n and ready(2) and core_reset_n;
 host_tx_oe_n<=not (permit and bus_oe);
 phase_tx_oe_n<=not (p_oe and (3 downto 0=>permit));
 q3_tx_oe_n<=not (permit and q_oe);
 fixed_tx_oe_n<=not permit;
 motor_n<=not motor; drive1_n<=not d1; drive2_n<=not d2;
 core_wrreq<=wr and permit; core_wrdata<=wd and permit;
 -- External hardware must independently enforce safe write and OE states.
 u: entity work.swim_top
 generic map(ALLOW_WRITE=>ALLOW_WRITE, FCLK_HZ=>FCLK_HZ,
 PROGRAMMABLE_MFM=>PROGRAMMABLE_MFM,
 EXPERIMENTAL_D7_CAPTURE=>EXPERIMENTAL_D7_CAPTURE,
 EXPERIMENTAL_PHASE_READBACK=>EXPERIMENTAL_PHASE_READBACK,
 EXPERIMENTAL_SHARED_PHASE=>EXPERIMENTAL_SHARED_PHASE,
 EXPERIMENTAL_ISM_MOTOR_TIMER=>EXPERIMENTAL_ISM_MOTOR_TIMER,
 EXPERIMENTAL_Q3_CAPTURE=>EXPERIMENTAL_Q3_CAPTURE,
 EXPERIMENTAL_SYNC_TX=>EXPERIMENTAL_SYNC_TX,
 EXPERIMENTAL_SYNC_RX=>EXPERIMENTAL_SYNC_RX,
 EXPERIMENTAL_ASYNC_CLEAR=>EXPERIMENTAL_ASYNC_CLEAR)
 port map(clk=>clk,reset_n=>core_reset_n,fclk=>fclk,dev_n=>dev_n,
 address=>address,host_data_in=>host_rx,host_data_out=>host_tx,
 host_data_oe=>bus_oe,rddata_n=>rddata_n,sense=>sense,
 phases=>phase_tx,phases_oe=>p_oe,drive1=>d1,drive2=>d2,
 wrreq=>wr,wrdata=>wd,ism_mode=>open,motor_state=>motor,
 dat1byte=>dat1byte,phase_in=>phase_rx,ism_head_select=>hdsel,
 ism_drive35_select=>open,q3_hdsel_out=>q3_tx,q3_hdsel_oe=>q_oe,
 drive35_n=>drive35_n,q3_in=>q3_rx);
end;
