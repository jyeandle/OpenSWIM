library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental integration. Input describes a transition and its two adjacent intervals.
-- Producer must hold inputs until ready; tick is already divided if required.
entity swim_write_engine is
 port(clk,rst,action,tick,request : in std_logic;
      late_normal,time0,early_normal,time1 : in std_logic_vector(7 downto 0);
      previous_cells,next_cells : in natural range 2 to 4;
      width_ticks : in natural range 1 to 255;
      ready,pulse,fault : out std_logic;
      idle : out std_logic := '0';
      first : in std_logic := '0');
end;
architecture rtl of swim_write_engine is
 signal unused_spacing,nominal : natural range 0 to 777;
 signal offset_ticks : natural range 0 to 30;
 signal spacing : natural range 0 to 807;
 signal params_ok,interval_ok,sched_ready,accept,missed,failed,active : std_logic := '0';
begin
 active <= action and not failed and not missed;
 decoder: entity work.swim_write_timing port map(late_normal,time0,early_normal,time1,previous_cells,next_cells,unused_spacing,offset_ticks,params_ok);
 -- Incoming interval, not the lookahead interval, determines this deadline.
 process(all)
 variable a,b : unsigned(9 downto 0);
 begin
 if first='1' then nominal<=1;
 elsif is_x(time0 & time1) then nominal<=0;
 else
 a:=resize(unsigned(time0),10);
 b:=resize(unsigned(time1),10);
 -- Fold the fixed timing biases into each branch, rather than
 -- adding four to both operands before combining them.
 case previous_cells is
 when 2 => nominal<=to_integer(b+4);
 when 3 => nominal<=to_integer(b+a+8);
 when 4 => nominal<=to_integer(b+shift_left(a,1)+12);
 end case;
 end if;
 end process;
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
