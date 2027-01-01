library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_correction_path is
 port(clk,reset,enable,fclk,rddata_n,mark_valid,mark_match:in std_logic;
 params:in std_logic_vector(127 downto 0);
 even_correction,odd_correction:out unsigned(7 downto 0);
 ready:out std_logic);
end;
architecture rtl of swim_correction_path is
 signal v,minimum:std_logic;
 signal n,minimum_low,minimum_high:natural range 0 to 2047;
 signal low_q,high_q:natural range 0 to 2047 := 0;
 signal mult,mult_q:unsigned(7 downto 0);
begin
 decode:entity work.swim_correction_params port map(params,minimum_low,minimum_high,mult);
 measure:entity work.swim_flux_interval port map(clk,reset,enable,fclk,rddata_n,v,n);
 -- Register decoded thresholds before the interval comparator.
 process(clk) begin
  if rising_edge(clk) then
   low_q<=minimum_low; high_q<=minimum_high; mult_q<=mult;
  end if;
 end process;
 minimum<='1' when n>=low_q and n<=high_q else '0';
 acquire:entity work.swim_correction_acquire port map(clk,reset,enable,v,minimum,mark_valid,mark_match,n,mult_q,even_correction,odd_correction,ready);
end;
