library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Experimental interval pipeline. Input pulses already synchronized.
entity swim_transition_stream is
 generic(DIAGNOSTIC_TAP : boolean := false);
 port(clk, reset, enable, half_tick, transition, bit_tick : in std_logic;
      params : in std_logic_vector(127 downto 0);
      bit_valid, bit_value, narrow_error, wide_error, overrun : out std_logic;
      diag_pair_valid, diag_timeout, diag_assumed_long, diag_previous_long : out std_logic := '0';
      diag_current, diag_following : out natural range 0 to 2047 := 0;
      diag_params : out std_logic_vector(127 downto 0) := (others=>'0'));
end;
architecture rtl of swim_transition_stream is
 signal elapsed : unsigned(10 downto 0) := (others=>'0');
 signal pending : natural range 0 to 2047 := 0;
 signal seen, have_pending, previous_long, next_long : std_logic := '0';
 signal cells : natural range 0 to 4;
 signal narrow, wide : std_logic;
 signal boundary23 : natural range 0 to 2047;
 signal remaining : natural range 0 to 4 := 0;
 signal measured : natural range 0 to 2047;
 signal measured_u : unsigned(10 downto 0);
 signal timed_out : std_logic := '0';
 signal deadline, deadline01, deadline23 : natural range 0 to 2047 := 0;
 function max2(x,y:natural) return natural is begin if x>y then return x; else return y; end if; end;
 signal deadline_minus_one : natural range 0 to 2047 := 0;
 signal deadline_reached : std_logic;
 signal seed_boundary : natural range 0 to 2047;
 type thresholds is array(0 to 3) of natural range 0 to 2047;
 signal a,b,c,d,aq,bq,cq,dq : thresholds := (others=>0);
 signal idx : natural range 0 to 3;
 signal classify_pending, select_pending : std_logic := '0';
 signal following_long_q : std_logic := '0';
 signal captured_current_q, current_q,following_q : natural range 0 to 2047 := 0;
begin
 -- Explicit 11-bit saturating increment; no integer-width carry chain.
 measured_u <= elapsed+to_unsigned(1,11) when half_tick='1' and elapsed/=to_unsigned(2047,11) else elapsed;
 measured <= to_integer(measured_u);
 -- Compare the registered counter directly, avoiding increment-then-compare.
 deadline_reached <= '1' when to_integer(elapsed)>=deadline or
   (half_tick='1' and to_integer(elapsed)>=deadline_minus_one) else '0';
 -- Passive tap: use the exact existing capture predicate and deadline.
 -- Assumption is provisional SS-seeded CURRENT interval, not following_long_q.
 tap: if DIAGNOSTIC_TAP generate
  diag_timeout <= '1' when reset='0' and enable='1' and seen='1' and timed_out='0' and deadline_reached='1' and deadline>0 else '0';
  diag_pair_valid <= '1' when reset='0' and enable='1' and transition='1' and seen='1' and timed_out='0' and deadline_reached='0' and have_pending='1' else '0';
  diag_current<=pending; diag_following<=measured;
  diag_assumed_long<='1' when pending>=seed_boundary else '0';
  diag_previous_long<=previous_long;
  diag_params<=params;
 end generate;
 no_tap: if not DIAGNOSTIC_TAP generate
  diag_pair_valid<='0'; diag_timeout<='0'; diag_assumed_long<='0'; diag_previous_long<='0';
  diag_current<=0; diag_following<=0; diag_params<=(others=>'0');
 end generate;
 -- Precompute all history-dependent thresholds before interval classification.
 bounds: for i in 0 to 3 generate
  constant prev : std_logic := std_logic'val(2+i/2);
  constant nxt : std_logic := std_logic'val(2+i mod 2);
 begin
  u: entity work.swim_transition_bounds port map(params,prev,nxt,0,a(i),b(i),c(i),d(i),open,open,open);
 end generate;
 process(clk) begin
  if rising_edge(clk) then aq<=a; bq<=b; cq<=c; dq<=d; end if;
 end process;
 -- Pipeline parameter-only maximum selection, not the elapsed counter.
 process(clk) begin
  if rising_edge(clk) then
   deadline01<=max2(dq(0),dq(1));
   deadline23<=max2(dq(2),dq(3));
   deadline<=max2(deadline01,deadline23);
   if max2(deadline01,deadline23)>0 then
    deadline_minus_one<=max2(deadline01,deadline23)-1;
   else deadline_minus_one<=0; end if;
  end if;
 end process;
 seed_boundary<=bq(0);
 next_long <= following_long_q;
 idx<=0 when previous_long='0' and next_long='0' else
      1 when previous_long='0' else 2 when next_long='0' else 3;
 boundary23<=bq(idx);
 narrow<='1' when current_q<aq(idx) else '0';
 wide<='1' when current_q>=dq(idx) else '0';
 cells<=0 when current_q<aq(idx) or current_q>=dq(idx) else
        2 when current_q<bq(idx) else 3 when current_q<cq(idx) else 4;
 process(clk)
 variable r : natural range 0 to 4;
 begin
 if rising_edge(clk) then
 bit_valid<='0'; bit_value<='0'; narrow_error<='0'; wide_error<='0'; overrun<='0';
 if reset='1' or enable='0' then
 timed_out<='0'; elapsed<=(others=>'0'); pending<=0; seen<='0'; have_pending<='0'; previous_long<='0'; remaining<=0; classify_pending<='0'; select_pending<='0';
 else
 r:=remaining;
 if bit_tick='1' and r>0 then
 bit_valid<='1'; if r=1 then bit_value<='1'; end if; r:=r-1;
 end if;
 classify_pending<=select_pending; select_pending<='0';
 if select_pending='1' then
  current_q<=captured_current_q;
  if following_q>=seed_boundary then following_long_q<='1'; else following_long_q<='0'; end if;
 end if;
 if classify_pending='1' then
 narrow_error<=narrow; wide_error<=wide;
 if cells>0 then
 if r=0 then r:=cells; else overrun<='1'; end if;
 if cells=2 then previous_long<='0'; else previous_long<='1'; end if;
 else previous_long<='0'; end if;
 end if;
 if half_tick='1' then elapsed<=measured_u; end if;
 -- Timeout takes priority at the inclusive upper bound.
 if seen='1' and timed_out='0' and deadline_reached='1' and deadline>0 then
  wide_error<='1'; timed_out<='1'; have_pending<='0'; previous_long<='0';
 end if;
 if transition='1' then
 elapsed<=(others=>'0'); timed_out<='0';
 if seen='1' and timed_out='0' and deadline_reached='0' then
 if have_pending='1' then captured_current_q<=pending; following_q<=measured; select_pending<='1'; end if;
 pending<=measured; have_pending<='1';
 end if;
 seen<='1';
 end if;
 remaining<=r;
 end if;
 end if;
 end process;
end;
