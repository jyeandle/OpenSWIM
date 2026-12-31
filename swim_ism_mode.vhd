library ieee;
use ieee.std_logic_1164.all;
entity swim_ism_mode is
 port(clk, reset, enter_ism, set_strobe, clear_strobe, write_error : in std_logic;
      data_in : in std_logic_vector(7 downto 0);
      mode_out : out std_logic_vector(7 downto 0);
      fifo_init, exit_ism : out std_logic);
end entity;
architecture rtl of swim_ism_mode is
 signal q : std_logic_vector(7 downto 0) := (others=>'0');
begin
 mode_out <= q;
 process(clk)
  variable n : std_logic_vector(7 downto 0);
 begin
  if rising_edge(clk) then
   fifo_init <= '0'; exit_ism <= '0';
   n := q;
   if reset='1' then n := (others=>'0');
   elsif enter_ism='1' then n(6):='1';
   elsif q(6)='1' then
    if set_strobe='1' then n := q or data_in;
    elsif clear_strobe='1' then
     n := q and not data_in;
    end if;
    if write_error='1' and n(4)='1' then n(3):='0'; end if;
    if q(0)='1' and n(0)='0' then fifo_init<='1'; end if;
    if n(6)='0' then exit_ism<='1'; end if;
   end if;
   q <= n;
  end if;
 end process;
end architecture;
