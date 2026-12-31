library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_programmable_sector is end;
architecture test of tb_programmable_sector is
 type bytes is array(0 to 517) of std_logic_vector(7 downto 0);
 function fixture return bytes is
 variable b: bytes;
 begin
 b(0 to 2):=(others=>x"A1"); b(3):=x"FB";
 for i in 0 to 511 loop b(i+4):=std_logic_vector(to_unsigned(i mod 256,8)); end loop;
 b(516):=x"9A"; b(517):=x"B4"; return b;
 end;
 constant b: bytes:=fixture;
 type positions is array(0 to 8287) of natural;
 type reference is record pos: positions; count: natural; end record;
 function transitions return reference is
 variable r: reference:=((others=>0),0);
 variable prev: std_logic:='0'; variable w: std_logic_vector(15 downto 0);
 begin
 for j in b'range loop
 for i in 7 downto 0 loop
 w(2*i+1):=not(prev or b(j)(i)); w(2*i):=b(j)(i); prev:=b(j)(i);
 end loop;
 if j<3 then w:=x"4489"; end if;
 for i in 15 downto 0 loop
 if w(i)='1' then r.pos(r.count):=16*j+15-i; r.count:=r.count+1; end if;
 end loop;
 end loop; return r;
 end;
 constant ref: reference:=transitions;
 function offset_at(i: natural) return natural is
 variable a,c: natural;
 begin
 if i=0 or i=ref.count-1 then return 14; end if;
 a:=ref.pos(i)-ref.pos(i-1); c:=ref.pos(i+1)-ref.pos(i);
 if a>2 and c=2 then return 18; elsif a=2 and c>2 then return 10; else return 14; end if;
 end;
 signal clk,fclk,rst,action,valid,mark,req,pop,pulse,fault,under,finish,done: std_logic:='0';
 signal data: std_logic_vector(7 downto 0):=x"00";
 signal seen: natural:=0;
begin
 clk<=not clk after 5 ns; fclk<=not fclk after 32 ns;
 dut: entity work.swim_programmable_tx port map(clk,rst,action,fclk,'0',data,valid,mark,req,x"3B571B97000000000000000000000000",pop,pulse,fault,under,open,finish,done);
 process
 variable last: time; variable expected: integer; variable start: time;
 begin
 wait until rising_edge(pulse);
 assert seen<ref.count report "extra transition" severity failure;
 if seen>0 then
 expected:=63+(integer(ref.pos(seen)-ref.pos(seen-1))-2)*31+integer(offset_at(seen))-integer(offset_at(seen-1));
 assert abs((now-last)-expected*32 ns)<=10 ns report "transition interval mismatch at " & integer'image(seen) severity failure;
 end if;
 last:=now; start:=now;
 wait until falling_edge(pulse);
 assert abs((now-start)-64 ns)<=10 ns report "pulse width mismatch" severity failure;
 seen<=seen+1;
 end process;
 process(clk) begin
 if rising_edge(clk) and action='1' then
 assert fault='0' and under='0' report "programmable sector fault or underrun" severity failure;
 end if;
 end process;
 process begin
 rst<='1'; wait until rising_edge(clk); wait for 1 ns; rst<='0'; action<='1'; valid<='1';
 for j in 0 to 515 loop
 data<=b(j); if j<3 then mark<='1'; else mark<='0'; end if;
 if j=515 then req<='1'; end if;
 loop wait until rising_edge(clk); exit when pop='1'; end loop;
 wait for 1 ns;
 end loop;
 valid<='0'; req<='0'; finish<='1';
 wait until done='1'; wait for 20 ns;
 assert seen=ref.count and pulse='0' report "transition count or drain mismatch" severity failure;
 report "REGRESSION_PASS" severity note; std.env.finish; wait;
 end process;
 process begin wait for 9.5 ms; assert false report "sector watchdog" severity failure; end process;
end;
