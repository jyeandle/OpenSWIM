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
 signal nominal2,nominal3,nominal4 : unsigned(9 downto 0) := (others=>'0');
 signal early_q,correction_q,threshold2,threshold3,threshold4,threshold : signed(10 downto 0) := (others=>'0');
 signal offset_q,offset_qq : natural range 0 to 30 := 0;
begin
 active<=action and not failed and not af and not ef;
 byte_ready<=br and active;
 fault<=failed or af or ef;
 done<=drained and empty and active and not rst;
 adapter: entity work.swim_mfm_lookahead generic map(EMIT_ANCHOR=>true)
 port map(clk,rst,active,byte_valid,mark,finish,data_in,br,pr,pv,a,b,drained,af,first,fallback_due,fallback_cells);
 engine: entity work.swim_write_engine generic map(REGISTER_INTERVAL=>true)
 port map(clk,rst,active,tick,pv,late_normal,time0,early_normal,time1,a,b,width_ticks,pr,pulse,ef,empty,first,elapsed_ticks,scheduler_ready,previous_offset);
 -- Precompute all intervals, then register compensation thresholds.
 -- Two additional preparation clocks are covered by a six-tick reserve.
 process(clk)
 variable x,y : unsigned(9 downto 0);
 begin
 if rising_edge(clk) then
 if not is_x(time0 & time1 & early_normal) then
 x:=resize(unsigned(time0),10);
 y:=resize(unsigned(time1),10);
 nominal2<=y+4;
 nominal3<=y+x+8;
 nominal4<=y+shift_left(x,1)+12;
 early_q<=signed(resize(unsigned(early_normal(7 downto 4)&'0'),11));
 end if;
 correction_q<=early_q-to_signed(previous_offset,11);
 threshold2<=signed(resize(nominal2,11))+correction_q;
 threshold3<=signed(resize(nominal3,11))+correction_q;
 threshold4<=signed(resize(nominal4,11))+correction_q;
 offset_q<=previous_offset;
 offset_qq<=offset_q;
 end if;
 end process;
 with fallback_cells select threshold <= threshold2 when 2, threshold3 when 3, threshold4 when others;
 fallback_due <= '1' when scheduler_ready='1' and active='1' and offset_qq=previous_offset
 and not is_x(time0 & time1 & early_normal)
 and to_signed(elapsed_ticks,11)+6 >= threshold else '0';
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then failed<='0';
 elsif af='1' or ef='1' then failed<='1'; end if;
 end if;
 end process;
end;
