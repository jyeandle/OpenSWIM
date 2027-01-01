library ieee;
use ieee.std_logic_1164.all;
use std.env.all;
entity tb_csls_event is end;
architecture test of tb_csls_event is
 signal clk:std_logic:='0';
 signal rst,en,flush,cap,a,res,rv,r,c,p,o:std_logic:='0';
 signal params:std_logic_vector(127 downto 0):=x"3B571B9719192F2F1B1B18182E2E4118";
 signal params_q:std_logic_vector(127 downto 0):=(others=>'0');
 signal cv:std_logic;
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_csls_event port map(clk,rst,en,flush,cap,a,res,rv,r,c,p,o);
 -- Experimental resolution-edge parameter snapshot, aligned with c.
 process(clk) begin
  if rising_edge(clk) then
   if rst='1' or en='0' or flush='1' then params_q<=(others=>'0');
   elsif res='1' then params_q<=params; end if;
  end if;
 end process;
 comp:entity work.swim_csls_compensation port map(clk,rst,en and not flush,c,'1','0',params_q,cv,duration);
 process
 procedure tick(ec,ep,eo:std_logic) is
 begin wait until rising_edge(clk); wait for 1 ns;
 assert c=ec and p=ep and o=eo report "CSLS association mismatch" severity failure;
 end;
 begin
 rst<='1'; tick('0','0','0'); rst<='0'; en<='1';
 res<='1'; rv<='1'; tick('0','0','0');
 res<='0'; cap<='1'; a<='1'; tick('0','1','0');
 a<='0'; tick('0','1','1');
 res<='1'; tick('1','1','0');
 cap<='0'; tick('0','0','0');
 res<='0'; cap<='1'; a<='1'; tick('0','1','0');
 cap<='0'; res<='1'; rv<='0'; tick('0','0','0');
 rv<='1'; tick('0','0','0');
 for k in 0 to 2 loop
  res<='0'; cap<='1'; a<='1'; tick('0','1','0');
  res<='1';
  case k is
   when 0=>rst<='1';
   when 1=>en<='0';
   when others=>flush<='1';
  end case;
  tick('0','0','0');
  rst<='0'; en<='1'; flush<='0'; cap<='0';
  tick('0','0','0');
 end loop;
 -- A registered correction reaches the compensation stage next cycle.
 res<='0'; cap<='1'; a<='1'; tick('0','1','0');
 cap<='0'; res<='1'; tick('1','0','0');
 assert cv='0' severity failure;
 res<='0'; tick('0','0','0');
 assert cv='1' and duration=31 severity failure;
 tick('0','0','0'); assert cv='0' and duration=0 severity failure;
 -- Cancel an in-flight correction with each control independently.
 for k in 0 to 2 loop
  cap<='1'; tick('0','1','0');
  cap<='0'; res<='1'; tick('1','0','0');
  res<='0';
  case k is
   when 0=>rst<='1';
   when 1=>en<='0';
   when others=>flush<='1';
  end case;
  tick('0','0','0'); assert cv='0' and duration=0 severity failure;
  rst<='0'; en<='1'; flush<='0';
  tick('0','0','0'); assert cv='0' and duration=0 severity failure;
 end loop;
 -- Consecutive corrections with distinct resolution-time parameters.
 cap<='1'; res<='0'; a<='1'; tick('0','1','0');
 params(63 downto 56)<=x"00"; res<='1'; tick('1','1','0');
 params(63 downto 56)<=x"FF"; cap<='0'; tick('1','0','0');
 assert cv='1' and duration=4 report "first parameter association" severity failure;
 params(63 downto 56)<=x"55"; res<='0'; tick('0','0','0');
 assert cv='1' and duration=259 report "second parameter association" severity failure;
 tick('0','0','0'); assert cv='0' and duration=0 severity failure;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
