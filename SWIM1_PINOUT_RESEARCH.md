# SWIM1 PLCC44 pinout research — NOT FOR PCB RELEASE

Candidate package: 344S0061-A PLCC44. Source: Macintosh LC schematic redraw, sheet 6, https://oldcrap.org/wp-content/uploads/2023/11/apple-macintosh-lc-schematics.pdf . Extracted search description, not independently checked against drawing image.

Candidate pin assignments: RESET# 25, DEV# 43, A0..A3 37/40/41/42, D0..D7 4/5/8/9/13/14/15/18, PH0..PH3 35/32/36/31, SENSE 21, ENBL2# 19, ENBL1# 20, Q3 27, HDSEL 38, PCLK 26, RDDATA 24, DAT1BYTE 33, MOTOEN# 10, 3.5SEL# 16. All provisional.

BLOCKER: extracted source lists pins 2 and 3 as both ground and WRDATA/WRREQ#. Do not assign these pins or any power pins until the original drawing is inspected and cross-checked. No unlisted pins may be assumed NC. Clock mapping and polarity unresolved.

Cross-check sources: https://www.macdat.net/files/pdf/apple/schematics/bomarc/mac_iisi.pdf ; https://www.macdat.net/files/pdf/apple/schematics/bomarc/mac_iicx.pdf ; Apple SWIM Chip User's Reference. Q3, HDSEL and phase input/readback are RTL interface gaps. No board pin constraints or RTL changes authorized by this research.

## Release 0.90 reconciliation

Direct PDF text extraction, sheet 6, explicitly identifies WRDATA=2, /WRREQ=3, VCC=11/22/30/44, GND=12/23/34. This supersedes the earlier extraction conflict, but is not independent physical verification. The redraw labels UJ1 SWIM_343S0061, not the exact 344S0061-A marking; package applicability must be checked. Pins 1,6,7,17,28,29,39 remain unresolved (pin 1 appears without a signal label). Do not infer NC. PDF screenshot retrieval failed; independent original schematic and package inspection remain required.

## Release 0.91 — primary specification reconciliation
Apple drawing 343S0061-A (1988), sheet 2, Figure 1: https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_343S0061-A_1988.pdf#page=2 . Extracted figure resolves pin 1 GND; pins 6,7,17,28,29,39 NC; pin 26 FCLK; pin 42 A3 or RW. Complete candidate map by pin 1–44: GND, WRDATA (polarity verify), /WRREQ (label verify), D0,D1,NC,NC,D2,D3,/MOTOEN,VCC,GND,D4,D5,D6,/3.5SEL,NC,D7,/ENBL2,/ENBL1,SENSE (polarity verify),VCC,GND,RDDATA,/RESET,FCLK,Q3/HDSEL,NC,NC,VCC,PH3,PH1,DAT1BYTE,GND,PH0,PH2,A0,HDSEL,NC,A1,A2,A3/RW,/DEV,VCC. Supersedes earlier unresolved list. Software reference extracted figure has inconsistent numbering; prioritize hardware specification but inspect actual figure and verify 344S0061-A applicability before fabrication. No RTL or PCB release.

## Release 0.131 — logical interface reconciliation and evidence gate
Original Apple specification and user reference URLs could not be retrieved during this review. Earlier claims of independent primary-source verification are not substantiated by this review. All 44 candidate pin assignments remain provisional; no PCB release.

| Candidate package signals | RTL interface | Remaining adapter requirement |
|---|---|---|
| D0–D7 | host_data_in/out, host_data_oe | Bidirectional translation and turnaround |
| A0–A3/RW, /DEV, /RESET, FCLK | address, dev_n, reset_n, fclk | Confirm pin 42 function and timing |
| PH0–PH3 | phase_in, phases, phases_oe | Independent bidirectional translation |
| Q3/HDSEL | q3_in, q3_hdsel_out, q3_hdsel_oe | Direction control, capture timing and contention |
| HDSEL | ism_head_select | Verify dedicated pin semantics |
| /MOTOEN, /ENBL1, /ENBL2 | motor_state, drive1, drive2 | Candidate inversion, verify polarity |
| /3.5SEL | drive35_n | Verify polarity and reset |
| DAT1BYTE | dat1byte | Verify timing and mode qualification |
| RDDATA, SENSE | rddata_n, sense | Verify polarity and input thresholds |
| WRDATA, /WRREQ | wrdata, wrreq | Verify polarity; independent hardware write inhibit |
| VCC, GND, NC | adapter only | Verify exact package, power and NC pins |

Release 0.130 regression workflows 52947685949 and 52947685970 passed; release 0.129 FPGA workflow 52947580525 passed. Internal timing is not external interface qualification. Q3 capture remains experimental and asynchronous sampling remains unqualified. No pin constraints or fabrication authorized.
