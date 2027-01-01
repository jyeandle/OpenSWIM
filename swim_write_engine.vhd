library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental integration. Input describes a transition and its two adjacent intervals.
-- Producer must hold inputs until ready; tick is already divided if required.
entity swim_write_engine is
 generic(REGISTER_INTERVALS : boolean := false; BUFFER_DESCRIPTOR : boolean := false; REGISTER_VALIDATION : boolean := false; REGISTER_INPUT : boolean := false; PREPARE_FIRST : boolean := false; DEFER_HISTORY : boolean := false);
 port(clk,rst,action,tick,request : in std_logic;
      late_normal,time0,early_normal,time1 : in std_logic_vector(7 downto 0);
      previous_cells,next_cells : in natural range 2 to 4;
      width_ticks : in natural range 1 to 255;
      ready,pulse,fault : out std_logic;
      idle : out std_logic := '0';
      first : in std_logic := '0');
end;
architecture rtl of swim_write_engine is
 signal base_ticks, short_ticks : unsigned(8 downto 0);
 signal interval2,interval3,interval4 : unsigned(9 downto 0);
 signal calc2,calc3,calc4 : unsigned(9 downto 0);
 signal unused_spacing,nominal : natural range 0 to 777;
 signal offset_ticks : natural range 0 to 30;
 signal spacing : natural range 0 to 807;
 signal sched_spacing : natural range 0 to 807;
 signal sched_request,sched_idle : std_logic;
 signal validation_fault : std_logic := '0';
 signal capture_anchor : std_logic := '0';
 signal sched_width : natural range 1 to 255;
 signal input_pending : std_logic := '0';
 signal input_nominal : natural range 0 to 777 := 0;
 signal input_offset : natural range 0 to 30 := 0;
 signal input_width : natural range 1 to 255 := 1;
 signal input_valid : std_logic := '0';
 signal history_pending : std_logic := '0';
 signal history_offset : natural range 0 to 30 := 0;
 signal history_accept : std_logic;
 signal history_input : natural range 0 to 30;
 signal conv_nominal : natural range 0 to 777;
 signal conv_offset : natural range 0 to 30;
 signal first_offset_calc,first_offset_saved : natural range 0 to 30 := 0;
 signal first_valid_calc,first_valid_saved : std_logic := '0';
 signal first_spacing_saved : natural range 1 to 31 := 1;
 signal params_ok,interval_ok,sched_ready,accept,missed,failed,active : std_logic := '0';
