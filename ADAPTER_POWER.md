# Release 0.135 — preliminary power architecture
Not for fabrication. Reference ECP5-25K speed 6 CABGA256; exact orderable device and datasheet verification pending.

Candidate rails and provisional sizing allocations (not measured consumption):
| Rail | Voltage | Allocated current | Load power |
|---|---:|---:|---:|
| FPGA core | 1.1 V | 0.50 A | 0.55 W |
| FPGA auxiliary | 2.5 V | 0.15 A | 0.375 W |
| FPGA I/O, receive buffers, flash, oscillator | 3.3 V | 0.25 A | 0.825 W |
| Host-side transmit buffers | 5 V | 0.10 A | 0.50 W |

Regulated load 1.75 W; at assumed aggregate 85% conversion efficiency plus direct 5 V load, input 2.56 W or 0.512 A at 5 V. Planning supply 5 V 1 A current-limited, not a socket rating. Actual currents require vendor power estimator, mapped design activity and bench measurements. Select provisional synchronous buck for 1.1 V, buck for 3.3 V, and 2.5 V LDO from 3.3 V (0.12 W dissipation at allocated current); revise input budget for actual topology and efficiency. No regulator part number approved. Verify all rails including configuration bank and PLL-related supply pins against exact FPGA documentation. Require power-good, default disabled transmitters, independent write inhibit, reset supervisor, decoupling and fault isolation. Host-side 5 V output buffers must not backfeed host; independent bench supply must not be tied to host 5 V. Exact package and host current availability remain blockers. No RTL changes.
