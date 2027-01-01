# IWM receive window qualification

Source: Apple IWM Device Specification rev 19, printed p.4; SWIM engineering drawing 343S0061-A sheet 53. Scaling below is a hypothesis pending primary drawing clock-path verification, not a production requirement.

| Divider | Internal minimum | 1/01 boundary | 01/001 boundary | Last 001 count |
|---|---:|---:|---:|---:|
| 7 | 7 | 21 | 35 | 48 |
| 8 | 8 | 24 | 40 | 55 |

For each divider, exercise counts immediately below, at and above each boundary (7,21,35,49 or 8,24,40,56). Verify nominal 1, 01, 001 at divider*2, divider*4, divider*6. Below-minimum and above-maximum behavior must be established from the drawing before asserting expected outputs. Test each boundary with multiple initial phase offsets, including asynchronous input synchronizer latency. Candidate external FCLK scaling is 2 for fast and 4 for slow; quantize using floor of elapsed internal ticks, not isolated scaled integer endpoints. Confirm actual prescaler phase/reset semantics before implementation.

Test both Macintosh 15667200 Hz and Apple II 14318000 Hz, all four timing selections. Independent media stimulus and host polling must not depend on DUT recovered ticks. Preserve legal GCR stream tests and record invalid-media tests separately. Verify mode bits 1:0 independently; current byte-transfer tests do not prove latch/port semantics. Retain existing production RTL until exact boundary expectations are confirmed.

FPGA gate: speed grade 8, 96 MHz, both core and board on both platforms, programmable MFM + Q3, normal writes enabled.

## Mode-bit reconciliation
SWIM Chip User's Reference rev 1.5 printed p.12 defines mode bit 0 as internal MSB capture during /DEV low for valid-read determination, not a whole-byte latch selector. Bit 1 selects asynchronous availability-based transfer versus synchronous byte-boundary transfer. Correct experimental D7 enable decode to mode bit 0; do not require config bit 5 or mode bit 1. Existing experimental host D7 hold is only a candidate, not proof of the internal valid-read mechanism. Keep production default unchanged pending integrated qualification.

## MSB candidate mapping checkpoint
FPGA run 213, seed 1, speed 8: Mac core off/on 140.31/139.41 MHz, COMB 2778/2786, FF 985/987; Apple II board off/on 132.10/132.21 MHz, COMB 2808/2789, FF 991/993. Mac board on 136.26 MHz, 2798 COMB, 993 FF; Apple II core off 126.31 MHz, 2764 COMB, 985 FF. Remaining two jobs pending at checkpoint. All six use zero BRAM/DSP. Functional mode matrix passes current availability-based model; synchronous semantics and physical MSB capture timing remain unqualified. Do not infer production promotion from mapping alone.

## User-supplied synchronous/asynchronous requirements (A11.59)
Mode bit 1 selects synchronous (0) or asynchronous (1); bit 0 remains independent. Synchronous RX candidate must model transparent shifting, MSB framing, freeze interval and possible one-FCLK bit-6 suppression. Existing one-cell expiration is only a hypothesis, not complete implementation. Synchronous TX requires Q6/Q7 initiation, last-write-wins load windows, zero extension and ten-bit FF self-sync; asynchronous TX retains pending buffer and sticky underrun. User supplied nominal Apple II Q3 period 500 ns, window recurrence 8 Q3 periods, duration 2 Q3 periods, nominal byte 64 Q3 periods. Verify recurrence versus byte-load cadence, clock scaling on Macintosh, exact freeze duration, bit-6 behavior, and whether asynchronous mode bypasses Q3 serial timing only or also host OR-edge capture before changing production. ISM DAT1BYTE reflects selected FIFO availability; verify package pin assignments and setup bit 0 direction control rather than assuming automatic HDSEL on ISM entry. These are user-provided requirements pending independent primary-source reconciliation, not verified Apple timing. Preserve existing production settings and normal writes.


### A11.75 synchronous TX observation defect
Diagnostic run 456 (commit b1109c8) records Macintosh mode 3 refill start at 211352662601 fs, first pulse at 211744778115 fs, procedure return at 211850000000 fs and eighth pulse at 226036443867 fs. The first pulse preceded return by 105221885 fs. All eight pulses are present; the sequential wait missed the first. Commit 6cc93ce counts continuously before access and checks for extra pulses; its CI remains pending at this record. No RTL correction is justified by this particular failure. Active 2 MHz symmetric Q3 is a controlled stimulus, not Macintosh physical Q3 qualification. FPGA run 226, MSB capture off, sync TX on, seed 1 speed 8: Mac core 128.83 MHz / 2774 COMB / 992 FF; Mac board 139.06 / 2783 / 998; Apple II core 132.61 / 2745 / 992; Apple II board 132.84 / 2791 / 998. Production candidate remains disabled.
