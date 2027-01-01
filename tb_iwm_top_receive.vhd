library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;
entity tb_iwm_top_receive is end;
architecture test of tb_iwm_top_receive is
 constant cp : time := 1 sec/96000000;
 signal clk : std_logic := '0';
 signal done : std_logic_vector(1 downto 0) := "00";
begin
 clk<=not clk after cp/2;
 platforms: for k in 0 to 1 generate
  function host return positive is
  begin if k=0 then return 15667200; else return 14318000; end if; end;
  constant hp : time := 1 sec/host;
  signal fclk, reset_n : std_logic := '0';
  signal dev_n, pin : std_logic := '1';
  signal a : std_logic_vector(3 downto 0) := x"0";
  signal di,dout : std_logic_vector(7 downto 0) := x"00";
  signal oe,motor : std_logic;
 begin
  fclk<=not fclk after hp/2;
  dut: entity work.swim_top generic map(FCLK_HZ=>host,ALLOW_WRITE=>true,EXPERIMENTAL_Q3_CAPTURE=>true,PROGRAMMABLE_MFM=>true)
   port map(clk=>clk,reset_n=>reset_n,fclk=>fclk,dev_n=>dev_n,address=>a,host_data_in=>di,host_data_out=>dout,host_data_oe=>oe,rddata_n=>pin,sense=>'0',phases=>open,phases_oe=>open,drive1=>open,drive2=>open,wrreq=>open,wrdata=>open,ism_mode=>open,motor_state=>motor,q3_in=>'0');
  process
   procedure access_bus(ad : std_logic_vector(3 downto 0); data : std_logic_vector(7 downto 0)) is
   begin a<=ad; di<=data; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1'; wait for 150 ns; end;
   variable periods : positive;
   variable duration, nominal, jitter, pulse_width : time;
   variable pattern : std_logic_vector(7 downto 0);
   variable coverage : std_logic_vector(19 downto 0);
  begin
   for offset in -2 to 2 loop
   for mode in 0 to 3 loop
    reset_n<='0'; wait for 200 ns; reset_n<='1'; wait for 200 ns;
    access_bus(x"D",x"00"); access_bus(x"F",std_logic_vector(to_unsigned(mode*8+3,8)));
    access_bus(x"E",x"00"); access_bus(x"C",x"00");
    case mode is when 0=>periods:=56; when 1=>periods:=28; when 2=>periods:=64; when others=>periods:=32; end case;
    nominal:=periods*hp;
    duration:=nominal+nominal*offset/100;
    a<=x"9"; wait for 50 ns; dev_n<='0'; wait for 150 ns; dev_n<='1';
    wait until motor='1' for 1 us;
    assert motor='1' severity failure;
    coverage:=(others=>'0');
    for byte_index in 0 to 19 loop
    coverage((byte_index mod 4)*5 + ((byte_index + offset + 2 + mode + k) mod 5)):='1';
    case byte_index mod 4 is when 0=>pattern:=x"D5"; when 1=>pattern:=x"AA"; when 2=>pattern:=x"92"; when others=>pattern:=x"96"; end case;
    -- Supplemental pulse-width stress, independent of cell duration.
    case (byte_index + offset + 2 + mode + k) mod 5 is
     when 0=>pulse_width:=50 ns;
     when 1=>pulse_width:=100 ns;
     when 2=>pulse_width:=200 ns;
     when 3=>pulse_width:=300 ns;
     when others=>pulse_width:=500 ns;
    end case;
    for b in 7 downto 0 loop
     jitter:=nominal*((b mod 3)-1)/20;
     if b=7 and byte_index>0 then wait for duration/2+jitter-800 ns;
     else wait for duration/2+jitter; end if;
     if pattern(b)='1' then pin<='0'; end if;
     wait for pulse_width; pin<='1';
     wait for duration/2-pulse_width-jitter;
    end loop;
    wait for 500 ns;
    a<=x"0"; wait for 50 ns; dev_n<='0'; wait for 100 ns;
    assert oe='1' and dout=pattern report "incorrect sustained host receive byte: platform=" & integer'image(k) & " mode=" & integer'image(mode) & " offset=" & integer'image(offset) & " byte=" & integer'image(byte_index) & " expected=" & to_hstring(pattern) & " actual=" & to_hstring(dout) & " oe=" & std_logic'image(oe) severity failure;
    dev_n<='1'; wait for 150 ns;
    end loop;
    assert coverage=(coverage'range=>'1') report "incomplete pattern/pulse-width cross coverage" severity failure;
   end loop;
   end loop;
   done(k)<='1'; wait;
  end process;
 end generate;
 process begin wait until done="11"; report "REGRESSION_PASS" severity note; finish; wait; end process;
 process begin wait for 20 ms; assert false report "timeout" severity failure; wait; end process;
end;
