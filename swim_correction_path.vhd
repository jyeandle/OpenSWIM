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
 signal mult:unsigned(7 downto 0);
begin
 decode:entity work.swim_correction_params port map(params,minimum_low,minimum_high,mult);
 measure:entity work.swim_flux_interval port map(clk,reset,enable,fclk,rddata_n,v,n);
 minimum<='1' when n>=minimum_low and n<=minimum_high else '0';
 acquire:entity work.swim_correction_acquire port map(clk,reset,enable,v,minimum,mark_valid,mark_match,n,mult,even_correction,odd_correction,ready);
end;
