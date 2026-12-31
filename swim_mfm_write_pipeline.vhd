library ieee;
use ieee.std_logic_1164.all;
-- Experimental byte-to-pulse pipeline. Tick is externally supplied.
entity swim_mfm_write_pipeline is
 generic(REGISTER_INTERVALS : boolean := false; BUFFER_DESCRIPTOR : boolean := false; REGISTER_VALIDATION : boolean := false; REGISTER_INPUT : boolean := false; PREPARE_FIRST : boolean := false; DEFER_HISTORY : boolean := false);
 port(clk,rst,action,tick,byte_valid,mark,finish : in std_logic;
      data_in,late_normal,time0,early_normal,time1 : in std_logic_vector(7 downto 0);
      width_ticks : in natural range 1 to 255;
      byte_ready,pulse,done,fault : out std_logic);
end;
architecture rtl of swim_mfm_write_pipeline is
 signal active,br,pv,pr,first,drained,empty,af,ef,failed : std_logic := '0';
 signal a,b : natural range 2 to 4;
begin
 active<=action and not failed and not af and not ef;
 byte_ready<=br and active;
 fault<=failed or af or ef;
 done<=drained and empty and active and not rst;
 adapter: entity work.swim_mfm_lookahead generic map(EMIT_ANCHOR=>true)
 port map(clk,rst,active,byte_valid,mark,finish,data_in,br,pr,pv,a,b,drained,af,first);
 engine: entity work.swim_write_engine generic map(REGISTER_INTERVALS=>REGISTER_INTERVALS, BUFFER_DESCRIPTOR=>BUFFER_DESCRIPTOR, REGISTER_VALIDATION=>REGISTER_VALIDATION, REGISTER_INPUT=>REGISTER_INPUT,PREPARE_FIRST=>PREPARE_FIRST,DEFER_HISTORY=>DEFER_HISTORY)
 port map(clk,rst,active,tick,pv,late_normal,time0,early_normal,time1,a,b,width_ticks,pr,pulse,ef,empty,first);
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif af='1' or ef='1' then failed<='1'; end if;
 end if;
 end process;
end;
