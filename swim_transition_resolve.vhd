library ieee;
use ieee.std_logic_1164.all;
-- Experimental conservative resolver; NOT the Apple MULT/CSLS machine.
entity swim_transition_resolve is
 port(params : in std_logic_vector(127 downto 0);
      previous_long : in std_logic;
      current_interval, following_interval : in natural range 0 to 2047;
      cells : out natural range 0 to 4;
      resolved, ambiguous, invalid : out std_logic);
end;
architecture rtl of swim_transition_resolve is
 type counts is array(0 to 1) of natural range 0 to 4;
 signal cur, nxt_s, nxt_l : counts;
 signal consistent : std_logic_vector(0 to 1);
 function long_flag(n : natural) return std_logic is
 begin if n>2 then return '1'; else return '0'; end if; end;
begin
 gen: for i in 0 to 1 generate
  constant assumed : std_logic := std_logic'val(i+2);
  signal history : std_logic;
 begin
  a: entity work.swim_transition_bounds port map(params,previous_long,assumed,current_interval,open,open,open,open,cur(i),open,open);
  history <= long_flag(cur(i));
  b: entity work.swim_transition_bounds port map(params,history,'0',following_interval,open,open,open,open,nxt_s(i),open,open);
  c: entity work.swim_transition_bounds port map(params,history,'1',following_interval,open,open,open,open,nxt_l(i),open,open);
  consistent(i) <= '1' when cur(i)>0 and ((nxt_s(i)>0 and long_flag(nxt_s(i))=assumed) or (nxt_l(i)>0 and long_flag(nxt_l(i))=assumed)) else '0';
 end generate;
 process(all) begin
  cells<=0; resolved<='0'; ambiguous<='0'; invalid<='0';
  case consistent is
   when "10" => cells<=cur(0); resolved<='1';
   when "01" => cells<=cur(1); resolved<='1';
   when "11" => if cur(0)=cur(1) then cells<=cur(0); resolved<='1'; else ambiguous<='1'; end if;
   when others => invalid<='1';
  end case;
 end process;
end;
