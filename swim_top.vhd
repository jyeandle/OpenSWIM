library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental logical interface, NOT a verified physical pinout.
entity swim_top is
 generic(CLK_HZ : positive := 96000000; FCLK_HZ : positive := 15667200; ALLOW_WRITE : boolean := false; PROGRAMMABLE_MFM : boolean := false; EXPERIMENTAL_D7_CAPTURE : boolean := false; SESSION_CRC_RESET : boolean := false; EXPERIMENTAL_PHASE_READBACK : boolean := false; EXPERIMENTAL_SHARED_PHASE : boolean := false; EXPERIMENTAL_ISM_MOTOR_TIMER : boolean := false; ISM_MOTOR_TICKS : positive := 8000000; EXPERIMENTAL_Q3_CAPTURE : boolean := false; IWM_MOTOR_TICKS : positive := 8388608; EXPERIMENTAL_SYNC_TX : boolean := false; EXPERIMENTAL_SYNC_RX : boolean := false; EXPERIMENTAL_ASYNC_CLEAR : boolean := false; EXPERIMENTAL_CORRECTION : boolean := false; EXPERIMENTAL_PROGRAMMABLE_RX : boolean := false);
 port(clk, reset_n, fclk, dev_n : in std_logic;
 address : in std_logic_vector(3 downto 0);
 host_data_in : in std_logic_vector(7 downto 0);
 host_data_out : out std_logic_vector(7 downto 0);
 host_data_oe : out std_logic;
 rddata_n, sense : in std_logic;
 phases, phases_oe : out std_logic_vector(3 downto 0);
 drive1, drive2, wrreq, wrdata, ism_mode : out std_logic;
 motor_state : out std_logic := '0';
 dat1byte : out std_logic := '0';
 phase_in : in std_logic_vector(3 downto 0) := "0000";
 ism_head_select : out std_logic := '0';
 ism_drive35_select : out std_logic := '0';
 q3_hdsel_out : out std_logic := '0';
 q3_hdsel_oe : out std_logic := '0';
 drive35_n : out std_logic := '1'; q3_in : in std_logic := '0');
end;
architecture rtl of swim_top is
 signal q3_capture_enable : std_logic;
 signal ism_motor_effective : std_logic;
 signal rst, ism, old_ism, enter_ism, exit_ism, ft, access_s, write_s : std_logic;
 signal addr_q, addr_core, ip : std_logic_vector(3 downto 0);
 signal wd, rd, ir, sr, im, itx, irx, hs, sm, setup, sp, tx, rx, mr, gr : std_logic_vector(7 downto 0);
 signal iwm_config : std_logic_vector(7 downto 5);
 signal correction_enable, correction_read_enable : std_logic;
 signal correction_even, correction_odd : unsigned(7 downto 0);
 signal params : std_logic_vector(127 downto 0);
 signal motor, d1, d2, mw, tw, iw, iread, iready, iover, tready, under, iout : std_logic;
 signal mark, valid, cr, init, pop, rpush, rmark, crc_ok, werr : std_logic;
 signal mpop, mout, merr, mcrc, mpush, mmark, gpop, gout, gerr, gpush : std_logic;
 signal t1,t2,t4,b1,b2,b4,c1,c2,c4, tick, bit_in, collision, write_tick, active, gcr, slow, writing, pulse_req, pulse_collision : std_logic;
 signal errors : std_logic_vector(7 downto 0);
 signal serial_tick, capture_d7, data_read_selected : std_logic;
 signal mfm_tick,mfm_bit,prx_enable,prx_valid,prx_bit : std_logic;
 signal prx_narrow,prx_wide : std_logic;
 signal prog, pp, pf, ppop, pc, pu, legacy_wrreq, legacy_wrdata : std_logic;
 signal rx_gen : unsigned(31 downto 0);
 signal token_in, token_out : std_logic_vector(32 downto 0);
 signal qualified_read : std_logic := '0';
 signal iwm_initial_load_now : std_logic;
 signal iwm_tx_tick, iwm_rx_tick, iwm_rx_bit, iwm_serial_tick : std_logic;
 signal sync_tx_selected, sync_rx_selected, freeze_tick : std_logic;
 signal async_clear_selected : std_logic;
 signal freeze_div : natural range 0 to 7 := 0;
 signal iwm_rx_ticks, iwm_rx_bits, iwm_rx_collisions : std_logic_vector(3 downto 0);
 signal iwm_sel : std_logic_vector(1 downto 0);
 -- Rounded nominal FPGA cycles; real FCLK drives transmit directly.
 function iwm_cycles(n : positive) return positive is
 begin
  return positive(integer(real(CLK_HZ)*real(n)/real(FCLK_HZ)));
 end function;
 signal timing_sel : std_logic_vector(1 downto 0);
