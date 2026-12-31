# OpenSWIM 0.84 — internal FPGA timing baseline

Verified RTL commit: c8357dd4f8422aafdb86a90011bdcb38afc7d21a.

Evaluation target: ECP5-25K, CABGA256, speed grade 6, 96 MHz, unconstrained I/O. This is not a board-ready bitstream or a verified SWIM replacement.

| Configuration | Post-route MHz | COMB | FF | Result |
|---|---:|---:|---:|---|
| readonly | 114.12 | 1473 | 598 | PASS |
| fixed_write | 102.93 | 1453 | 658 | PASS |
| programmable_write | 101.78 | 2067 | 861 | PASS |

All configurations use 40 I/O, one DCCA, zero DP16KD and zero MULT18X18D. 36/36 functional regressions and 3/3 generic synthesis configurations passed.

Evidence: https://github.com/jyeandle/OpenSWIM/actions/runs/52940708690 and https://github.com/jyeandle/OpenSWIM/actions/runs/52940708576.

## Remaining verification gates

- Add targeted registered-engine tests for first pulse timing, compensation history, backpressure, reset/abort and minimum spacing.
- Verify multiple place-and-route seeds and pin-constrained timing on selected hardware.
- Establish original SWIM pin mapping, host bus timing, clock-domain constraints, voltage translation and safe output enable behavior.
- Validate original silicon behavior and actual Macintosh/floppy operation; keep write output disabled until bench validation.

Do not treat internal clock timing closure as external interface timing closure or physical equivalence.
