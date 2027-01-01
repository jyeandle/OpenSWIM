library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- One outstanding interval. Resolver must discard its own in-flight
-- work on flush/reset/disable; identifiers are not session epochs.
entity swim_interval_lifecycle is
 port(clk,reset,enable,flush,capture,resolve: in std_logic;
      capture_accept,resolve_accept,pending,overflow: out std_logic;
      capture_id,resolve_id: out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_interval_lifecycle is
 signal seq,held_id:unsigned(7 downto 0):=(others=>'0');
 signal held,ca,ra,active:std_logic:='0';
begin
 active<=enable and not reset and not flush;
 ra<=active and resolve and held;
 ca<=active and capture and (not held or ra);
 capture_accept<=ca;
 resolve_accept<=ra;
 pending<=held;
 overflow<=active and capture and held and not ra;
 capture_id<=std_logic_vector(seq);
 resolve_id<=std_logic_vector(held_id);
 process(clk) begin
  if rising_edge(clk) then
   if reset='1' then
    seq<=(others=>'0'); held_id<=(others=>'0'); held<='0';
   elsif enable='0' or flush='1' then
    held<='0';
   else
    if ra='1' then held<='0'; end if;
    if ca='1' then
     held<='1'; held_id<=seq; seq<=seq+1;
    end if;
   end if;
  end if;
 end process;
end;
