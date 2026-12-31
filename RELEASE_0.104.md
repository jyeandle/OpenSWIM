# Release 0.104 — physical interface source audit

Reference: Apple SWIM Chip User's Reference, revision 1.5, 11 January 1988.
https://bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf

Pages 21–23: phase reset F0, direction bits high for output; input bits reflect pin state. Phase levels should carry across register-set changes. Setup bit 0 selects Q3 input (0) or head-select output (1). Mode bit 5 controls head-select when setup bit 0 is set. Setup bit 1 is inverted at physical /3.5SEL. Setup bit 7 enables motor delay, requiring ACTION on/off to arm; approximately 0.5 s at 16 MHz.

Implementation gaps: current phase reset 00, no verified phase carryover, no Q3 host capture, logical head select not gated by setup bit 0, logical drive35 output not a physical active-low pin, ISM motor delay absent. Dedicated HDSEL relationship and behavior across IWM transitions remain unresolved. Do not bind physical pins until confirmed. Q3 input is used for host data capture on systems where data is not valid at /DEV rising edge (reference signal description). Exact Q3 edge and timing need hardware specification.

Release 0.103 regression 38/38 and synthesis 3/3 passed, run 52944046829. No RTL changes in this audit.
