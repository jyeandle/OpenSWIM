library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_csls_compare_pipe is
 port(clk,reset,enable,valid:in std_logic;
 minimum: in natural range 0 to 261;
 first_extension,normal_extension,repeat_extension:in natural range 0 to 259;
 csls:in std_logic_vector(7 downto 0);
 interval:in natural range 0 to 2047;
 result_valid:out std_logic;
 normal_cells,corrected_cells:out natural range 0 to 4;
 normal_narrow,normal_wide,corrected_narrow,corrected_wide,changed,error_changed:out std_logic);
end;
architecture rtl of swim_csls_compare_pipe is
 signal v0,v1:std_logic:='0';
 signal a: natural range 0 to 261;
 signal b: natural range 0 to 520;
 signal e,f,g:natural range 0 to 259;
 signal x0,x1:natural range 0 to 2047;
 signal a1,b1,c1,d1,c2,d2:natural range 0 to 1038;
 function classify(x,a,b,c,d:natural) return natural is
 begin
 if x<a or x>=d then return 0;
 elsif x<b then return 2;
 elsif x<c then return 3;
 else return 4; end if;
 end;
begin
 process(clk)
 variable n,k:natural range 0 to 4;
 variable nn,nw,cw:std_logic;
 begin
 if rising_edge(clk) then
 result_valid<='0';
 if reset='1' or enable='0' then
 v0<='0'; v1<='0';
 else
 v0<=valid; v1<=v0; result_valid<=v1;
 if valid='1' then
 a<=minimum; b<=minimum+first_extension;
 e<=normal_extension; f<=to_integer(unsigned(csls))+4; g<=repeat_extension; x0<=interval;
 end if;
 if v0='1' then
 a1<=a; b1<=b; c1<=b+e; d1<=b+e+g; c2<=b+f; d2<=b+f+g; x1<=x0;
 end if;
 if v1='1' then
 n:=classify(x1,a1,b1,c1,d1); k:=classify(x1,a1,b1,c2,d2);
 nn:='0'; nw:='0'; cw:='0';
 if x1<a1 then nn:='1'; end if;
 if x1>=d1 then nw:='1'; end if;
 if x1>=d2 then cw:='1'; end if;
 normal_cells<=n; corrected_cells<=k;
 normal_narrow<=nn; corrected_narrow<=nn; normal_wide<=nw; corrected_wide<=cw;
 changed<='0'; if n/=k then changed<='1'; end if;
 error_changed<=nw xor cw;
 end if;
 end if;
 end if;
 end process;
end;
