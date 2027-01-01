library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Fixed latency experimental resolver; input snapshot must remain stable.
entity swim_transition_resolve_pipe is
 port(clk,reset,enable,submit:in std_logic;
 params:in std_logic_vector(127 downto 0);
 previous_long:in std_logic;
 current_interval,following_interval:in natural range 0 to 2047;
 valid:out std_logic; cells:out natural range 0 to 4;
 resolved,ambiguous,invalid:out std_logic;
 consistent_short,consistent_long:out std_logic:='0');
end;
architecture rtl of swim_transition_resolve_pipe is
 type bounds is array(0 to 3) of unsigned(10 downto 0);
 type counts is array(0 to 3) of natural range 0 to 4;
 type bytes is array(0 to 3) of unsigned(10 downto 0);
 signal a,b,c,d:bounds;
 signal s,l:bytes;
 signal base,rpt:unsigned(10 downto 0);
 signal cur,nxt:counts;
 signal x,y:unsigned(10 downto 0);
 signal hist:std_logic;
 signal v:std_logic_vector(3 downto 0):=(others=>'0');
 function u(p:std_logic_vector(7 downto 0)) return unsigned is
 begin return resize(unsigned(p),11); end;
 function classify(x,a,b,c,d:unsigned(10 downto 0)) return natural is
 begin
 if x<a then return 0; elsif x<b then return 2;
 elsif x<c then return 3; elsif x<d then return 4; else return 0; end if;
 end;
 function agrees(n:natural; hypothesis:natural) return boolean is
 begin return n>0 and ((n>2 and hypothesis=1) or (n=2 and hypothesis=0)); end;
begin
 process(clk)
 variable idx,h0,h1:natural range 0 to 3;
 variable k0,k1:boolean;
 begin
 if rising_edge(clk) then
 consistent_short<='0'; consistent_long<='0';
 valid<='0'; resolved<='0'; ambiguous<='0'; invalid<='0'; cells<=0;
 if reset='1' or enable='0' then v<=(others=>'0');
 else
 v<=v(2 downto 0)&submit;
 if submit='1' then
 base<=u(params(7 downto 0))+6; rpt<=u(params(55 downto 48))+4;
 s<=(u(params(31 downto 24))+4,u(params(23 downto 16))+4,u(params(79 downto 72))+4,u(params(71 downto 64))+4);
 l<=(u(params(47 downto 40))+4,u(params(39 downto 32))+4,u(params(95 downto 88))+4,u(params(87 downto 80))+4);
 x<=to_unsigned(current_interval,11); y<=to_unsigned(following_interval,11); hist<=previous_long;
 end if;
 if v(0)='1' then
 for i in 0 to 3 loop
 a(i)<=base; b(i)<=base+s(i); c(i)<=base+s(i)+l(i); d(i)<=base+s(i)+l(i)+rpt;
 end loop;
 end if;
 if v(1)='1' then
 for i in 0 to 3 loop
 cur(i)<=classify(x,a(i),b(i),c(i),d(i));
 nxt(i)<=classify(y,a(i),b(i),c(i),d(i));
 end loop;
 end if;
 if v(2)='1' then
 idx:=0; if hist='1' then idx:=2; end if;
 h0:=0; if cur(idx)>2 then h0:=2; end if;
 h1:=0; if cur(idx+1)>2 then h1:=2; end if;
 k0:=cur(idx)>0 and (agrees(nxt(h0),0) or agrees(nxt(h0+1),0));
 k1:=cur(idx+1)>0 and (agrees(nxt(h1),1) or agrees(nxt(h1+1),1));
 valid<='1';
 if k0 then consistent_short<='1'; end if;
 if k1 then consistent_long<='1'; end if;
 if k0 and k1 then
 if cur(idx)=cur(idx+1) then cells<=cur(idx); resolved<='1'; else ambiguous<='1'; end if;
 elsif k0 then cells<=cur(idx); resolved<='1';
 elsif k1 then cells<=cur(idx+1); resolved<='1';
 else invalid<='1'; end if;
 end if;
 end if;
 end if;
 end process;
end;