begin
 assert not REGISTER_VALIDATION or BUFFER_DESCRIPTOR severity failure;
 assert not REGISTER_INPUT or REGISTER_VALIDATION severity failure;
 assert not PREPARE_FIRST or REGISTER_INPUT severity failure;
 assert not DEFER_HISTORY or REGISTER_INPUT severity failure;
 history_accept<=history_pending when DEFER_HISTORY else accept;
 history_input<=history_offset when DEFER_HISTORY and history_pending='1' else conv_offset;
 deferred: if DEFER_HISTORY generate
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or active='0' then history_pending<='0';
 else history_pending<=accept;
 if accept='1' then history_offset<=conv_offset; end if;
 end if;
 end if;
 end process;
 end generate;
 prepared: if PREPARE_FIRST generate
 first_decoder: entity work.swim_write_timing port map(late_normal,time0,early_normal,time1,2,2,open,first_offset_calc,first_valid_calc);
 process(clk) begin
 if rising_edge(clk) then
 first_offset_saved<=first_offset_calc;
 first_spacing_saved<=1+first_offset_calc;
 first_valid_saved<=first_valid_calc;
 end if;
 end process;
 end generate;
 conv_nominal<=input_nominal when REGISTER_INPUT and input_pending='1' else nominal;
 conv_offset<=input_offset when REGISTER_INPUT and input_pending='1' else first_offset_saved when PREPARE_FIRST and first='1' else offset_ticks;
 active <= action and not failed and not missed and not validation_fault;
 decoder: entity work.swim_write_timing port map(late_normal,time0,early_normal,time1,previous_cells,next_cells,unused_spacing,offset_ticks,params_ok);
 -- Incoming interval, not the lookahead interval, determines this deadline.
 base_ticks <= to_unsigned(4,9) when is_x(time1) else resize(unsigned(time1),9)+4;
 short_ticks <= to_unsigned(4,9) when is_x(time0) else resize(unsigned(time0),9)+4;
 calc2 <= resize(base_ticks,10);
 calc3 <= resize(base_ticks,10)+resize(short_ticks,10);
 calc4 <= resize(base_ticks,10)+shift_left(resize(short_ticks,10),1);
 direct: if not REGISTER_INTERVALS generate
 interval2<=calc2; interval3<=calc3; interval4<=calc4;
 end generate;
 registered: if REGISTER_INTERVALS generate
 process(clk) begin
 if rising_edge(clk) then
 interval2<=calc2; interval3<=calc3; interval4<=calc4;
 end if;
 end process;
 end generate;
 nominal <= 1 when first='1' else 0 when is_x(time0 & time1) else
            to_integer(interval2) when previous_cells=2 else
            to_integer(interval3) when previous_cells=3 else
            to_integer(interval4);
 unbuffered: if not BUFFER_DESCRIPTOR generate
 ready <= sched_ready and params_ok and interval_ok;
 accept <= request and sched_ready and params_ok and interval_ok;
 validation_fault<='0';
 capture_anchor<='0';
 sched_request<=accept; sched_spacing<=spacing; sched_width<=width_ticks; idle<=sched_idle;
 end generate;
 buffered: if BUFFER_DESCRIPTOR generate
 signal pending : std_logic := '0';
 signal saved_valid : std_logic := '0';
 signal capture : std_logic;
 signal saved_spacing : natural range 0 to 807 := 0;
 signal saved_width : natural range 1 to 255 := 1;
 begin
 -- Capture the first anchor at acceptance; all descriptors are registered.
 ready<=sched_ready and not pending and not input_pending and not history_pending when REGISTER_VALIDATION else
        sched_ready and params_ok and interval_ok and not pending;
 capture<=request and ready;
 accept<=(input_pending and input_valid and interval_ok) when REGISTER_INPUT and input_pending='1' else
 capture and first_valid_saved when PREPARE_FIRST and first='1' else
 capture and params_ok and interval_ok when not REGISTER_INPUT or first='1' else '0';
 validation_fault<=pending and not saved_valid when REGISTER_VALIDATION else '0';
 capture_anchor<=request and sched_ready and not pending and first and active and not rst;
 sched_request<=pending and saved_valid when REGISTER_VALIDATION else pending;
 sched_spacing<=saved_spacing;
 sched_width<=saved_width;
 idle<=sched_idle and not pending and not input_pending;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or active='0' then pending<='0'; input_pending<='0';
 elsif pending='1' then
 if sched_ready='1' then pending<='0'; end if;
 elsif input_pending='1' then
 input_pending<='0'; pending<='1'; saved_spacing<=spacing; saved_width<=input_width;
 saved_valid<=input_valid and interval_ok;
 elsif capture='1' then
 if REGISTER_INPUT and first='0' then
 input_pending<='1'; input_nominal<=nominal; input_offset<=offset_ticks;
 input_width<=width_ticks; input_valid<=params_ok;
 else
 pending<='1'; saved_width<=width_ticks;
 if PREPARE_FIRST and first='1' then
 saved_spacing<=first_spacing_saved; saved_valid<=first_valid_saved;
 else
 saved_spacing<=spacing; saved_valid<=params_ok and interval_ok;
 end if;
 end if;
 end if;
 end if;
 end process;
 end generate;
 separated_history: if PREPARE_FIRST and not DEFER_HISTORY generate
 converter: entity work.swim_write_interval
 port map(clk,rst,active,accept and input_pending,input_nominal,input_offset,spacing,interval_ok,
          accept and not input_pending,first_offset_saved);
 end generate;
 shared_history: if not PREPARE_FIRST or DEFER_HISTORY generate
 converter: entity work.swim_write_interval generic map(SPECULATIVE_OFFSET=>DEFER_HISTORY) port map(clk,rst,active,history_accept,conv_nominal,history_input,spacing,interval_ok);
 end generate;
 scheduler: entity work.swim_write_deadline port map(clk,rst,active,tick,sched_request,sched_spacing,sched_width,sched_ready,pulse,missed,sched_idle,capture_anchor);
 fault <= failed or missed or validation_fault;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif missed='1' or validation_fault='1' or
       (not REGISTER_VALIDATION and request='1' and (params_ok='0' or interval_ok='0')) then failed<='1';
 end if;
 end if;
 end process;
end;
