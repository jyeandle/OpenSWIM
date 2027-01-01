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
