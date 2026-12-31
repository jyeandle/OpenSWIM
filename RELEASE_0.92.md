# Release 0.92 — internal timing qualification

Qualified reference: 54491f629f1c3b7822ac81bddee21a12afc661e5 (RTL unchanged from 0.84). FPGA run 52941235510: 15/15 success, ECP5-25K CABGA256 speed 6, unconstrained I/O, 96 MHz target. Regression 36/36 and synthesis 3/3 in run 52941235511.

| Seed | Readonly MHz | Fixed MHz | Programmable MHz |
|---|---:|---:|---:|
|1|116.23|104.49|104.13|
|2|104.76|109.94|105.84|
|3|112.97|108.53|103.64|
|4|107.75|104.48|103.62|
|5|115.19|107.30|107.70|

Preserve reference RTL; subsequent interface work requires regression and timing requalification. No external timing or hardware compatibility established.

## RTL interface audit
Direct inspection of swim_top.vhd: drive1/2 and wrreq are internally active-high; physical polarity conversion requires source verification. phases and phases_oe are outputs only; no phase input path. Motor state exists internally as motor (IWM) and sm(7) (ISM). FIFO/serial readiness signals exist but DAT1BYTE semantics must be established before mapping. setup(1), setup(0), sm(5) are candidate control sources for 3.5SEL, Q3/HDSEL and head selection; do not wire without verifying original truth tables. No dedicated physical outputs for these signals currently exist. FCLK crosses into system clock domain; external host bus timing and CDC require separate verification. Write remains disabled by default. Next step: verify original signal truth tables and define tested interface extensions, without changing baseline port semantics. Prior pinout remains provisional; no fabrication authorization.
