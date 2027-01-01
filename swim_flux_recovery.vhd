library ieee;
use ieee.std_logic_1164.all;
entity swim_flux_recovery is
 generic(CELL_CYCLES : positive := 96; ACTIVE_LOW : boolean := true; TRACK_CENTER : boolean := false);
 port(clk, reset, enable, read_pin : in std_logic;
      bit_tick, channel_bit, collision : out std_logic);
end;
architecture rtl of swim_flux_recovery is
 signal s1,s2,last : std_logic := '0';
 signal phase : natural range 0 to CELL_CYCLES-1 := 0;
 signal seen : std_logic := '0';
 constant CENTER : natural := CELL_CYCLES/2;
begin
 assert CELL_CYCLES >= 8 severity failure;
 process(clk)
 variable edge : boolean;
 variable p : natural range 0 to CELL_CYCLES-1;
 begin
 if rising_edge(clk) then
 s1<=not read_pin when ACTIVE_LOW else read_pin;
 s2<=s1; last<=s2;
 bit_tick<='0'; collision<='0';
 edge:=s2='1' and last='0';
 if reset='1' or enable='0' then
 phase<=0; seen<='0'; channel_bit<='0';
 else
 p:=phase;
 if edge then
 if seen='1' then collision<='1'; end if;
 seen<='1';
 -- bounded one-cycle phase correction toward cell center
 if TRACK_CENTER and seen='0' then p:=CENTER;
 elsif phase<CENTER then p:=phase+1;
 elsif phase>CENTER then p:=phase-1; end if;
 end if;
 if p=CELL_CYCLES-1 then
 phase<=0; bit_tick<='1';
 if edge or seen='1' then channel_bit<='1'; else channel_bit<='0'; end if;
 seen<='0';
 else phase<=p+1; end if;
 end if;
 end if;
 end process;
end;
