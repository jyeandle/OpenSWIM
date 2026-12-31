# OpenSWIM — experimental SWIM1 controller reconstruction

Independent VHDL-2008 behavioral reconstruction of Apple's SWIM1 floppy controller. This is an experimental implementation, not a qualified replacement IC.

## Current verified baseline

- Default top-level configuration enables writes (ALLOW_WRITE=true); explicit read-only builds remain available.
- 37 functional regression tests and four generic synthesis configurations passed at the optimized RTL baseline.
- ECP5-25K, CABGA256, speed grade 6, 96 MHz internal clock: five unconstrained placement seeds passed, with final routed frequencies of 120.29–130.09 MHz.
- Programmable MFM is optional and undergoing separate ECP5 timing evaluation.
- Physical pin assignments, external timing, electrical compatibility and hardware operation are not qualified. Do not treat fabric evaluation as a deployable socket replacement.

## Build and verification

```sh
sh run_tests.sh
sh run_synthesis.sh
ECP5_SEED=1 sh run_ecp5.sh
ECP5_PROGRAMMABLE_MFM=true ECP5_SEED=1 sh run_ecp5.sh
```

GHDL is required for regression and synthesis; FPGA evaluation additionally requires Yosys and nextpnr-ecp5. The FPGA workflow evaluates five placement seeds per MFM configuration and retains diagnostic artifacts. No qualified bitstream is produced.

Verified baseline: [FPGA evaluation #6](https://github.com/jyeandle/OpenSWIM/actions/runs/53015966862), [regression and synthesis](https://github.com/jyeandle/OpenSWIM/actions/runs/53015966860).

## Historical development notes

### OpenSWIM 0.1 — preliminary primitives (historical)
Independent VHDL-2008 behavioral reconstruction targeting SWIM1. Not a complete controller or replacement IC. No HDL simulator was available; compilation, synthesis and testbench execution are pending.

Sources: Apple SWIM Chip User's Reference, Jan 1988, pp. 12, 23, 29 (https://bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf); https://github.com/MiSTer-devel/MacLC_MiSTer/blob/master/docs/swim_ism_read_reference.md

Run: ghdl -a --std=08 swim_pkg.vhd swim_mode_switch.vhd swim_crc.vhd swim_mfm_encoder.vhd tb_swim_primitives.vhd && ghdl -e --std=08 tb_swim_primitives && ghdl -r --std=08 tb_swim_primitives --assert-level=error

Assumptions: overlapping unlock prefixes accepted; interruption by other bus accesses not modeled. CRC seed and mark handling controlled by future ISM logic. C2 special mark is standard MFM behavior, not verified SWIM-specific behavior. No host bus, drive interface, FIFO, GCR, decoder, clock recovery or write timing implemented. Pinout and clocking not validated. Register constants are low three bits only; direction/address bit handled by future bus logic.

Release 0.6 adds swim_ism_fifo, swim_ism_registers and tb_ism_fifo; see RELEASE_0.6.md.

Release 0.7: see RELEASE_0.7.md.

Release 0.9: see RELEASE_0.9.md. Experimental integrated entity swim_top; run_tests.sh requires GHDL.

## Release 0.10
Static audit and regression hardening; see RELEASE_0.10.md.

## Release 0.11
Specification reconciliation; see RELEASE_0.11.md.

Release 0.12: raw timing parameter decoder, hardware-derived regression fixture, error latch and CRC polarity corrections. See RELEASE_0.12.md.

Release 0.13: standalone transition boundary reference model; see RELEASE_0.13.md.

Release 0.14: experimental standalone sequential transition pipeline; see RELEASE_0.14.md.

Release 0.15: standalone experimental transition resolver; see RELEASE_0.15.md.

Release 0.16: standalone write timing reference decoder; see RELEASE_0.16.md.

Release 0.17: standalone write scheduler; see RELEASE_0.17.md.

Release 0.18: see RELEASE_0.18.md for drift-free interval reference and integration blocker.

Release 0.19: experimental absolute-deadline scheduler; see RELEASE_0.19.md.

Release 0.20: integrated experimental write engine; see RELEASE_0.20.md.

## Release 0.21
See RELEASE_0.21.md for experimental MFM lookahead adapter and limitations.

Release 0.22: experimental integrated MFM write pipeline; see RELEASE_0.22.md.

Release 0.23: optional experimental programmable MFM top-level path; see RELEASE_0.23.md.

Release 0.24: session timing snapshot and programmable controller smoke test; see RELEASE_0.24.md.

Release 0.25: transmit handshake correction and optional drain interface; see RELEASE_0.25.md.

Release 0.26: transmitter completion regression; see RELEASE_0.26.md.

Release 0.27: explicit regression completion checks and GitHub Actions workflow. See RELEASE_0.27.md.

Release 0.29: documented ACTION qualification of CRC requests; see RELEASE_0.29.md.

Release 0.30: IWM configuration storage and provisional motor timer extensions; see RELEASE_0.30.md.

Release 0.31: documented IWM timer override correction; D7 latch audit (implementation pending).

Release 0.32: optional experimental host D7 capture; see RELEASE_0.32.md.

## 0.33
Data-register-only experimental D7 capture; expanded IWM configuration regression. See RELEASE_0.33.md.

Release 0.34: expanded IWM serial acknowledgment and overrun regression; no RTL changes. See RELEASE_0.34.md.

Release 0.35: receive generation tracking; see RELEASE_0.35.md.

Release 0.36: transaction guard and directed regression (uncompiled).

- 0.37: Align host metadata pipeline; add back-to-back bus regression.

Release 0.38: unified host transaction metadata; see RELEASE_0.38.md.

Release 0.39: split live and completed register decoding; see RELEASE_0.39.md.

Release 0.40: see RELEASE_0.40.md.

Release 0.41: optional common CRC session reset policy; see RELEASE_0.41.md.

Release 0.42: CRC session regression and redundant expression cleanup; see RELEASE_0.42.md.

Release 0.43: CRC insertion collision correction and regression; see RELEASE_0.43.md.

Release 0.45: verification infrastructure; see RELEASE_0.45.md. Run `sh run_tests.sh`; logs in regression-results/.

### ECP5 speed-grade qualification (iteration 0.322)

The provisional target is ECP5-25K CABGA256 speed grade 8 (LFE5U-25F-8BG256C candidate). Workflow [53055211165](https://github.com/jyeandle/OpenSWIM/actions/runs/53055211165) evaluated identical RTL at 96 MHz across grades 6, 7 and 8. Programmable MFM passed 0/5, 0/5 and 5/5 seeds respectively. Grade 8 final routed frequencies (MHz), seeds 1–5: 105.52, 97.90, 109.29, 102.44, 103.78. Minimum margin is 1.98%; the preferred 10% margin is not achieved across all seeds. Both functional regressions and synthesis passed. One standard grade-8 job was still pending at this checkpoint. Use `ECP5_SPEED=8 ECP5_PROGRAMMABLE_MFM=true sh run_ecp5.sh` for evaluation. This is unconstrained fabric timing, not board-level timing or electrical qualification. Default write capability is unchanged.
