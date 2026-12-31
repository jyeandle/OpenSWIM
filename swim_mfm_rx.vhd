library ieee;
use ieee.std_logic_1164.all;
entity swim_mfm_rx is
 port(clk, reset, enable, bit_tick, channel_bit : in std_logic;
      data_out : out std_logic_vector(7 downto 0);
      valid, mark : out std_logic);
end;
architecture rtl of swim_mfm_rx is
 signal sh : std_logic_vector(15 downto 0) := (others=>'0');
 signal locked : std_logic := '0';
 signal count : natural range 0 to 15 := 0;
 signal seen : natural range 0 to 16 := 0;
begin
 process(clk) variable w:std_logic_vector(15 downto 0); begin
 if rising_edge(clk) then
 valid<='0'; mark<='0';
 if reset='1' or enable='0' then sh<=(others=>'0'); locked<='0'; count<=0; seen<=0; data_out<=(others=>'0');
 elsif bit_tick='1' then
 w:=sh(14 downto 0)&channel_bit; sh<=w;
 if seen<16 then seen<=seen+1; end if;
 -- Search all bit phases only during acquisition. Once locked,
 -- recognize marks only at the established word boundary.
 if seen>=15 and (locked='0' or count=15) and (w=x"4489" or w=x"5224") then
 locked<='1'; count<=0; valid<='1'; mark<='1';
 if w=x"4489" then data_out<=x"A1"; else data_out<=x"C2"; end if;
 elsif locked='1' then
 if count=15 then
 count<=0; valid<='1';
 for i in 0 to 7 loop data_out(i)<=w(2*i); end loop;
 else count<=count+1; end if;
 end if;
 end if;
 end if;
 end process;
end;
