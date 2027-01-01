library ieee;
use ieee.std_logic_1164.all;
-- Experimental in-order resolver interface. Producer must flush stale work.
entity swim_csls_lifecycle is
 port(clk,reset,enable,flush,capture,assumed_long,resolve,resolved_valid,resolved_long: in std_logic;
      params: in std_logic_vector(127 downto 0);
      capture_accept,resolve_accept,pending,overflow,correction,mismatch,valid: out std_logic;
      capture_id,resolve_id: out std_logic_vector(7 downto 0);
      duration: out natural range 0 to 259);
end;
architecture rtl of swim_csls_lifecycle is
 signal ca,ra,p,o,tp,tover,m:std_logic;
 signal ci,ri:std_logic_vector(7 downto 0);
begin
 capture_accept<=ca; resolve_accept<=ra; pending<=p;
 overflow<=o or tover; mismatch<=m or (p xor tp);
 capture_id<=ci; resolve_id<=ri;
 lifecycle:entity work.swim_interval_lifecycle port map(clk,reset,enable,flush,capture,resolve,ca,ra,p,o,ci,ri);
 tagged:entity work.swim_csls_tagged port map(clk,reset,enable,flush,ca,assumed_long,ra,resolved_valid,resolved_long,ci,ri,params,correction,tp,tover,m,valid,duration);
end;
