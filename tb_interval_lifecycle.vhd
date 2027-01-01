library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_interval_lifecycle is end;
architecture test of tb_interval_lifecycle is
 signal clk:std_logic:='0';
 signal rst,en,fl,cap,res,ca,ra,p,o,c,tp,tover,m,v:std_logic:='0';
 signal ci,ri:std_logic_vector(7 downto 0);
 signal duration:natural range 0 to 259;
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_interval_lifecycle port map(clk,rst,en,fl,cap,res,ca,ra,p,o,ci,ri);
 tagged:entity work.swim_csls_tagged port map(clk,rst,en,fl,ca,'1',ra,'1','0',ci,ri,x"3B571B9719192F2F1B1B18182E2E4118",c,tp,tover,m,v,duration);
 process
 variable held,accept_c,accept_r,active,prior_c:boolean:=false;
 variable seq,id:natural range 0 to 255:=0;
 variable bits:unsigned(4 downto 0);
 procedure check_step(x:natural) is
 begin
 bits:=to_unsigned(x,5);
 rst<=bits(4); en<=bits(3); fl<=bits(2); cap<=bits(1); res<=bits(0);
 wait for 1 ns;
 active:=bits(4)='0' and bits(3)='1' and bits(2)='0';
 accept_r:=active and bits(0)='1' and held;
 accept_c:=active and bits(1)='1' and (not held or accept_r);
 assert (ca='1')=accept_c and (ra='1')=accept_r severity failure;
 assert (o='1')=(active and bits(1)='1' and held and not accept_r) severity failure;
 assert unsigned(ci)=seq and unsigned(ri)=id severity failure;
 wait until rising_edge(clk); wait for 1 ns;
 if bits(4)='1' then seq:=0; id:=0; held:=false;
 elsif not active then held:=false;
 else
 if accept_r then held:=false; end if;
 if accept_c then held:=true; id:=seq; seq:=(seq+1) mod 256; end if;
 end if;
 assert (p='1')=held and p=tp and m='0' and tover='0' severity failure;
 assert (c='1')=accept_r severity failure;
 assert (v='1')=(active and prior_c) severity failure;
 if v='1' then assert duration=31 severity failure; else assert duration=0 severity failure; end if;
 prior_c:=accept_r;
 end;
 begin
 check_step(16);
 for i in 0 to 31 loop
 for j in 0 to 31 loop
 for k in 0 to 31 loop
 check_step(16); check_step(i); check_step(j); check_step(k);
 end loop;
 end loop;
 end loop;
 check_step(16); check_step(10);
 for i in 0 to 511 loop check_step(11); end loop;
 check_step(9); check_step(8); check_step(12); check_step(9);
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
