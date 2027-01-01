library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_iwm_control is
 generic(FCLK_HZ : positive := 15667200; MOTOR_TICKS : positive := 8388608);
 port(clk, reset, fclk_tick, active, access_strobe : in std_logic;
      address : in std_logic_vector(3 downto 0);
      host_data, rx_data, tx_handshake : in std_logic_vector(7 downto 0);
      sense : in std_logic;
      read_data, mode_reg, tx_data : out std_logic_vector(7 downto 0);
      phases : out std_logic_vector(3 downto 0);
      motor_enabled, drive1, drive2, mode_write, tx_write : out std_logic;
      serial_write_mode, serial_read : out std_logic;
 iwm_config : in std_logic_vector(7 downto 5) := "000";
 data_read_selected : out std_logic := '0';
 live_address : in std_logic_vector(3 downto 0) := "0000";
 separate_live : in std_logic := '0';
 strict_sync_start : in std_logic := '0');
end entity;
architecture rtl of swim_iwm_control is
 signal sw, next_sw, mode_q : std_logic_vector(7 downto 0) := (others=>'0');
 signal live_sw : std_logic_vector(7 downto 0);
 signal la : std_logic_vector(3 downto 0);
 signal motor : std_logic := '0';
 function test_ticks(n : positive) return positive is
 begin
  if n<10 then return 1; else return n/10; end if;
 end function;
 constant TEST_MOTOR_TICKS : positive := test_ticks(MOTOR_TICKS);
 signal remaining : natural range 0 to 2*MOTOR_TICKS := 0;
 signal mw, tw, start_write : std_logic;
 signal write_session : std_logic := '0';
begin
 process(all) variable v : std_logic_vector(7 downto 0); begin
 v := sw;
 if not is_x(address) then v(to_integer(unsigned(address(3 downto 1)))) := address(0); end if;
 next_sw <= v;
 end process;
 la <= live_address when separate_live='1' else address;
 process(all) variable v : std_logic_vector(7 downto 0); begin
 v:=sw;
 if access_strobe='1' and active='1' then v:=next_sw; end if;
 if not is_x(la) then v(to_integer(unsigned(la(3 downto 1)))):=la(0); end if;
 live_sw<=v;
 end process;
 mw <= '1' when active='1' and access_strobe='1' and address(0)='1' and next_sw(7 downto 6)="11" and next_sw(4)='0' and (motor='0' or mode_q(5)='1') else '0';
 tw <= '1' when active='1' and access_strobe='1' and address(0)='1' and next_sw(7 downto 6)="11" and motor='1' and mw='0' else '0';
 start_write <= tw when strict_sync_start='0' or mode_q(1)='1' else
                '1' when tw='1' and sw(7 downto 6)="01" and next_sw(7 downto 6)="11" else '0';
 serial_write_mode <= (write_session or start_write) and motor and active;
 data_read_selected <= '1' when active='1' and la(0)='0' and live_sw(7 downto 6)="00" and motor='1' else '0';
 serial_read <= '1' when active='1' and access_strobe='1' and address(0)='0' and next_sw(7 downto 6)="00" and motor='1' else '0';
 mode_write <= mw; tx_write <= tw; tx_data <= host_data;
 mode_reg <= mode_q; phases <= sw(3 downto 0);
 motor_enabled <= motor; drive1 <= motor and not sw(5) and active; drive2 <= motor and sw(5) and active;
 process(all) begin
 read_data <= x"FF";
 case live_sw(7 downto 6) is
 when "00" => if motor='1' then read_data <= rx_data; end if;
 when "01" => read_data <= sense & '0' & motor & mode_q(4 downto 0);
 when "10" => read_data <= tx_handshake;
 when others => null;
 end case;
 end process;
 process(clk) begin
 if rising_edge(clk) then
 if reset='1' then write_session<='0'; sw <= (others=>'0'); mode_q <= (others=>'0'); motor <= '0'; remaining <= 0;
 elsif active='1' then
 if motor='0' or (access_strobe='1' and next_sw(7)='0') then write_session<='0';
 elsif start_write='1' then write_session<='1'; end if;
 if access_strobe='1' then sw <= next_sw; end if;
 if mw='1' then mode_q <= host_data; end if;
 if access_strobe='1' and next_sw(4)='1' then motor<='1'; remaining<=0;
 elsif access_strobe='1' and sw(4)='1' and next_sw(4)='0' then
 if mode_q(2)='1' then motor<='0'; remaining<=0;
 elsif mode_q(5)='1' then
 if iwm_config(6)='1' then remaining<=2*(TEST_MOTOR_TICKS); else remaining<=TEST_MOTOR_TICKS; end if;
 elsif iwm_config(6)='1' then remaining<=2*MOTOR_TICKS;
 else remaining<=MOTOR_TICKS; end if;
 elsif access_strobe='1' and sw(4)='0' and next_sw(4)='0' and sw(5)/=next_sw(5) and iwm_config(7)='1' then
 motor<='0'; remaining<=0;
 elsif fclk_tick='1' and remaining>0 then
 remaining<=remaining-1; if remaining=1 then motor<='0'; end if;
 end if;
 else write_session<='0';
 end if;
 end if;
 end process;
end architecture;
