library ieee;
use ieee.std_logic_1164.all;
entity swim_mfm_encoder is
  port(data_in : in std_logic_vector(7 downto 0);
       previous_data, mark : in std_logic;
       raw_out : out std_logic_vector(15 downto 0);
       last_data : out std_logic);
end entity;
architecture rtl of swim_mfm_encoder is
begin
  process(all) variable p : std_logic; variable w : std_logic_vector(15 downto 0); begin
    p:=previous_data;
    for i in 7 downto 0 loop
      w(2*i+1):=not(p or data_in(i)); w(2*i):=data_in(i); p:=data_in(i);
    end loop;
    if mark='1' and data_in=x"A1" then w:=x"4489";
    elsif mark='1' and data_in=x"C2" then w:=x"5224"; end if;
    raw_out<=w; last_data<=p;
  end process;
end architecture;
