library ieee;
use ieee.std_logic_1164.all;
entity swim_flux_interval is
 port(clk,reset,enable,fclk,rddata_n:in std_logic;
 interval_valid:out std_logic;
 interval:out natural range 0 to 2047);
end;
architecture rtl of swim_flux_interval is
 signal f1,f2,fl:std_logic:='0';
 signal r1,r2,rl:std_logic:='1';
 signal seen:std_logic:='0';
 signal elapsed:natural range 0 to 2047:=0;
begin
 process(clk)
 variable n:natural range 0 to 2047;
 begin
 if rising_edge(clk) then
 interval_valid<='0';
 if reset='1' then
 f1<='0'; f2<='0'; fl<='0'; r1<='1'; r2<='1'; rl<='1';
 seen<='0'; elapsed<=0; interval<=0;
 else
 f1<=fclk; f2<=f1; fl<=f2;
 r1<=rddata_n; r2<=r1; rl<=r2;
 if enable='0' then seen<='0'; elapsed<=0; interval<=0;
 else
 n:=elapsed;
 if f2/=fl and n<2047 then n:=n+1; end if;
 if rl='1' and r2='0' then
 if seen='1' then interval<=n; interval_valid<='1'; end if;
 seen<='1'; n:=0;
 end if;
 elapsed<=n;
 end if;
 end if;
 end if;
 end process;
end;
