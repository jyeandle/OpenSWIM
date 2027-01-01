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
