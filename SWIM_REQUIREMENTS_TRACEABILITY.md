# SWIM requirements traceability — initial audited baseline
Target: first-generation SWIM. Behavioral RTL changes held pending reconciliation.
Primary source U: Apple SWIM Chip User's Reference rev 1.5, 11 Jan 1988, printed page numbers, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf
Source accessed; selected sections inspected, not a complete review. Production specification and earlier IWM/ISM documents still require review. No later-generation requirements assumed.

| ID | Source | Requirement / audit target | RTL evidence | Status |
|---|---|---|---|---|
| I01 | U p10 | Soft switches and post-access register selection | swim_iwm_control | implemented, detailed audit open |
| I02 | U p11 | Idle read FF | swim_iwm_control | implemented |
| I03 | U p11 | Handshake reserved ones | swim_top | corrected 92c5eed; regression pending confirmation |
| I04 | U p11 | Handshake write-state and underrun latch | swim_top, swim_iwm_serial | partial; idle bit6 open |
| I05 | U p12 | Latest queued byte wins | swim_iwm_serial | corrected f17caea; regression pending confirmation |
| I06 | U p12 | Underrun prevents subsequent disk writes | swim_iwm_serial | discrepancy; current tests expect recovery |
| I07 | U p12 | Mode bits 0/1 govern latch and transfer semantics | swim_top, swim_iwm_serial | incomplete |
| I08 | U p12 | Motor timeout specified in FCLK cycles | swim_iwm_control | discrepancy: nominal FCLK_HZ count, verify scan exponent |
| I09 | U p12 | Mode bit4 clock division | swim_top | discrepancy: fixed core-derived periods |
| I10 | U p5,12 | Nominal GCR cell timing | tb_top_direct_q3 | 2/4 us simulated; clock dependence open |
| I11 | U p12 | Four-write ISM entry | swim_mode_switch | previously tested |
| H01 | U p4 | Q3 input at reset, setup-controlled HDSEL | swim_top | simulated; physical interface open |
| H02 | U p13 | ISM access recovery depends on setup clock division | swim_host_bus | physical verification open |
| S01 | U p20 | Data/correction multiplexed by ACTION | swim_ism_registers | discrepancy: address 8 always FIFO |
| S02 | U p20 | Mark access and error semantics | swim_ism_registers | partial; detailed error audit open |
| S03 | U p20 | CRC write/config multiplex | swim_ism_registers | implemented; action gating audit open |
| S04 | U p20 | IWM configuration bits 5–7 | swim_iwm_control, swim_top | partial |
| S05 | U p21 | 16-byte parameter RAM, increment and pointer reset | swim_ism_params | implemented; directed test mapping open |
| S06 | U p21 | Phase reset F0 | swim_ism_registers | discrepancy: reset 00 |
| S07 | U p21 | Input phase readback | swim_ism_registers | discrepancy: returns stored p, no pin input |
| S08 | U p19–20 | Alternating correction measurements | swim_ism_registers | missing host-visible correction path |
| S09 | U p25 | Handshake motor status includes timeout | swim_ism_registers | discrepancy: hs(4) only m(7) |
| S10 | U p25 | FIFO availability handshake | swim_ism_registers | implemented; test mapping open |
| S11 | U p26 | Address A reads error (summary OCR ambiguous) | swim_ism_registers | implemented; verify detailed register description |

Next: review remaining primary-source pages, production electrical spec, early IWM/ISM references; map exact tests and resolve conflicts before RTL changes. Default writes remain enabled; physical qualification outstanding.

## Phase B — parameter and transition audit (U pp 14–21)
| ID | Source | Audit result | Evidence / next test |
|---|---|---|---|
| P01 | U p21 | All sixteen parameter byte positions match | swim_timing_params; map directed tests |
| P02 | U p15 | Counter offsets restored in half-clock units | swim_transition_bounds adds 6 to MIN, 4 to subsequent thresholds; verify boundary equality |
| P03 | U p15 | RPT maximum interpretation not established | swim_transition_bounds cumulative upper limit explicitly provisional |
| P04 | U pp14–17 | Validate theoretical and empirical parameter vectors independently | existing empirical fixture 18 41 2E 2E 18 18 1B 1B 2F 2F 19 19 97 1B 57 3B requires comparison with printed table; do not assume fixture correct |
| P05 | U p18 | TSM transition timing and bypass | verify TIME0/TIME1 and mark pattern against encoder and scheduler |
| P06 | U p19 | Correction acquisition and host readback | missing demonstrated equivalent; MULT/CSLS not implemented by experimental resolver |
| P07 | U p19 | Alternating correction samples and host recalculation | add signed correction reference tests after exact arithmetic review |
| P08 | U pp14–19 | History-dependent read classification | swim_transition_resolve uses conservative lookahead; swim_transition_stream uses simpler seed classification; neither establishes original sequential equivalence |

Scope: host software owns sector formatting and GCR nibblization; controller owns serial encoding, synchronization and MFM CRC. No behavioral RTL changes authorized by this audit. Printed pages 14–21 reviewed via archive PDF text; ambiguous OCR equations require image verification before implementation.

## Phase C — printed parameter example reconciliation
Source U pp15–17, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf . Encode printed rounded values as half-clocks after subtracting 3 full clocks for MIN and 2 for other counters (including RPT and CSLS); MULT and packed precompensation unchanged.

| Parameter | Theoretical hex | Real-world hex | Existing integrated fixture hex |
|---|---|---|---|
| MIN | 18 | 18 | 18 |
| MULT | 41 | 41 | 41 |
| SSL | 2C | 2A | 2E |
| SSS | 29 | 2A | 2E |
| SLL | 19 | 1B | 18 |
| SLS | 19 | 1B | 18 |
| RPT | 2B | 2B | 1B |
| CSLS | 17 | 1B | 1B |
| LSL | 2F | 2C | 2F |
| LSS | 2C | 2C | 2F |
| LLL | 1A | 1C | 19 |
| LLS | 19 | 1C | 19 |
| LATE/NORMAL | 97 | 97 | 97 |
| TIME0 | 1B | 1B | 1B |
| EARLY/NORMAL | 57 | 57 | 57 |
| TIME1 | 3B | 3B | 3B |

Existing fixture matches 7/16 real-world bytes (MIN, MULT, CSLS, LATE/NORMAL, TIME0, EARLY/NORMAL, TIME1). It is not the printed Apple real-world example. Preserve as a separate legacy fixture until provenance is established. Printed example also has an internal NORMAL formula inconsistency: prose says greater of t2/4 and 7, but example uses 7 rather than 7.8336; use printed example for golden-vector tests, do not silently generalize. RPT 0x2B, not fixture 0x1B. P06/P07 clarification (U p19): acquisition uses 32 pairs (64 intervals), then mark validation; correction values 0..192 positive, 193..255 subtract 256. This is not ordinary signed int8. Example 241,37 yields mean 11 and effective FCLK 16.3404 MHz (rounded). Host recalculates parameters. No RTL changes.
