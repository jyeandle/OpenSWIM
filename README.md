# OpenSWIM — Apple SWIM1-compatible floppy controller reconstruction

Independent VHDL-2008 reconstruction of Apple's SWIM (Sander-Wozniak Integrated Machine) floppy disk controller, including IWM-compatible GCR operation and ISM programmable GCR/MFM operation.

**Status (2027-01-02, development checkpoint A13.00.11):** integrated RTL, extensive simulation regression and ECP5 implementation evaluation are operational. A physical adapter is under design; no fabricated adapter, original-chip equivalence certification, or successful real-drive read/write demonstration is claimed.

**Development baseline:** `release-0.61-fpga-mapping`. Do not merge older experimental branches indiscriminately. Target FPGA: LFE5U-25F, CABGA256, speed grade 8, 96 MHz internal clock. Candidate ordering code LFE5U-25F-8BG256C; procurement and exact package qualification remain open.

## Evidence conventions

- **Implemented:** present in the current RTL or candidate hardware files.
- **Simulation verified:** covered by passing directed regression, within the stimulus and configuration tested.
- **Documentary target:** behavior attributed to original Apple documentation; exact revision, page, interpretation and applicability must be checked before claiming equivalence.
- **Inferred / experimental:** engineering reconstruction or provisional choice, not independently established original silicon behavior.
- **Physical qualification pending:** requires electrical analysis, hardware measurement or original-chip comparison.

A passing simulation or FPGA place-and-route run is not proof of original SWIM electrical or cycle-exact equivalence.

## Architecture and source organization

| Area | Principal source files |
|---|---|
| Integrated controller / adapter | swim_top.vhd, swim_board.vhd |
| Host transaction capture and live read decode | swim_host_bus.vhd, swim_mode_switch.vhd |
| IWM soft switches, control and timing | swim_iwm_switches.vhd, swim_iwm_control.vhd, swim_iwm_cells.vhd, swim_iwm_window.vhd |
| IWM receive and transmit | swim_iwm_serial.vhd, swim_fclk_sync.vhd |
| ISM registers, FIFO and mode | swim_ism_registers.vhd, swim_ism_fifo.vhd, swim_ism_mode.vhd, swim_ism_params.vhd |
| GCR/MFM and CRC | swim_ism_gcr.vhd, swim_ism_mfm.vhd, swim_mfm_encoder.vhd, swim_mfm_rx.vhd, swim_crc.vhd |
| Flux recovery / timing correction | swim_flux_interval.vhd, swim_flux_recovery.vhd, swim_correction_*.vhd, swim_csls_*.vhd |
| Programmable write path | swim_programmable_tx.vhd, swim_mfm_write_pipeline.vhd, swim_mfm_lookahead.vhd, swim_write_engine.vhd, swim_write_deadline.vhd, swim_write_pulse.vhd |
| Build and test manifests | rtl.f, tests.f, run_tests.sh |
| Physical adapter | adapter_candidate.lpf, ADAPTER_*.md, hardware/ |

Some correction, transition-resolution and CSLS modules are experimental evaluation models, not necessarily active in the production top-level datapath. Consult rtl.f and actual entity instantiations before treating a standalone feature as integrated.

## Platform clocks and timing

| Parameter | Macintosh target | Apple II target |
|---|---:|---:|
| External FCLK | 15.6672 MHz | 14.318 MHz |
| Q3 stimulus | 1.9584 MHz | approximately 2 MHz, asymmetric |
| Internal FPGA clock | 96 MHz | 96 MHz |
| Fast / slow cell targets | approximately 2 / 4 us | approximately 2 / 4 us |
| FCLK divider selection | 7 or 8 | 7 or 8 |

FCLK-derived cell timing and Q3 bus capture serve different purposes. Q3 is not the disk serializer clock. The intended final SWIM configuration combines programmable MFM and Q3 functionality; separate feature configurations remain useful for diagnostic coverage, not separate proposed products. The Apple II Q3 duty cycle used in some tests (180 ns high, 320 ns low) is provisional.

## IWM-compatible operation

