library ieee;
use ieee.std_logic_1164.all;
-- Experimental synchronous-mode transaction association.
-- All inputs are in the core clock domain. begin_access precedes events.
entity swim_q3_associate is
 generic(GUARD_CYCLES : positive := 4);
 port(clk,reset_n,begin_access,end_access,synchronous_mode : in std_logic;
      fallback_data : in std_logic_vector(7 downto 0);
      q3_valid,q3_selected : in std_logic;
      q3_data : in std_logic_vector(7 downto 0);
      complete,fault : out std_logic;
      result_data : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_q3_associate is
 signal active,pending,mode_q,seen,bad : std_logic := '0';
 signal captured,fallback_q : std_logic_vector(7 downto 0) := (others=>'0');
 signal remaining : natural range 0 to GUARD_CYCLES := 0;
begin
 process(clk,reset_n)
 variable v_seen,v_bad : std_logic;
 variable v_data : std_logic_vector(7 downto 0);
 begin
 if reset_n='0' then
 active<='0'; pending<='0'; mode_q<='0'; seen<='0'; bad<='0';
 captured<=(others=>'0'); fallback_q<=(others=>'0'); remaining<=0;
 complete<='0'; fault<='0'; result_data<=(others=>'0');
 elsif rising_edge(clk) then
 complete<='0'; fault<='0';
 v_seen:=seen; v_bad:=bad; v_data:=captured;
 if begin_access='1' then
 if active='1' then v_bad:='1';
 else
 active<='1'; mode_q<=synchronous_mode; v_seen:='0'; v_bad:='0';
 end if;
 end if;
 if q3_valid='1' and q3_selected='1' and ((active='1' and mode_q='1') or
     (active='0' and begin_access='1' and synchronous_mode='1')) then
 if v_seen='1' then v_bad:='1'; else v_seen:='1'; v_data:=q3_data; end if;
 end if;
 if end_access='1' then
 if active='0' or pending='1' then
 fault<='1'; active<='0'; pending<='0'; remaining<=0;
 elsif mode_q='0' then
 if v_bad='1' then fault<='1'; else complete<='1'; result_data<=fallback_data; end if;
 active<='0';
 else
 fallback_q<=fallback_data; pending<='1'; remaining<=GUARD_CYCLES;
 end if;
 elsif pending='1' then
 if remaining=1 then
 if v_bad='1' then fault<='1';
 else
 complete<='1';
 if v_seen='1' then result_data<=v_data; else result_data<=fallback_q; end if;
 end if;
 active<='0'; pending<='0'; remaining<=0;
 else remaining<=remaining-1;
 end if;
 end if;
 seen<=v_seen; bad<=v_bad; captured<=v_data;
 end if;
 end process;
end;
