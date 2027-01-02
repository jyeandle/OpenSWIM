library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Experimental raw-bit datapath. Cell ticks and flux events must already
-- be recovered and synchronized by an external timing front end.
entity swim_iwm_serial is
 port(clk, reset, enable, write_mode, cell_tick, flux_event : in std_logic;
      rx_read, tx_write : in std_logic;
      tx_data : in std_logic_vector(7 downto 0);
      rx_data : out std_logic_vector(7 downto 0);
      rx_ready, rx_overrun, tx_ready, tx_underrun, wr_pulse : out std_logic;
      rx_generation : out unsigned(31 downto 0) := (others=>'0');
      synchronous_rx : in std_logic := '0';
      freeze_clk_tick : in std_logic := '0';
      delayed_rx_clear : in std_logic := '0';
      clear_fclk_tick : in std_logic := '0';
      synchronous_tx : in std_logic := '0';
      timed_tx_window : in std_logic := '0';
      tx_window_open : in std_logic := '0';
      initial_load_enable : in std_logic := '0';
      initial_fclk_tick : in std_logic := '0';
      initial_load_now : out std_logic := '0');
end entity;
architecture rtl of swim_iwm_serial is
 signal shift_rx, latch_rx, shift_tx, hold_tx : std_logic_vector(7 downto 0) := (others=>'0');
 signal seen, valid_rx, pending, overrun, underrun : std_logic := '0';
 signal generation : unsigned(31 downto 0) := (others=>'0');
 signal publish_remaining : natural range 0 to 6 := 0;
 signal freeze_cells : natural range 0 to 2 := 0;
 signal freeze_tail : natural range 0 to 4 := 0;
 signal clear_remaining : natural range 0 to 14 := 0;
 signal clear_generation : unsigned(31 downto 0) := (others=>'0');
 signal accepted_write : std_logic;
 signal bits_left : natural range 0 to 8 := 0;
 signal first_bit_pending : std_logic := '0';
 signal initial_loaded : std_logic := '0';
 signal initial_remaining : natural range 0 to 8 := 0;
begin
 accepted_write <= tx_write when synchronous_tx='0' or timed_tx_window='0' or tx_window_open='1' else '0';
 initial_load_now <= '1' when reset='0' and enable='1' and write_mode='1' and initial_load_enable='1' and synchronous_tx='0' and first_bit_pending='1' and initial_fclk_tick='1' else '0';
 rx_generation <= generation;
 rx_data <= '0' & latch_rx(6 downto 0) when publish_remaining>0 else
            latch_rx when valid_rx='1' else shift_rx;
 rx_ready <= valid_rx; rx_overrun <= overrun;
 tx_ready <= not pending; tx_underrun <= underrun;
 process(clk)
 variable r : std_logic_vector(7 downto 0);
 variable p : std_logic;
 begin
 if rising_edge(clk) then
  wr_pulse <= '0';
  if reset='1' or enable='0' then
   initial_loaded<='0'; initial_remaining<=0; first_bit_pending<='0';
   shift_rx <= (others=>'0'); latch_rx <= (others=>'0');
   shift_tx <= (others=>'0'); hold_tx <= (others=>'0');
   publish_remaining<=0; seen<='0'; valid_rx<='0'; pending<='0'; overrun<='0'; underrun<='0'; bits_left<=0; freeze_cells<=0; freeze_tail<=0; clear_remaining<=0;
  elsif write_mode='0' then
   initial_loaded<='0'; initial_remaining<=0; first_bit_pending<='0';
   pending<='0'; bits_left<=0; underrun<='0';
   if synchronous_rx='0' then
    freeze_cells<=0; freeze_tail<=0;
    if delayed_rx_clear='0' then
     clear_remaining<=0;
     if rx_read='1' then valid_rx<='0'; end if;
    elsif rx_read='1' and valid_rx='1' and (clear_remaining=0 or clear_generation/=generation) then
     clear_remaining<=14; clear_generation<=generation;
    elsif clear_remaining>0 and clear_fclk_tick='1' then
     clear_remaining<=clear_remaining-1;
     if clear_remaining=1 and clear_generation=generation then valid_rx<='0'; end if;
    end if;
   elsif freeze_cells=0 and freeze_tail>0 and freeze_clk_tick='1' then
    freeze_tail<=freeze_tail-1;
    if freeze_tail=1 then valid_rx<='0'; end if;
   end if;
   if synchronous_rx='1' then clear_remaining<=0; end if;
   if publish_remaining>0 then
    publish_remaining<=publish_remaining-1;
    if publish_remaining=1 then
     generation<=generation+1; valid_rx<='1';
     if synchronous_rx='1' then freeze_cells<=2; freeze_tail<=0; end if;
    end if;
   end if;
   if flux_event='1' then seen<='1'; end if;
   if cell_tick='1' then
    -- IWM rev 19: two cell intervals followed by four internal CLK periods.
    if synchronous_rx='1' and freeze_cells>0 then
     freeze_cells<=freeze_cells-1;
     if freeze_cells=1 then freeze_tail<=4; end if;
    end if;
    r := shift_rx(6 downto 0) & (seen or flux_event);
    seen<='0';
    if r(7)='1' then
     if valid_rx='1' and rx_read='0' then overrun<='1'; end if;
     latch_rx<=r; valid_rx<='0'; publish_remaining<=6; shift_rx<=(others=>'0');
    else shift_rx<=r; end if;
   end if;
  else
   freeze_cells<=0; freeze_tail<=0; clear_remaining<=0;
   publish_remaining<=0; seen<='0'; valid_rx<='0'; shift_rx<=(others=>'0'); overrun<='0';
   p := pending;
   if initial_load_enable='1' and synchronous_tx='0' and initial_loaded='0' then
    if initial_remaining=0 then
     if accepted_write='1' then initial_remaining<=8; end if;
    elsif initial_fclk_tick='1' then
     initial_remaining<=initial_remaining-1;
     if initial_remaining=1 then
      shift_tx<=hold_tx; bits_left<=8; initial_loaded<='1'; first_bit_pending<='1'; p:='0';
     end if;
    end if;
    if accepted_write='1' then hold_tx<=tx_data; p:='1'; end if;
   elsif first_bit_pending='1' then
    if initial_fclk_tick='1' then
     wr_pulse<=shift_tx(7); shift_tx<=shift_tx(6 downto 0)&'0'; bits_left<=7; first_bit_pending<='0';
    end if;
    if accepted_write='1' then hold_tx<=tx_data; p:='1'; end if;
   else
   if underrun='0' and cell_tick='1' then
    if bits_left=0 then
     if p='1' then
      wr_pulse<=hold_tx(7); shift_tx<=hold_tx(6 downto 0)&'0'; bits_left<=7; p:='0';
     elsif accepted_write='1' then
      -- A byte arriving at the consumption boundary can be consumed directly.
      wr_pulse<=tx_data(7); shift_tx<=tx_data(6 downto 0)&'0'; bits_left<=7;
     elsif synchronous_tx='0' then underrun<='1'; end if;
    else
     wr_pulse<=shift_tx(7); shift_tx<=shift_tx(6 downto 0)&'0'; bits_left<=bits_left-1;
    end if;
   end if;
   -- Apple SWIM reference p.12: latest host write replaces pending byte.
   if accepted_write='1' and underrun='0' then
    if not (cell_tick='1' and bits_left=0 and pending='0') then hold_tx<=tx_data; p:='1'; end if;
   end if;
   end if;
   pending<=p;
  end if;
 end if;
 end process;
end architecture;
