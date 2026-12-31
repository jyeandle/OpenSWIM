# Release 0.132 — preliminary adapter architecture
Status: design concept only; no fabrication or host connection.

Reference FPGA: ECP5-25K CABGA256 speed 6, 96 MHz local oscillator. Exact orderable part, bank allocation, oscillator and configuration memory TBD. Candidate host package 344S0061-A PLCC44 remains unverified.

## Interface partition
| Group | Channels | Architecture |
|---|---:|---|
| Host data | 8 | Direction-controlled dual-supply transceiver, external OE interlock |
| Host control and clock | 7 | A0–A3, DEV, RESET, FCLK; unidirectional input translation |
| Drive inputs | 2 | RDDATA, SENSE; input translation |
| Phase pins | 4 | Independent direction and OE per channel |
| Q3/HDSEL | 1 | Independent bidirectional channel |
| Drive/control outputs | 8 | WRDATA, WRREQ, MOTOEN, ENBL1, ENBL2, 3.5SEL, HDSEL, DAT1BYTE |

Total 30 candidate package signals, excluding power/ground/NC. No package pin assignment is released. Host data OE and direction turnaround must be checked against host timing. Phase/Q3 drivers must be disabled before direction changes. No automatic-direction translator assumed suitable.

## Power and startup
Host 5 V is a candidate supply only; available current and transient limits unknown. Prototype uses independently current-limited bench power with common ground and no backfeed into host. FPGA core, auxiliary and I/O rail requirements must be verified from exact device datasheet. Configuration flash, oscillator, supervisor and decoupling TBD. External interlock defaults translator outputs disabled until rails valid, configuration complete and reset released; independent write gate defaults inactive and requires deliberate bench authorization. Confirm inactive polarity before connection. Loss of any rail or configuration must disable drivers. Do not assume FPGA internal reset is sufficient.

## Mechanical and verification gates
Measure socket orientation, board clearance, adjacent components and height envelope; no adapter dimensions assumed. Verify exact chip pinout and supply budget, translator thresholds and delays, power sequencing, bus contention, external timing, and read-only operation before any host connection. Write tests only on expendable media after independent inhibit verification. No physical equivalence claim.

Release 0.130 FPGA evaluation 52947685954 passed; 0.131 VHDL runs 52948365957 and 52948366011 passed. Internal unconstrained timing is not external interface qualification.