begin
 rst<=not reset_n; ism_mode<=ism;
 -- Logical ISM mode bit only; not a verified physical HDSEL mapping.
 ism_head_select <= sm(5) and ism and reset_n;
 -- Logical setup bit candidate; physical 3.5SEL polarity and IWM behavior unverified.
 ism_drive35_select <= setup(1) and ism and reset_n;
 -- Candidate active-low adapter signal; original IWM behavior unverified.
 drive35_n <= not ism_drive35_select;
 -- Q3/HDSEL direction and host capture; serial Q3 timing is separate.
 q3_hdsel_oe <= setup(0) and ism and reset_n;
 q3_hdsel_out <= sm(5) and setup(0) and ism and reset_n;
 -- Logical motor state only; physical polarity and timer equivalence unverified.
 motor_state <= '0' when reset_n='0' else ism_motor_effective when ism='1' else motor; enter_ism<=ism and not old_ism;
 process(clk) begin if rising_edge(clk) then if rst='1' then old_ism<='0'; else old_ism<=ism; end if; end if; end process;
 addr_core<=addr_q when access_s='1' else address;
 rd<=sr when ism='1' else ir;
 -- Apple SWIM reference rev 1.5 p.12: Mode bit 0 selects MSB latch.
 capture_d7 <= data_read_selected and im(0) when EXPERIMENTAL_D7_CAPTURE else '0';
 q3_capture_enable <= (not ism or not setup(0)) and reset_n when EXPERIMENTAL_Q3_CAPTURE else '0';
 u_bus: entity work.swim_host_bus port map(clk,reset_n,dev_n,ism,address,host_data_in,rd,host_data_out,wd,host_data_oe,access_s,write_s,addr_q,capture_d7,token_in,token_out,q3_in,q3_capture_enable);
 u_clk: entity work.swim_fclk_sync port map(clk,rst,fclk,ft);
 u_mode: entity work.swim_mode_switch port map(clk,rst,mw,wd(6),exit_ism,ism);
 -- Apple SWIM reference p.11: reserved handshake bits read as ones.
 hs<=tready & (iw and not under) & "111111";
 u_iwm: entity work.swim_iwm_control generic map(FCLK_HZ,IWM_MOTOR_TICKS) port map(clk,rst,ft,not ism,access_s,addr_core,wd,irx,hs,sense,ir,im,itx,ip,motor,d1,d2,mw,tw,iw,iread,iwm_config,data_read_selected,address,'1',strict_sync_start=>sync_tx_selected);
 active<=sm(3) and ism;
 gcr<=setup(2); -- Apple reference p.22
 writing<=sm(4) when ism='1' else iw;
 slow<=not im(3) when ism='0' else '0';
 timing_sel <= "10" when slow='1' else "01" when ism='0' or gcr='1' or setup(3)='1' else "00";
 u_r1: entity work.swim_flux_recovery generic map(CLK_HZ/1000000,true) port map(clk,rst,not writing,rddata_n,t1,b1,c1);
 u_r2: entity work.swim_flux_recovery generic map(CLK_HZ/500000,true) port map(clk,rst,not writing,rddata_n,t2,b2,c2);
 u_r4: entity work.swim_flux_recovery generic map(CLK_HZ/250000,true) port map(clk,rst,not writing,rddata_n,t4,b4,c4);
 with timing_sel select tick<=t1 when "00",t2 when "01",t4 when others;
 with timing_sel select bit_in<=b1 when "00",b2 when "01",b4 when others;
 with timing_sel select collision<=c1 when "00",c2 when "01",c4 when others;
 -- Free-running transmit timing, independent of incoming flux.
 process(clk) variable count : natural range 0 to CLK_HZ/250000 := 0; variable expired : boolean; begin
 if rising_edge(clk) then
 write_tick<='0';
 case timing_sel is when "00"=>expired:=count>=CLK_HZ/1000000-1; when "01"=>expired:=count>=CLK_HZ/500000-1; when others=>expired:=count>=CLK_HZ/250000-1; end case;
 if rst='1' or writing='0' then count:=0;
 elsif expired then count:=0; write_tick<='1'; else count:=count+1; end if;
 end if; end process;
 serial_tick<=write_tick when writing='1' else tick;
 iwm_sel<=im(4 downto 3);
 u_iwm_cells: entity work.swim_iwm_cells generic map(64,32)
 port map(clk,rst,iw and not ism,ft,im(3),iwm_tx_tick,im(4),iwm_initial_load_now);
 iwm_recovery: for k in 0 to 3 generate
  function periods(i : natural) return positive is
  begin
   case i is when 0=>return 56; when 1=>return 28; when 2=>return 64; when others=>return 32; end case;
  end function;
  signal en : std_logic;
 begin
  en<='1' when ism='0' and iw='0' and motor='1' and iwm_sel=std_logic_vector(to_unsigned(k,2)) else '0';
  u: entity work.swim_flux_recovery generic map(iwm_cycles(periods(k)),true,true)
  port map(clk,rst,en,rddata_n,iwm_rx_ticks(k),iwm_rx_bits(k),iwm_rx_collisions(k));
 end generate;
 iwm_rx_tick<=iwm_rx_ticks(to_integer(unsigned(iwm_sel)));
 iwm_rx_bit<=iwm_rx_bits(to_integer(unsigned(iwm_sel)));


 iwm_serial_tick<=iwm_tx_tick when iw='1' else iwm_rx_tick;
 -- Snapshot qualification with the host address at first sampled assertion.
 -- In experimental latch mode, qualify the assertion-time token with the same MSB sampled by the host interface.
 token_in <= (iready and data_read_selected and motor and not ism and not iw and not access_s and (ir(7) or not capture_d7)) & std_logic_vector(rx_gen);
 qualified_read <= iread and token_out(32) and not ism and motor and not iw when unsigned(token_out(31 downto 0))=rx_gen else '0';
 -- Candidate internal CLK enable derived from the selected FCLK divider.
 async_clear_selected <= im(1) and not ism when EXPERIMENTAL_ASYNC_CLEAR else '0';
 sync_rx_selected <= not im(1) and not ism when EXPERIMENTAL_SYNC_RX else '0';
 process(clk)
 begin
  if rising_edge(clk) then
   freeze_tick<='0';
   if rst='1' or sync_rx_selected='0' then freeze_div<=0;
   elsif ft='1' then
    if (im(4)='1' and freeze_div>=7) or (im(4)='0' and freeze_div>=6) then
     freeze_div<=0; freeze_tick<='1';
    else freeze_div<=freeze_div+1; end if;
   end if;
  end if;
 end process;
 sync_tx_selected <= not im(1) and not ism when EXPERIMENTAL_SYNC_TX else '0';
 -- SWIM host buffering is independent of disk-side FCLK transfer timing.

 u_iwm_serial: entity work.swim_iwm_serial port map(clk,rst,motor and not ism,iw,iwm_serial_tick,iwm_rx_bit and iwm_rx_tick,qualified_read,tw,itx,irx,iready,iover,tready,under,iout,rx_gen,synchronous_tx=>sync_tx_selected,timed_tx_window=>'0',synchronous_rx=>sync_rx_selected,freeze_clk_tick=>freeze_tick,delayed_rx_clear=>async_clear_selected,clear_fclk_tick=>ft,initial_load_enable=>im(1),initial_fclk_tick=>ft,initial_load_now=>iwm_initial_load_now);
 correction_enable <= active and not sm(4) and setup(4) and not gcr;
 correction_read_enable <= '1' when EXPERIMENTAL_CORRECTION else '0';
 correction_candidate: if EXPERIMENTAL_CORRECTION generate
  u_correction: entity work.swim_correction_path port map(clk,rst,correction_enable,fclk,rddata_n,mpush,mmark,params,correction_even,correction_odd,open);
 end generate;
 correction_disabled: if not EXPERIMENTAL_CORRECTION generate
  correction_even <= (others=>'0'); correction_odd <= (others=>'0');
 end generate;
 u_regs: entity work.swim_ism_registers generic map(EXPERIMENTAL_PHASE_READBACK,EXPERIMENTAL_SHARED_PHASE) port map(clk,rst,ism,access_s,enter_ism,addr_core,wd,sr,rpush,rmark,pop,sense,not rddata_n,crc_ok,werr,rx,errors,tx,mark,valid,cr,init,exit_ism,sm,setup,sp,params,iwm_config,address,'1',dat1byte,phase_in,ism_motor_effective,'1',correction_read_enable,std_logic_vector(correction_even),std_logic_vector(correction_odd));
 prx_enable <= active and not gcr and not sm(4) when EXPERIMENTAL_PROGRAMMABLE_RX else '0';
 prx_candidate: if EXPERIMENTAL_PROGRAMMABLE_RX generate
  signal f1,f2,fl,r1,r2,rl : std_logic := '0';
 begin
  process(clk) begin
   if rising_edge(clk) then
    f1<=fclk; f2<=f1; fl<=f2;
    r1<=rddata_n; r2<=r1; rl<=r2;
   end if;
  end process;
  u_stream: entity work.swim_transition_stream port map(clk,rst,prx_enable,f2 xor fl,rl and not r2,tick,params,prx_valid,prx_bit,prx_narrow,prx_wide,open);
 end generate;
 prx_disabled: if not EXPERIMENTAL_PROGRAMMABLE_RX generate
  prx_valid<='0'; prx_bit<='0'; prx_narrow<='0'; prx_wide<='0';
 end generate;
 mfm_tick<=prx_valid when prx_enable='1' else serial_tick;
 mfm_bit<=prx_bit when prx_enable='1' else bit_in;
 u_mfm: entity work.swim_ism_mfm generic map(SESSION_CRC_RESET) port map(clk,rst,init,active and not gcr and not prog,sm(4),mfm_tick,mfm_bit,tx,valid,mark,cr,mpop,mout,merr,mcrc,mpush,mmark,mr);
 u_gcr: entity work.swim_ism_gcr port map(clk,rst or init,active and gcr,sm(4),serial_tick,bit_in,tx,valid,gpop,gout,gerr,gpush,gr);
 pop<=ppop when prog='1' else gpop when gcr='1' else mpop; rx<=gr when gcr='1' else mr; rpush<=gpush when gcr='1' else mpush;
 rmark<=mmark and not gcr; crc_ok<=pc when prog='1' else mcrc and not gcr; werr<=(pf or pu) when prog='1' else (gerr or pulse_collision) when gcr='1' else (merr or pulse_collision);
 -- Internal diagnostics are not equivalent to documented physical error flags.
 -- Route experimental physical interval errors only during active MFM reads.
 -- Preserve legacy collision diagnostics only during active sessions;
 -- idle flux must not latch an ISM receive error. Marginal reporting remains open.
 errors<=(6=>(collision and not prx_enable and active), 5=>(prx_wide and prx_enable),
          4=>(prx_narrow and prx_enable), 0=>(pulse_collision or pu), 3=>pf, others=>'0');
 phases<=sp(3 downto 0) when EXPERIMENTAL_SHARED_PHASE or ism='1' else ip;
 -- IWM forces all phase outputs; retain stored ISM direction mask.
 phases_oe<=sp(7 downto 4) when ism='1' else "1111";
 -- Provisional timer policy; raw MotorOn still gates write authorization.
 legacy_motor: if not EXPERIMENTAL_ISM_MOTOR_TIMER generate
 ism_motor_effective <= sm(7);
 end generate;
 delayed_motor: if EXPERIMENTAL_ISM_MOTOR_TIMER generate
 signal prev_action,prev_motor,seen_action,armed : std_logic := '0';
 signal remaining : natural range 0 to ISM_MOTOR_TICKS := 0;
 begin
 ism_motor_effective <= '1' when reset_n='1' and ism='1' and
 (sm(7)='1' or (setup(7)='1' and ((prev_motor='1' and armed='1') or remaining>0))) else '0';
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or ism='0' or setup(7)='0' then
 prev_action<='0'; prev_motor<='0'; seen_action<='0'; armed<='0'; remaining<=0;
 else
 prev_action<=sm(3); prev_motor<=sm(7);
 if sm(3)='1' and prev_action='0' then seen_action<='1'; end if;
 if sm(3)='0' and prev_action='1' and seen_action='1' then armed<='1'; seen_action<='0'; end if;
 if sm(7)='1' then remaining<=0;
 elsif prev_motor='1' then
 if armed='1' then remaining<=ISM_MOTOR_TICKS; else remaining<=0; end if;
 armed<='0';
 elsif ft='1' and remaining>0 then remaining<=remaining-1;
 end if;
 end if;
 end if;
 end process;
 end generate;
 drive1<=ism_motor_effective and sm(1) when ism='1' else d1;
 drive2<=ism_motor_effective and sm(2) when ism='1' else d2;
 prog<=active and sm(4) and not gcr when PROGRAMMABLE_MFM else '0';
 u_programmable: entity work.swim_programmable_tx generic map(SESSION_CRC_RESET) port map(clk,rst or init,prog,fclk,setup(3),tx,valid,mark,cr,params,ppop,pp,pf,pu,pc);
 legacy_wrreq<=writing and ((active and sm(7) and ism) or (motor and not ism and not under)) and reset_n when ALLOW_WRITE else '0';
 pulse_req<=iout when ism='0' else gout when gcr='1' else mout;
 wrreq<=legacy_wrreq and not pf and not pu when prog='1' else legacy_wrreq;
 wrdata<=pp and wrreq when prog='1' else legacy_wrdata;
 u_pulse: entity work.swim_write_pulse port map(clk,rst,legacy_wrreq and not prog,pulse_req,0,legacy_wrdata,open,pulse_collision);
end;
