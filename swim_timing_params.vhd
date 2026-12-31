library ieee;
use ieee.std_logic_1164.all;
entity swim_timing_params is
 port(params : in std_logic_vector(127 downto 0);
 min_cell, mult, ssl, sss, param_sll, sls, rpt, csls, lsl, lss, lll, lls,
 late_normal, time0, early_normal, time1 : out std_logic_vector(7 downto 0));
end;
architecture rtl of swim_timing_params is
begin
 min_cell<=params(7 downto 0); mult<=params(15 downto 8);
 ssl<=params(23 downto 16); sss<=params(31 downto 24);
 param_sll<=params(39 downto 32); sls<=params(47 downto 40);
 rpt<=params(55 downto 48); csls<=params(63 downto 56);
 lsl<=params(71 downto 64); lss<=params(79 downto 72);
 lll<=params(87 downto 80); lls<=params(95 downto 88);
 late_normal<=params(103 downto 96); time0<=params(111 downto 104);
 early_normal<=params(119 downto 112); time1<=params(127 downto 120);
end;
