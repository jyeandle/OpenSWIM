library ieee;
use ieee.std_logic_1164.all;
-- Byte-stream adapter. Producer must hold byte and mark until byte_ready.
-- First transition is an anchor; final transition uses normal (equal interval) lookahead.
entity swim_mfm_lookahead is
 generic(EMIT_ANCHOR : boolean := false);
 port(clk,rst,action,byte_valid,mark,finish : in std_logic;
      data_in : in std_logic_vector(7 downto 0);
      byte_ready : out std_logic;
      pair_ready : in std_logic;
      pair_valid : out std_logic;
      previous_cells,next_cells : out natural range 2 to 4;
      done,fault : out std_logic;
      first : out std_logic := '0';
      fallback_due : in std_logic := '0';
      fallback_cells : out natural range 2 to 4 := 2);
end;
architecture rtl of swim_mfm_lookahead is
 signal encoded,word_reg : std_logic_vector(15 downto 0);
 signal prev_data,last_data : std_logic := '0';
 signal bits : natural range 0 to 16 := 0;
 signal gap : natural range 0 to 5 := 0;
 signal anchored,have_gap,pending,ending,finished,failed : std_logic := '0';
 signal initial_pair : std_logic := '0';
 signal prior,a,b : natural range 2 to 4 := 2;
begin
 enc: entity work.swim_mfm_encoder port map(data_in,prev_data,mark,encoded,last_data);
 byte_ready <= '1' when action='1' and rst='0' and bits=0 and ending='0' and failed='0' and finish='0' else '0';
 pair_valid <= pending and action and not rst and not failed;
 fallback_cells<=prior;
 first<=initial_pair; previous_cells<=a; next_cells<=b; done<=finished; fault<=failed;
 process(clk) variable n : natural range 0 to 6;
 begin
 if rising_edge(clk) then
 if rst='1' or action='0' then
 initial_pair<='0'; bits<=0; gap<=0; anchored<='0'; have_gap<='0'; pending<='0'; ending<='0'; finished<='0'; failed<='0'; prev_data<='0';
 elsif failed='0' then
 if finish='1' then ending<='1'; end if;
 if pending='1' and pair_ready='1' then pending<='0'; end if;
 if byte_valid='1' and byte_ready='1' then
 word_reg<=encoded; bits<=16; prev_data<=last_data;
 elsif fallback_due='1' and pending='0' and have_gap='1' and ((ending='0' and finish='0') or bits>0) then
 -- Resolve the deadline before scanning additional encoded bits.
 -- Preserve word_reg, bits, gap and prev_data for subsequent processing.
 initial_pair<='0'; a<=prior; b<=prior; pending<='1'; have_gap<='0';
 elsif bits>0 and pending='0' then
 word_reg<=word_reg(14 downto 0)&'0'; bits<=bits-1;
 n:=gap+1;
 if word_reg(15)='1' then
 gap<=0;
 if anchored='0' then anchored<='1';
 if EMIT_ANCHOR then a<=2; b<=2; initial_pair<='1'; pending<='1'; end if;
 elsif n<2 or n>4 then failed<='1';
 else
 if have_gap='1' then initial_pair<='0'; a<=prior; b<=n; pending<='1'; end if;
 prior<=n; have_gap<='1';
 end if;
 elsif anchored='1' then
 if n>4 then failed<='1'; else gap<=n; end if;
 end if;

 elsif ending='1' and bits=0 and pending='0' and finished='0' then
 if have_gap='1' then initial_pair<='0'; a<=prior; b<=prior; pending<='1'; have_gap<='0';
 else finished<='1'; end if;
 end if;
 end if;
 end if;
 end process;
end;
