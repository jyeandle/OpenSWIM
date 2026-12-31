# 0.10 — static audit and regression hardening
No VHDL compiler available; apt-get download ghdl failed (package unavailable). No dynamic tests or synthesis performed.
Changes: suppress MFM FIFO/CRC take during reset/init; expose write pulse collision as provisional error bit 3; align top test clock generic with 100 MHz stimulus; add default write protection assertion; add watchdogs to testbenches; isolate GHDL work library and report missing compiler explicitly.
The error bit mapping is an engineering placeholder, not Apple-verified. Host bus still lacks Q3 timing, and asynchronous sense and address/data capture require CDC review. No original hardware compatibility established. Next gate: compile and run tests using GHDL, fix defects, then reconcile Apple specification.