| Function | Current behavior / target | Comparison and limitations |
|---|---|---|
| Q6/Q7 soft switches | Select read data, status, handshake, write data and mode/control functions; live read decode separated from completed transaction metadata | Legacy IWM register semantics targeted; verify every side effect and alias on silicon |
| Mode write / motor timer | Mode writes qualified by motor state/timer; otherwise write-data path | Documentary target; timer edge cases and exact duration require comparison |
| IWM host capture | Q3 OR /DEV rising-edge qualification while selected; last qualifying edge determines byte; /DEV release with Q3 already high does not create a second rising edge | Intended legacy IWM capture model; FPGA oversampling is not a literal original-chip latch |
| ISM entry | Mode-switch/unlock sequence and gating implemented and tested | Prefix overlap, interrupted sequence and reset behavior need original-chip validation |
| Mode bit 1 | 0 synchronous, 1 asynchronous | IWM documentary target |
| Mode bit 0 | Latch/transparent behavior, optional D7 capture during selected data read | Original latch semantics targeted; exact sampling aperture unverified |
| Write handshake bit 7 | Ready when holding latch empty; clears on accepted CPU write; returns ready when pending byte transfers to serializer | User-confirmed target; not a shift-register-empty indicator |
| Synchronous transmit | FCLK-derived bit cells, eight-cell acceptance windows, zero-fill continuation when no new byte | Legacy behavior target; exact initial-bit and underrun boundary require hardware comparison |
| Asynchronous transmit | Initial load delay of approximately eight FCLK ticks; subsequent pending byte transferred at cell boundary | Reconstructed timing; testbench coverage does not prove native phase alignment |
| GCR raw write | One bits generate WRDATA pulses; zero bits do not | Functional model, pulse width and electrical polarity still require bench qualification |
| Receive framing | Shift raw flux-derived bits until MSB framing condition, latch byte and track overrun | Tested with directed patterns; real media tolerance not established |
| Synchronous receive | Two-cell freeze followed by four internal clock periods | IWM revision-19 interpretation encoded in RTL; confirm definition of original internal CLK |
| Asynchronous receive clear | Generation-qualified delayed clear after 14 FCLK ticks in selected configuration | Tested for replacement-byte and acknowledgement races; documentary interpretation requires silicon check |
| D7 publication | Lower seven bits staged before D7/ready, six 96 MHz cycles (62.5 ns nominal) | Deliberate FPGA implementation choice to target reported 50 ns original IWM precedence; not a claim that original silicon used six cycles |

D7 staging is implemented in swim_iwm_serial.vhd. Reset and write-mode entry cancel pending publication. Generation tracking prevents an old acknowledgement from clearing a newly published byte. The six-cycle interval is tied to the FPGA clock, not the original chip's internal circuit.

## ISM operation

- Register bank, mode control, FIFO, error/status handling, CRC generation/checking and mark handling have directed regressions.
- GCR and MFM stream handling, sector-level fixtures, flux interval recovery, drift/jitter tests and programmable timing paths are present.
- MFM special marks (including A1 and C2), CRC insertion and session/abort handling are modeled; standard MFM behavior is not automatically proof of SWIM-specific register behavior.
- Programmable write timing, lookahead and absolute-deadline scheduling are integrated. The final pending transition must be emitted even if the input FIFO starves.
- Q3 input ownership changes to head-select output in ISM mode in the tested configuration; output polarity, mode exit and logical ownership are covered. Actual pin multiplexing and electrical turnaround remain to be measured.
- ISM host write capture is modeled separately from IWM last-edge capture; directed edge-selection tests check first-capture behavior. Exact native latch aperture and access spacing remain documentary/physical verification items.

### Programmable MFM timing and precompensation

The reconstructed timing model uses nominal interval ticks T1+4+(previous_cells-2)*(T0+4), with early/nominal/late offsets derived from programmed values (2*n/e/l in the experimental model). For previous interval 2 and following interval greater than 2, select early; for previous greater than 2 and following 2, select late; otherwise nominal. These equations and the six-tick deadline fallback margin are engineering reconstruction choices, not verified original SWIM silicon equations.

A starvation defect previously dropped the last pending transition: two zero bytes produced 15 instead of 16 pulses. The deadline feedback and lookahead priority correction now preserve that transition in the tested cases. Integrated regression checks 16 pulses, 15 gaps, 60–70 ns pulse widths and 2010–2020 ns gaps for the specific nominal fixture. These values are fixture results, not universal WRDATA specifications.

The corrected path has mixed 2/3/4-cell interval, late-refill, asymmetric and maximum-compensation tests. Exploratory minimum timing values 0 and 1 are not claimed supported; values 2–28 passed the cited sweep. The exact Apple timing-register encodings, CSLS correction rules, marginal thresholds, precompensation and PLL behavior still require original-chip measurements.

## Verification and reproducibility

Run locally with GHDL supporting VHDL-2008 (CI has used GHDL 4.1.0):

```sh
git clone https://github.com/jyeandle/OpenSWIM.git
cd OpenSWIM
git checkout release-0.61-fpga-mapping
sh run_tests.sh
```

The runner analyzes rtl.f, executes tests.f (97 entries at this checkpoint), records individual logs and summary.csv in regression-results/ (or LOG_DIR), requires REGRESSION_PASS and fails on assertion errors or incomplete tests. Preserve warning backtraces and completion markers when streamlining diagnostics.

