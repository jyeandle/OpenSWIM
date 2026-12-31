library ieee;
use ieee.std_logic_1164.all;
entity swim_write_pulse is
 generic(MAX_DELAY : positive := 32; PULSE_CYCLES : positive := 8);
 port(clk, reset, enable, transition : in std_logic;
 delay_cycles : in natural range 0 to MAX_DELAY;
 pulse, busy, collision : out std_logic);
end;
architecture rtl of swim_write_pulse is
 signal wait_count : natural range 0 to MAX_DELAY := 0;
 signal width_count : natural range 0 to PULSE_CYCLES := 0;
begin
 pulse<='1' when width_count>0 and enable='1' and reset='0' else '0';
 busy<='1' when wait_count>0 or width_count>0 else '0';
 process(clk) begin
 if rising_edge(clk) then
 collision<='0';
 if reset='1' or enable='0' then wait_count<=0; width_count<=0;
 else
 if width_count>0 then width_count<=width_count-1; end if;
 if wait_count>0 then
 wait_count<=wait_count-1;
 if wait_count=1 then width_count<=PULSE_CYCLES; end if;
 end if;
 if transition='1' then
 if wait_count>0 or width_count>0 then collision<='1';
 elsif delay_cycles=0 then width_count<=PULSE_CYCLES;
 else wait_count<=delay_cycles; end if;
 end if;
 end if;
 end if;
 end process;
end;
