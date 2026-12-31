library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental integration. Input describes a transition and its two adjacent intervals.
-- Producer must hold inputs until ready; tick is already divided if required.
entity swim_write_engine is
 generic(REGISTER_INTERVALS : boolean := false);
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
 signal params_ok,interval_ok,sched_ready,accept,missed,failed,active : std_logic := '0';
begin
 active <= action and not failed and not missed;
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
 ready <= sched_ready and params_ok and interval_ok;
 accept <= request and sched_ready and params_ok and interval_ok;
 converter: entity work.swim_write_interval port map(clk,rst,active,accept,nominal,offset_ticks,spacing,interval_ok);
 scheduler: entity work.swim_write_deadline port map(clk,rst,active,tick,accept,spacing,width_ticks,sched_ready,pulse,missed,idle);
 fault <= failed or missed;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif missed='1' or (request='1' and (params_ok='0' or interval_ok='0')) then failed<='1';
 end if;
 end if;
 end process;
end;
