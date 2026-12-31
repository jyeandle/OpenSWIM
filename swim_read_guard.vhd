library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_read_guard is
 port(clk,rst,dev_n,enabled,selected,ready,complete,read_ack : in std_logic;
      generation : in unsigned(31 downto 0); ack : out std_logic);
end;
architecture rtl of swim_read_guard is
 signal prev : std_logic := '1';
 signal busy, valid : std_logic := '0';
 signal token : unsigned(31 downto 0) := (others=>'0');
begin
 ack <= read_ack and complete and busy and valid and enabled when token=generation else '0';
 process(clk) begin
 if rising_edge(clk) then
  prev<=dev_n;
  if rst='1' then prev<='1'; busy<='0'; valid<='0'; token<=(others=>'0');
  else
   if complete='1' then busy<='0'; valid<='0'; end if;
   if prev='1' and dev_n='0' and (busy='0' or complete='1') then
    busy<='1'; valid<=enabled and selected and ready; token<=generation;
   end if;
   if enabled='0' then valid<='0'; end if;
  end if;
 end if;
 end process;
end;
