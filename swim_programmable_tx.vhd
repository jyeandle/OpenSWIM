library ieee;
use ieee.std_logic_1164.all;
entity swim_programmable_tx is
 generic(SESSION_CRC_RESET : boolean := false);
 port(clk,rst,action,fclk,divide : in std_logic;
      data_in : in std_logic_vector(7 downto 0);
      valid,mark,crc_request : in std_logic;
      params : in std_logic_vector(127 downto 0);
      pop,pulse,fault,underrun,crc_ok : out std_logic;
      finish : in std_logic := '0';
      done : out std_logic := '0');
end;
architecture rtl of swim_programmable_tx is
 signal s1,s2,last,phase,tick : std_logic := '0';
 signal ready,bv,bm,accepted,failed,pending : std_logic := '0';
 signal crc,saved : std_logic_vector(15 downto 0);
 signal bd : std_logic_vector(7 downto 0);
 signal stage : natural range 0 to 1 := 0;
 signal watchdog : natural range 0 to 2048 := 0;
 signal session, intervals_ready : std_logic := '0';
 signal latched_params : std_logic_vector(127 downto 0);
 signal latched_divide : std_logic := '0';
 signal offer, enabled, closing, flush, drained : std_logic := '0';
 signal starved : std_logic := '0';
 signal crc_reset : std_logic;
begin
 -- Generic retained for interface compatibility; TX always resets when inactive.
 crc_reset <= rst or not action;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then session<='0'; intervals_ready<='0';
 elsif session='0' then latched_params<=params; latched_divide<=divide; session<='1'; intervals_ready<='0';
 else intervals_ready<='1'; end if;
 end if; end process;
 -- Both synchronized FCLK edges; divide by two selects alternate edges.
 process(clk) begin
 if rising_edge(clk) then
 s1<=fclk; s2<=s1; last<=s2; tick<='0';
 if rst='1' or action='0' then phase<='0';
 elsif s2/=last then
 phase<=not phase;
 if latched_divide='0' or phase='0' then tick<='1'; end if;
 end if;
 end if;
 end process;
 bv<=valid or pending when stage=0 else '1';
 bd<=saved(7 downto 0) when stage=1 else data_in when valid='1' else crc(15 downto 8);
 bm<=mark when stage=0 and valid='1' else '0';
 enabled<=action and intervals_ready and not rst and not starved and not failed;
 offer<=bv and enabled and not flush;
 accepted<=ready and offer;
 flush<=closing and not bv;
 done<=drained and enabled;
 pop<=accepted and valid when stage=0 else '0';
 crc_ok<='1' when crc=x"0000" else '0';
 c: entity work.swim_crc port map(clk,crc_reset,'0',pop,x"FFFF",data_in,crc);
 p: entity work.swim_mfm_write_pipeline generic map(REGISTER_INTERVALS=>true, BUFFER_DESCRIPTOR=>true, REGISTER_VALIDATION=>true, REGISTER_INPUT=>true, PREPARE_FIRST=>true, DEFER_HISTORY=>true) port map(clk,rst,action and intervals_ready and not starved,tick,offer,bm,flush,bd,latched_params(103 downto 96),latched_params(111 downto 104),latched_params(119 downto 112),latched_params(127 downto 120),2,ready,pulse,drained,failed);
 fault<=failed; underrun<=starved;
 process(clk) begin
 if rising_edge(clk) then
 if rst='1' or action='0' then pending<='0'; stage<=0; watchdog<=0; starved<='0'; closing<='0';
 else
 if finish='1' then closing<='1'; end if;
 if crc_request='1' and closing='0' then pending<='1'; end if;
 if accepted='1' then
 if stage=1 then stage<=0;
 elsif valid='0' then saved<=crc; stage<=1; pending<=crc_request and not closing; end if;
 end if;
 -- Conservative starvation watchdog, not original SWIM underrun timing.
 if closing='1' or ready='0' or bv='1' then watchdog<=0;
 elsif tick='1' and watchdog<2048 then watchdog<=watchdog+1;
 elsif watchdog=2048 then starved<='1'; end if;
 end if;
 end if;
 end process;
end;
