library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental integration. Input describes a transition and its two adjacent intervals.
-- Producer must hold inputs until ready; tick is already divided if required.
entity swim_write_engine is
 generic(REGISTER_INTERVAL : boolean := false);
 port(clk,rst,action,tick,request : in std_logic;
      late_normal,time0,early_normal,time1 : in std_logic_vector(7 downto 0);
      previous_cells,next_cells : in natural range 2 to 4;
      width_ticks : in natural range 1 to 255;
      ready,pulse,fault : out std_logic;
      idle : out std_logic := '0';
      first : in std_logic := '0';
      elapsed_ticks : out natural range 0 to 807 := 0;
      scheduler_ready : out std_logic := '0';
      previous_offset : out natural range 0 to 30 := 0);
end;
architecture rtl of swim_write_engine is
 signal unused_spacing,nominal,nominal_raw : natural range 0 to 777;
 signal offset_ticks,offset_raw : natural range 0 to 30;
 signal spacing_raw,spacing_q : natural range 0 to 807 := 0;
 signal interval_raw,interval_q,computed : std_logic := '0';
 signal spacing : natural range 0 to 807;
 signal first_params_ok : std_logic;
 signal first_offset : natural range 0 to 30;
 signal anchor_offset : natural range 0 to 30 := 0;
 signal anchor_spacing : natural range 1 to 31 := 1;
 signal anchor_valid : std_logic := '0';
 signal params_raw,params_ok,interval_ok,sched_ready,accept,missed,failed,active : std_logic := '0';
 signal prepared : std_logic := '0';
 signal nominal_q : natural range 0 to 777 := 0;
 signal offset_q : natural range 0 to 30 := 0;
 signal params_q : std_logic := '0';
 signal qualified : std_logic;
 signal history : natural range 0 to 30 := 0;
 signal correction_q : signed(5 downto 0) := (others=>'0');
 signal delta_q : signed(10 downto 0);
begin
 active <= action and not failed and not missed;
 decoder: entity work.swim_write_timing port map(late_normal,time0,early_normal,time1,previous_cells,next_cells,unused_spacing,offset_raw,params_raw);
 -- Incoming interval, not the lookahead interval, determines this deadline.
 process(all)
 variable a,b : unsigned(9 downto 0);
 begin
 if first='1' then nominal_raw<=1;
 elsif is_x(time0 & time1) then nominal_raw<=0;
 else
 a:=resize(unsigned(time0),10);
 b:=resize(unsigned(time1),10);
 -- Fold the fixed timing biases into each branch, rather than
 -- adding four to both operands before combining them.
 case previous_cells is
 when 2 => nominal_raw<=to_integer(b+4);
 when 3 => nominal_raw<=to_integer(b+a+8);
 when 4 => nominal_raw<=to_integer(b+shift_left(a,1)+12);
 end case;
 end if;
 end process;
 -- Preserve first-transition reference; later deadlines remain anchored
 -- to the preceding pulse, including ticks spent preparing a request.
 nominal <= nominal_raw when not REGISTER_INTERVAL else nominal_q;
 -- The integrated adapter always emits the first pair as (2,2).
 -- Decode that constant pair separately to remove the live pair bypass.
 anchor_decoder: entity work.swim_write_timing
 port map(late_normal,time0,early_normal,time1,2,2,open,first_offset,first_params_ok);
 offset_ticks <= offset_raw when not REGISTER_INTERVAL else anchor_offset when first='1' else offset_q;
 params_ok <= params_raw when not REGISTER_INTERVAL else anchor_valid when first='1' else params_q;
 qualified <= '1' when not REGISTER_INTERVAL else first or computed;
 spacing <= spacing_raw when not REGISTER_INTERVAL else anchor_spacing when first='1' else spacing_q;
 interval_ok <= interval_raw when not REGISTER_INTERVAL else anchor_valid when first='1' else interval_q;
 ready <= sched_ready and params_ok and interval_ok and qualified;
 accept <= request and ready;
 process(clk) begin
 if rising_edge(clk) then
 -- Session parameters precede the adapter's first pair by at least one clock.
 -- The initial compensation history is zero, so spacing is 1 + offset.
 anchor_spacing<=1+first_offset; anchor_offset<=first_offset; anchor_valid<=first_params_ok;
 if rst='1' or active='0' or accept='1' or request='0' then prepared<='0'; computed<='0';
 elsif REGISTER_INTERVAL and prepared='0' and first='0' then
 nominal_q<=nominal_raw; offset_q<=offset_raw; params_q<=params_raw; prepared<='1';
 correction_q<=to_signed(offset_raw,6)-to_signed(history,6);
 elsif REGISTER_INTERVAL and prepared='1' and computed='0' and first='0' then
 spacing_q<=spacing_raw; interval_q<=interval_raw; computed<='1';
 end if;
 end if;
 end process;
 legacy: if not REGISTER_INTERVAL generate
 converter: entity work.swim_write_interval port map(clk,rst,active,accept,nominal,offset_ticks,spacing_raw,interval_raw);
 end generate;
 registered_path: if REGISTER_INTERVAL generate
 delta_q<=to_signed(nominal_q,11)+resize(correction_q,11);
 spacing_raw<=to_integer(delta_q) when delta_q>0 else 0;
 interval_raw<='1' when delta_q>0 and active='1' and rst='0' else '0';
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or active='0' then history<=0;
 elsif accept='1' then
 if first='1' then history<=anchor_offset; else history<=offset_q; end if;
 end if;
 end if;
 end process;
 end generate;
 scheduler: entity work.swim_write_deadline port map(clk,rst,active,tick,accept,spacing,width_ticks,sched_ready,pulse,missed,idle,elapsed_ticks);
 scheduler_ready <= sched_ready;
 -- Registered path retains the compensation of the last accepted pair.
 previous_offset <= history when REGISTER_INTERVAL else 0;
 fault <= failed or missed;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif missed='1' or (request='1' and qualified='1' and (params_ok='0' or interval_ok='0')) then failed<='1';
 end if;
 end if;
 end process;
end;
