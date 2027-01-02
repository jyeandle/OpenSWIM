library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_correction_acquire is end;
architecture test of tb_correction_acquire is
 signal clk:std_logic:='0';
 signal rst,en,iv,mi,mv,mm,ready:std_logic:='0';
 signal n:natural range 0 to 2047:=64;
 signal e,o:unsigned(7 downto 0);
 signal mult:unsigned(7 downto 0):=to_unsigned(64,8);
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_correction_acquire generic map(8) port map(clk,rst,en,iv,mi,mv,mm,n,mult,e,o,ready);
 process
 function expected(v,m:natural) return unsigned is
  variable q:natural;
 begin
  q:=(32*v*m)/512;
  if q<193 then q:=193; elsif q>448 then q:=448; end if;
  return to_unsigned(q mod 256,8);
 end;
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure sample(v:natural; short:std_logic) is begin n<=v; mi<=short; iv<='1'; tick; iv<='0'; end;
 begin
 rst<='1'; tick; rst<='0'; en<='1'; tick;
 for attempt in 0 to 1 loop
 for i in 0 to 63 loop
 if i mod 2=0 then sample(64,'1'); else sample(66,'1'); end if;
 assert ready='0' severity failure;
 end loop;
 sample(96,'0'); assert ready='0' severity failure;
 mv<='1'; if attempt=1 then mm<='1'; end if; tick; mv<='0';
 if attempt=0 then assert ready='0' severity failure; end if;
 end loop;
 assert ready='1' and e=0 and o=8 severity failure;
 en<='0'; tick; assert ready='0' and e=0 and o=8 severity failure;
 en<='1'; tick;
 for i in 0 to 63 loop
 if i mod 2=0 then sample(48,'1'); else sample(96,'1'); end if;
 end loop;
 sample(100,'0'); mv<='1'; mm<='1'; tick; mv<='0';
 assert ready='1' and e=193 and o=128 report "correction encoding boundary" severity failure;
 en<='0'; tick; assert e=193 and o=128 severity failure;
 rst<='1'; tick; assert e=0 and o=0 and ready='0' severity failure;
 rst<='0'; en<='1'; tick;
 for i in 0 to 63 loop
 mv<='1'; mm<='1'; sample(64,'1');
 assert ready='0' report "premature mark accepted" severity failure;
 end loop;
 mm<='0'; sample(96,'0'); mv<='0';
 assert ready='0' report "simultaneous invalid mark accepted" severity failure;
 for i in 0 to 63 loop sample(64,'1'); end loop;
 mv<='1'; mm<='1'; sample(96,'0'); mv<='0';
 assert ready='1' and e=0 and o=0 report "simultaneous valid mark lost" severity failure;
 en<='0'; tick; en<='1'; tick;
 for i in 0 to 63 loop sample(64,'1'); end loop;
 sample(96,'0');
 for i in 1 to 8 loop tick; end loop;
 mv<='1'; mm<='1'; tick; mv<='0';
 assert ready='0' report "stale mark accepted" severity failure;
 for i in 0 to 63 loop sample(64,'1'); end loop;
 sample(96,'0'); for i in 1 to 7 loop tick; end loop;
 mv<='1'; mm<='1'; tick; mv<='0';
 assert ready='1' report "last eligible mark lost" severity failure;
 -- Characterize all output encodings for the current provisional MULT=64
 -- arithmetic: even sum=8*k, odd sum=8*k+7; both truncate to k.
 for k in 193 to 448 loop
  en<='0'; tick; en<='1'; tick;
  for i in 0 to 31 loop
   if i< (8*k) mod 32 then sample((8*k)/32+1,'1'); else sample((8*k)/32,'1'); end if;
   if i< (8*k+7) mod 32 then sample((8*k+7)/32+1,'1'); else sample((8*k+7)/32,'1'); end if;
  end loop;
  mv<='1'; mm<='1'; sample(96,'0'); mv<='0';
  assert ready='1' and e=to_unsigned(k mod 256,8) and o=to_unsigned(k mod 256,8)
    report "MULT encoding or truncation mismatch" severity failure;
 end loop;
 -- Sweep every MULT byte with independent interval banks, including
 -- full accumulator capacity (32*2047=65504).
 for m in 0 to 255 loop
  for bank in 0 to 2 loop
   en<='0'; tick; mult<=to_unsigned(m,8); en<='1'; tick;
   for i in 0 to 31 loop
    case bank is
     when 0 => sample(63,'1'); sample(65,'1');
     when 1 => sample(0,'1'); sample(2047,'1');
     when others => sample(2047,'1'); sample(2047,'1');
    end case;
   end loop;
   mv<='1'; mm<='1'; sample(96,'0'); mv<='0';
   assert ready='1' severity failure;
   case bank is
    when 0 => assert e=expected(63,m) and o=expected(65,m) severity failure;
    when 1 => assert e=expected(0,m) and o=expected(2047,m) severity failure;
    when others => assert e=expected(2047,m) and o=expected(2047,m) severity failure;
   end case;
  end loop;
 end loop;
 -- Named platform candidates, not hardware-verified correction semantics.
 for platform in 0 to 1 loop
  en<='0'; tick;
  if platform=0 then mult<=to_unsigned(65,8); else mult<=to_unsigned(71,8); end if;
  en<='1'; tick;
  for i in 0 to 31 loop
   if platform=0 then sample(62,'1'); sample(63,'1');
   else sample(57,'1'); sample(58,'1'); end if;
  end loop;
  mv<='1'; mm<='1'; sample(96,'0'); mv<='0';
  assert ready='1' severity failure;
  if platform=0 then assert e=x"FB" and o=x"FF" report "Mac MULT candidate" severity failure;
  else assert e=x"FC" and o=x"01" report "Apple II MULT candidate" severity failure; end if;
 end loop;
 report "REGRESSION_PASS" severity note; finish; wait;
 end process;
end;
