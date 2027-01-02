library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental byte-to-pulse pipeline. Tick is externally supplied.
entity swim_mfm_write_pipeline is
 port(clk,rst,action,tick,byte_valid,mark,finish : in std_logic;
      data_in,late_normal,time0,early_normal,time1 : in std_logic_vector(7 downto 0);
      width_ticks : in natural range 1 to 255;
      byte_ready,pulse,done,fault : out std_logic);
end;
architecture rtl of swim_mfm_write_pipeline is
 signal active,br,pv,pr,first,drained,empty,af,ef,failed : std_logic := '0';
 signal a,b : natural range 2 to 4;
 signal elapsed_ticks : natural range 0 to 807;
 signal scheduler_ready : std_logic;
 signal previous_offset : natural range 0 to 30;
 signal fallback_due : std_logic;
 signal fallback_cells : natural range 2 to 4 := 2;
begin
 active<=action and not failed and not af and not ef;
 byte_ready<=br and active;
 fault<=failed or af or ef;
 done<=drained and empty and active and not rst;
 adapter: entity work.swim_mfm_lookahead generic map(EMIT_ANCHOR=>true)
 port map(clk,rst,active,byte_valid,mark,finish,data_in,br,pr,pv,a,b,drained,af,first,fallback_due,fallback_cells);
 engine: entity work.swim_write_engine generic map(REGISTER_INTERVAL=>true)
 port map(clk,rst,active,tick,pv,late_normal,time0,early_normal,time1,a,b,width_ticks,pr,pulse,ef,empty,first,elapsed_ticks,scheduler_ready,previous_offset);
 -- Earliest possible compensated deadline; reserve four effective ticks.
 process(all)
 variable nominal, earliest : integer;
 begin
 fallback_due <= '0';
 if scheduler_ready='1' and active='1' and not is_x(time0 & time1 & early_normal) then
 nominal := to_integer(unsigned(time1))+4+(fallback_cells-2)*(to_integer(unsigned(time0))+4);
 earliest := nominal+2*to_integer(unsigned(early_normal(7 downto 4)))-previous_offset;
 if integer(elapsed_ticks)+4 >= earliest then fallback_due <= '1'; end if;
 end if;
 end process;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif af='1' or ef='1' then failed<='1'; end if;
 end if;
 end process;
end;