Latest checked pre-README commit: [49e81e7](https://github.com/jyeandle/OpenSWIM/commit/49e81e7a6dad557fca225e884e78f1f42c2cc2de).

| Workflow | Verified result |
|---|---|
| [Primary regression](https://github.com/jyeandle/OpenSWIM/actions/runs/53271817494) | Success |
| [Secondary regression](https://github.com/jyeandle/OpenSWIM/actions/runs/53271817414) | Success |
| [FPGA evaluation](https://github.com/jyeandle/OpenSWIM/actions/runs/53271817441) | 38/38 jobs successful (full paginated job listing) |
| [Dependency shadow](https://github.com/jyeandle/OpenSWIM/actions/runs/53271817465) | Success |

### Selected accumulated regression evidence

Counts below are historical directed case counts, not additive independent coverage metrics. See individual testbenches and CI logs.

| Test area | Result / scope |
|---|---|
| Q3 short-hold capture | 84 baseline phase cases + 84 adverse control-delay cases; 1008 independent bit-skew and 1008 combined skew cases; 2184 mandatory cases passed |
| Exploratory control delay | 1250/1260 passed; failures begin at 4.8 ns adverse delay, 84/84 through 4.7 ns; not a physical timing guarantee |
| Address/output decode | 32 IWM/ISM address cases passed |
| D7 latch/transparent host behavior | 168 phase cases passed |
| Back-to-back transactions, Q3 disabled | 672/672 mandatory cases at 15/20/40/80 ns gaps; exploratory 5 ns 80/168 and 10 ns 160/168 |
| Q3 enabled, held low | 672/672 mandatory cases with 10 ns write-data hold; exploratory 5 ns 64/168 and 10 ns 128/168 used shorter hold |
| Active Q3 turnaround | 672/672 mandatory cases |
| First versus final capture edge | 84/84 cases |
| IWM boundary fixture | 21/21 cases |
| Address retention near release | 252/252 cases |
| D7 precedence | 16 transparent-mode configurations, nominal 62.5 ns staging, assertion >=50 ns |
| Pending publication races | 12/12 acknowledgement/reset cases |
| Programmable MFM | Platform/divider matrix, mixed intervals, starvation/restart and late-refill sweeps passed in tested configurations |

The 5/10 ns turnaround failures are retained exploratory observations, not hidden or treated as passing cases. The 15 ns mandatory stress boundary is a project regression criterion, not a verified Apple electrical specification. Short-gap tests with different data-hold assumptions are not directly comparable.

### FPGA evaluation

.github/workflows/fpga.yml runs synthesis and ECP5 nextpnr evaluation with 25k device, CABGA256, speed 8 and 96 MHz target. Board configurations span Macintosh/Apple II and synchronous/D7 feature combinations. Continue fabric evaluation with RTL iterations; do not infer that unconstrained external paths meet timing merely from internal clock closure.

Detailed timing reports extract host input capture, output data and OE endpoint delays. Historical eight-board diagnostic results: host data route maxima up to 9.525 ns, host OE endpoints 3.604–4.894 ns, input bit spread up to 0.884 ns. D7 lower-bit relative route estimate worst 2.102 ns, yielding estimated 60.398 ns precedence and 10.398 ns allowance above 50 ns. These are routed-report diagnostics, not physical min/max guarantees or complete external setup/hold budgets. Different source events must not be subtracted as if they shared a launch reference.

## Comparison to original Apple documentation

Primary reference candidates:

- [Apple SWIM Chip User's Reference, January 1988](https://bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf).
- [Apple IWM specification, 1982](https://mirrors.apple2.org.za/ftp.apple.asimov.net/documentation/hardware/storage/disks/Apple%202%20IWM%20Spec%201982.pdf).
- [Apple IWM information, 1984](https://mirrors.apple2.org.za/Apple%20II%20Documentation%20Project/Chips/IWM/Documentation/apple2_IWM_INFO_19840228.pdf).
- [MiSTer MacLC ISM read reference](https://github.com/MiSTer-devel/MacLC_MiSTer/blob/master/docs/swim_ism_read_reference.md) (secondary implementation reference, not Apple authority).

These links are retained from project research; their contents and exact page references were not independently re-retrieved for this README. Earlier notes contain provisional interpretations; do not treat them as newly authenticated quotations.

| Documentary comparison | OpenSWIM status / difference |
|---|---|
| Legacy IWM and ISM operating modes | Both modeled; exact mode-switch and register side effects remain to compare |
| External FCLK and Q3 | Platform-specific clocks modeled; 96 MHz oversampling architecture differs from native silicon |
| IWM Q3 OR /DEV capture and short hold | Implemented and phase tested; physical aperture and metastability not established |
| IWM D7 precedence reportedly 50 ns | FPGA six-cycle staging deliberately targets this; original mechanism unknown |
| IWM timing values reported in prior research: address setup 40 ns, data setup 50 ns, hold 10 ns, select low 200 ns, select high 450 ns, reset 500 ns | Boundary fixtures use these provisional values; verify revision and definitions against original timing diagrams before hardware signoff |
| ISM programmable timing and correction | Functional reconstruction; register encodings, PLL/correction and precompensation not silicon-equivalent by evidence |
| Native electrical pinout and multiplexed signals | Logical candidate interface; package/socket polarity, loading and physical pin mapping incomplete |
| Original internal analog timing | Replaced by digital timing recovery and scheduling; behavior on marginal flux and real media remains open |

No claim of transistor-level reproduction, exact cycle equivalence, original-chip electrical equivalence or universal disk-format compatibility is made.

## Physical prototype

Candidate ECP5 adapter uses split receive/transmit paths for 5 V host interfacing, independent output enables and 3.3 V FPGA I/O. The existing hardware directory contains candidate KiCad legacy schematic sheets, symbols, pin inventories, regulator/supervisor plans, configuration flash, oscillator, JTAG and socket interfaces. These are not yet an electrically connected, ERC-clean fabrication project.

- FPGA inventory: 256 unique balls, 53 candidate RTL port/ball assignments reconciled with LPF; 21 supply and 27 ground balls recorded. Earlier mirrored manufacturer-pinout comparison reported matches, but exact manufacturer source and all remaining ball functions still require independent signoff.
- Power: 1.1 V core, 2.5 V auxiliary, 3.3 V I/O/configuration and host 5 V translator domain. Candidate TPS62160/TPS62162 bucks and TPS7A20 LDO. Planning allocations 500 mA core, 150 mA auxiliary, 400 mA total 3.3 V buck load including LDO input, 100 mA host transmit load. These are not measured.
- Decoupling: 21 local 100 nF and three 4.7 uF rail bulk capacitors as preliminary allocation, regulator capacitors additional. PDN and effective capacitance require review.
- Startup: qualify supplies, configuration and reset before enabling external outputs; FPGA_READY independent of RUN_OK to avoid circular startup dependency. Actual startup circuit and timing not qualified.
- Host translation: SN74LVC244A receive, SN74AHCT244 transmit, SN74AHCT125 independently enabled phase/Q3 candidates. Existing SN74AHCT00 active NAND and SN74LVC04A request inverter scheme replaces slow passive OE release candidate.
- Direct host /DEV release: proposed SN74AHCT1G32 OR after host qualification gate. Truth table verified, not integrated in schematic. Additional assertion delay, host loading, partial-power behavior and worst-case release timing remain open.
- SN74LXC8T245 fixed-direction transmit alternative: candidate with partial-power isolation features; verify thresholds, disable behavior and dynamic pull-down effects before selection.
- Socket: candidate 44-pin logical interface, 38 wired pins including WRDATA/WRREQ_N, six unresolved NC candidates; mechanical orientation, RDDATA polarity, A3/RW semantics and original host pinout require verification.

### Write policy

Normal IWM and ISM writes are part of the intended controller. Do not introduce manual write arm, read-only default, jumper authorization or artificial software write-disable policy. Current board wrapper still gates outputs with reset and RUN_OK for electrical startup/fault isolation; this is not a user write-authorization mechanism. Native media write-protect semantics must be reconciled with original hardware and the current project directive; no claim that all historical protection logic has been removed from every file. Historical read-only and write-arm candidate documents are not current production requirements. Actual write driver polarity, loading and power-off state remain unqualified.

## Remaining work / release gates

1. Complete original SWIM/IWM document reconciliation with revision/page references and a register-by-register comparison; obtain original-chip traces for ambiguous timing.
2. Finish translator and OE timing budgets (assertion, release, setup, hold, skew, partial power), select final parts and verify host voltage/loading.
3. Verify exact FPGA ordering code, manufacturer pinout, flash straps, configuration startup, supply supervision and mechanical socket orientation.
4. Reconcile existing hardware sheets into a single hierarchical KiCad project; resolve net naming, duplicate components and missing interfaces; run ERC and footprint checks.
5. Design PCB stackup, BGA escape, power distribution, decoupling and test access; run DRC and review fabrication files.
6. Bring up on current-limited bench supply with dummy loads; verify power permutations, brownout, configuration failure, bus ownership, OE and write output inactive states.
7. Compare against original SWIM on Macintosh and Apple II, then perform real-media read/write tests using expendable media, including GCR/MFM sectors, marginal flux, underrun, CRC, reset and mode transitions.
8. Establish documented compatibility limits and reproducible hardware test evidence before claiming drop-in replacement.

## Historical development notes

The original README is retained below for historical traceability. Its early statements about unavailable simulation, missing functionality and optional experimental paths describe those releases only and are superseded by the current status above. Individual release files remain historical snapshots, not current specifications.

<details>
<summary>Original README and release history through 0.45</summary>

### OpenSWIM 0.1 — preliminary primitives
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


</details>
