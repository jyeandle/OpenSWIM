library ieee;
use ieee.std_logic_1164.all;
entity swim_mode_switch is
  port(clk, reset, iwm_mode_write, mode_bit6, ism_exit : in std_logic;
       ism_selected : out std_logic);
end entity;
architecture rtl of swim_mode_switch is
  signal state : natural range 0 to 3 := 0;
  signal selected : std_logic := '0';
begin
  ism_selected <= selected;
  process(clk) begin
    if rising_edge(clk) then
      if reset='1' then state<=0; selected<='0';
      elsif selected='1' then
        if ism_exit='1' then selected<='0'; state<=0; end if;
      elsif iwm_mode_write='1' then
        case state is
          when 0 => if mode_bit6='1' then state<=1; end if;
          when 1 => if mode_bit6='0' then state<=2; else state<=1; end if;
          when 2 => if mode_bit6='1' then state<=3; else state<=0; end if;
          when 3 => if mode_bit6='1' then selected<='1'; state<=0; else state<=2; end if;
        end case;
      end if;
    end if;
  end process;
end architecture;
