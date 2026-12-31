library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity swim_crc is
  port(clk, reset, load_seed, byte_valid : in std_logic;
       seed : in std_logic_vector(15 downto 0);
       data_in : in std_logic_vector(7 downto 0);
       crc_out : out std_logic_vector(15 downto 0));
end entity;
architecture rtl of swim_crc is
  signal crc : unsigned(15 downto 0) := x"FFFF";
begin
  crc_out <= std_logic_vector(crc);
  process(clk) variable c : unsigned(15 downto 0); begin
    if rising_edge(clk) then
      if reset='1' then crc<=x"FFFF";
      elsif load_seed='1' then crc<=unsigned(seed);
      elsif byte_valid='1' then
        c:=crc;
        for i in 7 downto 0 loop
          if (c(15) xor data_in(i))='1' then c:=shift_left(c,1) xor x"1021";
          else c:=shift_left(c,1); end if;
        end loop;
        crc<=c;
      end if;
    end if;
  end process;
end architecture;
