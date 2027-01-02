library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Diagnostic hypothesis only: current interval has retrospectively resolved short.
-- Evaluate both possible histories after the following interval.
entity swim_csls_following_compare is
 port(clk,reset,enable,flush,submit:in std_logic;
 interval_id:in std_logic_vector(7 downto 0);
 following_interval:in natural range 0 to 2047;
 params:in std_logic_vector(127 downto 0);
 valid:out std_logic;
 result_id:out std_logic_vector(7 downto 0);
 short_normal,short_corrected,long_normal,long_corrected:out natural range 0 to 4;
 short_changed,long_changed,short_error_changed,long_error_changed:out std_logic);
end;
architecture rtl of swim_csls_following_compare is
 signal vs,vl:std_logic;
 signal ids,idl:std_logic_vector(7 downto 0);
 signal mn:natural range 0 to 261;
 signal ss,sl,ls,ll,rpt:natural range 0 to 259;
begin
 mn<=to_integer(unsigned(params(7 downto 0)))+6;
 ss<=to_integer(unsigned(params(31 downto 24)))+4;
 sl<=to_integer(unsigned(params(23 downto 16)))+4;
 ls<=to_integer(unsigned(params(47 downto 40)))+4;
 ll<=to_integer(unsigned(params(39 downto 32)))+4;
 rpt<=to_integer(unsigned(params(55 downto 48)))+4;
 short_bank:entity work.swim_csls_compare_tagged port map(clk,reset,enable,flush,submit,interval_id,mn,ss,ls,rpt,params(63 downto 56),following_interval,vs,ids,short_normal,short_corrected,open,open,open,open,short_changed,short_error_changed);
 long_bank:entity work.swim_csls_compare_tagged port map(clk,reset,enable,flush,submit,interval_id,mn,sl,ll,rpt,params(63 downto 56),following_interval,vl,idl,long_normal,long_corrected,open,open,open,open,long_changed,long_error_changed);
 valid<=vs and vl when ids=idl else '0';
 result_id<=ids;
end;
