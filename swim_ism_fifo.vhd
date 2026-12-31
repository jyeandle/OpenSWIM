library ieee;
use ieee.std_logic_1164.all;
entity swim_ism_fifo is
 port(clk, reset, clear, push, pop : in std_logic;
      din : in std_logic_vector(8 downto 0);
      dout : out std_logic_vector(8 downto 0);
      count : out natural range 0 to 2;
      overflow, underflow : out std_logic);
end;
architecture rtl of swim_ism_fifo is
 signal a,b : std_logic_vector(8 downto 0);
 signal n : natural range 0 to 2 := 0;
begin
 count <= n; dout <= a when n/=0 else (others=>'0');
 process(clk)
 variable k : natural range 0 to 2;
 variable x,y : std_logic_vector(8 downto 0);
 begin
 if rising_edge(clk) then
 overflow<='0'; underflow<='0';
 if reset='1' or clear='1' then n<=0; a<=(others=>'0'); b<=(others=>'0');
 else
 k:=n; x:=a; y:=b;
 if pop='1' then
 if k=0 then underflow<='1'; else x:=y; k:=k-1; end if;
 end if;
 if push='1' then
 case k is
 when 0 => x:=din; k:=1;
 when 1 => y:=din; k:=2;
 when 2 => overflow<='1';
 end case;
 end if;
 a<=x; b<=y; n<=k;
 end if;
 end if;
 end process;
end;
