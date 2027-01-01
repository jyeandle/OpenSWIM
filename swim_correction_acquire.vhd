library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Candidate acquisition controller. Scaling/rounding is provisional.
-- Interval units are half external FCLK periods.
entity swim_correction_acquire is
 generic(MARK_TIMEOUT_CLOCKS : positive := 4096);
 port(clk,reset,enable,interval_valid,minimum_interval,mark_valid,mark_match : in std_logic;
      interval : in natural range 0 to 2047;
      mult : in unsigned(7 downto 0);
      even_correction,odd_correction : out unsigned(7 downto 0);
      ready : out std_logic);
end;
architecture rtl of swim_correction_acquire is
 type state_t is (collect,await_nonminimum,await_mark,complete);
 signal state : state_t := collect;
 signal mark_age : natural range 0 to MARK_TIMEOUT_CLOCKS-1 := 0;
 signal count : natural range 0 to 63 := 0;
 signal even_sum,odd_sum : natural range 0 to 65504 := 0;
 function encode(s : natural; m : unsigned(7 downto 0)) return unsigned is
  variable product : unsigned(23 downto 0);
  variable scaled : unsigned(14 downto 0);
 begin
  product := to_unsigned(s,16)*m;
  scaled := product(23 downto 9);
  if scaled < 193 then return to_unsigned(193,8);
  elsif scaled > 448 then return to_unsigned(192,8);
  else return scaled(7 downto 0);
  end if;
 end;
begin
 ready <= '1' when state=complete else '0';
 process(clk)
 begin
 if rising_edge(clk) then
  if reset='1' then
   state<=collect; mark_age<=0; count<=0; even_sum<=0; odd_sum<=0;
   even_correction<=(others=>'0'); odd_correction<=(others=>'0');
  elsif enable='0' then
   state<=collect; mark_age<=0; count<=0; even_sum<=0; odd_sum<=0;
  else
   case state is
   when collect =>
    if interval_valid='1' then
     if minimum_interval='0' then count<=0; even_sum<=0; odd_sum<=0;
     else
      if count mod 2=0 then even_sum<=even_sum+interval; else odd_sum<=odd_sum+interval; end if;
      if count=63 then state<=await_nonminimum; else count<=count+1; end if;
     end if;
    end if;
   when await_nonminimum =>
    if interval_valid='1' and minimum_interval='0' then
     if mark_valid='0' then state<=await_mark; mark_age<=0;
     elsif mark_match='1' then
      even_correction<=encode(even_sum,mult); odd_correction<=encode(odd_sum,mult); state<=complete;
     else state<=collect; mark_age<=0; count<=0; even_sum<=0; odd_sum<=0; end if;
    end if;
   when await_mark =>
    if mark_valid='1' then
     if mark_match='1' then
      even_correction<=encode(even_sum,mult); odd_correction<=encode(odd_sum,mult); state<=complete;
     else state<=collect; mark_age<=0; count<=0; even_sum<=0; odd_sum<=0; end if;
    elsif mark_age=MARK_TIMEOUT_CLOCKS-1 then
     state<=collect; mark_age<=0; count<=0; even_sum<=0; odd_sum<=0;
    else mark_age<=mark_age+1;
    end if;
   when complete => null;
   end case;
  end if;
 end if;
 end process;
end;
