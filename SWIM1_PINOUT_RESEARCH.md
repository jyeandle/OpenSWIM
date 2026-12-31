# SWIM1 PLCC44 pinout research — NOT FOR PCB RELEASE

Candidate package: 344S0061-A PLCC44. Source: Macintosh LC schematic redraw, sheet 6, https://oldcrap.org/wp-content/uploads/2023/11/apple-macintosh-lc-schematics.pdf . Extracted search description, not independently checked against drawing image.

Candidate pin assignments: RESET# 25, DEV# 43, A0..A3 37/40/41/42, D0..D7 4/5/8/9/13/14/15/18, PH0..PH3 35/32/36/31, SENSE 21, ENBL2# 19, ENBL1# 20, Q3 27, HDSEL 38, PCLK 26, RDDATA 24, DAT1BYTE 33, MOTOEN# 10, 3.5SEL# 16. All provisional.

BLOCKER: extracted source lists pins 2 and 3 as both ground and WRDATA/WRREQ#. Do not assign these pins or any power pins until the original drawing is inspected and cross-checked. No unlisted pins may be assumed NC. Clock mapping and polarity unresolved.

Cross-check sources: https://www.macdat.net/files/pdf/apple/schematics/bomarc/mac_iisi.pdf ; https://www.macdat.net/files/pdf/apple/schematics/bomarc/mac_iicx.pdf ; Apple SWIM Chip User's Reference. Q3, HDSEL and phase input/readback are RTL interface gaps. No board pin constraints or RTL changes authorized by this research.
