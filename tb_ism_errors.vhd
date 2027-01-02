library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_ism_errors is end;
architecture test of tb_ism_errors is
 signal sel:std_logic:='1';
 signal push,pop:std_logic:='0';
 signal enter,we:std_logic:='0';
 signal di,mode:std_logic_vector(7 downto 0):=x"00";
 signal clk,rst,st:std_logic:='0';
 signal a:std_logic_vector(3 downto 0):=x"A";
 signal dout,errors:std_logic_vector(7 downto 0):=x"00";
begin
 clk<=not clk after 5 ns;
 dut:entity work.swim_ism_registers port map(clk=>clk,reset=>rst,selected=>sel,access_strobe=>st,enter_ism=>enter,address=>a,data_in=>di,data_out=>dout,rx_push=>push,rx_mark=>'0',tx_pop=>pop,sense=>'0',rddata=>'0',crc_ok=>'1',write_error=>we,rx_data=>x"00",external_errors=>errors,tx_data=>open,tx_mark=>open,tx_valid=>open,crc_request=>open,fifo_init=>open,exit_ism=>open,mode=>mode,setup=>open,phases=>open,params=>open,iwm_config=>open);
 process
 procedure tick is begin wait until rising_edge(clk); wait for 1 ns; end;
 procedure clear is begin errors<=x"00"; a<=x"A"; st<='1'; tick; st<='0'; tick; assert dout=x"00" severity failure; end;
 variable expected:std_logic_vector(7 downto 0);
 begin
 rst<='1'; tick; rst<='0'; tick;
 -- Characterize current provisional external priority, including reserved bit.
 for mask in 0 to 255 loop
  clear;
  errors<=std_logic_vector(to_unsigned(mask,8)); tick;
  expected:=x"00";
  for i in 0 to 6 loop
   if (mask/(2**i)) mod 2=1 then expected(i):='1'; exit; end if;
  end loop;
  assert dout=expected report "External error priority" severity failure;
  a<=x"F"; wait for 1 ns;
  assert (dout(5)='1')=(expected/=x"00") severity failure;
 end loop;
 for i in 0 to 6 loop
  for j in 0 to 6 loop
   clear; errors<=std_logic_vector(to_unsigned(2**i,8)); tick;
   errors<=std_logic_vector(to_unsigned(2**j,8)); tick;
   assert dout=std_logic_vector(to_unsigned(2**i,8)) report "First error retention" severity failure;
  end loop;
  clear; errors<=std_logic_vector(to_unsigned(2**i,8)); st<='1'; tick;
  assert dout=x"00" report "Read-clear priority" severity failure;
  st<='0'; errors<=x"00"; tick; assert dout=x"00" severity failure;
 end loop;
 -- Characterize current ACTION gating; not an Apple priority specification.
 for direction in 0 to 1 loop
  for source in 0 to 8 loop
   errors<=x"00"; we<='0'; st<='0'; rst<='1'; tick;
   rst<='0'; enter<='1'; tick; enter<='0';
   a<=x"7"; di<=std_logic_vector(to_unsigned(8+16*direction,8));
   st<='1'; tick; st<='0'; tick;
   assert mode(3)='1' severity failure;
   if source=8 then we<='1'; else errors<=std_logic_vector(to_unsigned(2**source,8)); end if;
   tick;
   if direction=1 and ((source>=3 and source<=6) or source=8) then
    assert mode(3)='0' report "Write ACTION not cleared" severity failure;
   else
    assert mode(3)='1' report "Unexpected ACTION clear" severity failure;
   end if;
  end loop;
 end loop;
 -- FIFO pulse is registered; inject external error on the next edge.
 for direction in 0 to 1 loop
  for fault in 0 to 1 loop
   for source in 0 to 8 loop
    errors<=x"00"; we<='0'; st<='0'; push<='0'; pop<='0'; rst<='1'; tick;
    rst<='0'; enter<='1'; tick; enter<='0';
    a<=x"7"; di<=std_logic_vector(to_unsigned(8+16*direction,8));
    st<='1'; tick; st<='0'; tick;
    if fault=0 then
     if direction=0 then a<=x"9"; st<='1'; else pop<='1'; end if;
     tick; st<='0'; pop<='0';
    else
     if direction=0 then push<='1'; else a<=x"0"; st<='1'; end if;
     tick; tick; tick; push<='0'; st<='0';
    end if;
    if source<8 then errors<=std_logic_vector(to_unsigned(2**source,8)); end if;
    a<=x"A"; tick;
    if fault=0 then assert dout=x"01" report "FIFO underrun priority" severity failure;
    else assert dout=x"04" report "FIFO overrun priority" severity failure; end if;
    if direction=0 then assert mode(3)='1' severity failure;
    else assert mode(3)='0' severity failure; end if;
   end loop;
  end loop;
 end loop;
 -- Reset and selection isolation of the error latch.
 for i in 0 to 7 loop
  sel<='1'; st<='0'; errors<=std_logic_vector(to_unsigned(2**i,8));
  rst<='1'; a<=x"A"; tick; assert dout=x"00" severity failure;
  sel<='0'; rst<='0'; tick;
  assert dout=x"00" report "Deselected error captured" severity failure;
  sel<='1'; tick;
  if i<7 then
   sel<='0'; errors<=x"00"; tick;
   assert dout=std_logic_vector(to_unsigned(2**i,8)) severity failure;
   st<='1'; tick; st<='0';
   assert dout=std_logic_vector(to_unsigned(2**i,8)) report "Deselected read cleared error" severity failure;
  end if;
 end loop;
 -- Read-clear wins over a registered FIFO error in either direction.
 for direction in 0 to 1 loop
  for fault in 0 to 1 loop
   sel<='1'; errors<=x"00"; we<='0'; st<='0'; push<='0'; pop<='0'; rst<='1'; tick;
   rst<='0'; enter<='1'; tick; enter<='0';
   a<=x"7"; di<=std_logic_vector(to_unsigned(8+16*direction,8)); st<='1'; tick; st<='0'; tick;
   if fault=0 then
    if direction=0 then a<=x"9"; st<='1'; else pop<='1'; end if;
    tick; pop<='0';
   else
    if direction=0 then push<='1'; else a<=x"0"; st<='1'; end if;
    tick; tick; tick; push<='0';
   end if;
   a<=x"A"; st<='1'; tick; assert dout=x"00" report "FIFO read-clear collision" severity failure;
   st<='0'; tick; assert dout=x"00" severity failure;
  end loop;
 end loop;
 -- Characterize ungated ACTION error path while ISM is deselected.
 for source in 0 to 8 loop
  sel<='1'; errors<=x"00"; we<='0'; st<='0'; rst<='1'; tick;
  rst<='0'; enter<='1'; tick; enter<='0';
  a<=x"7"; di<=x"18"; st<='1'; tick; st<='0'; tick;
  sel<='0'; a<=x"A";
  if source=8 then we<='1'; else errors<=std_logic_vector(to_unsigned(2**source,8)); end if;
  tick; assert dout=x"00" severity failure;
  if (source>=3 and source<=6) or source=8 then assert mode(3)='0' severity failure;
  else assert mode(3)='1' severity failure; end if;
 end loop;
 report "REGRESSION_PASS" severity note; finish;
 end process;
end;
