# Apple SWIM reference reconciliation — FPGA branch
Baseline e0b472ee9bbae28dcc73731f39cb19bc12c12dae (Release 0.207). This branch is authoritative; no main or reconciliation-branch source imported.
Primary source: Apple SWIM Chip User's Reference rev 1.5, 11 Jan 1988, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf . Printed page numbers below. Extracted text reviewed; scan diagrams and physical timing still require independent verification.

| ID | Apple page | Branch finding | Disposition |
|---|---|---|---|
| A01 | 21 | swim_ism_registers initializes and resets phase to F0 | implemented; retain |
| A02 | 21 | phase input readback implemented behind EXPERIMENTAL_PHASE_READBACK=false | promote after regression |
| A03 | 4,21 | shared phase latch optional; swim_top preserves direction mask in IWM when enabled, contrary to forced output requirement | correct direction and test mode transitions |
| A04 | 4,22 | Q3 input on reset required; experimental Q3 capture defaults false and top enables it only in ISM | audit IWM and ISM capture selection, do not import discarded architecture |
| A05 | 4,25 | DAT1BYTE follows FIFO-ready handshake while selected | implemented; verify existing test |
| A06 | 25 | handshake bit 4 uses raw mode bit, not effective delayed motor | connect effective motor state and test timeout |
| A07 | 11 | IWM handshake reserved low six bits currently zero | change to ones with regression |
| A08 | 21 | parameter RAM pointer resets on reset and register 6; increments on reads/writes | implemented; verify wrap |
| A09 | 21 | timing parameter byte mapping matches named fields | mapping present; semantics not verified |
| A10 | 11 | IWM underrun status uses not under; write-state qualification and sticky behavior need audit | open |
| A11 | 12 | IWM clock division and motor timer semantics need verification | open |
| A12 | 13–20 | programmable receive transition resolution, correction acquisition and ACTION-dependent reads not established | open; inspect dedicated modules |
| A13 | 4 | board ALLOW_WRITE defaults true; standalone core false | retain board normal write policy; independent fault inhibition |
| A14 | 24–25 | first-error latch and FIFO occupancy handshake present; error mapping and CRC alignment provisional | audit |
| A15 | 4 | physical pin polarity and package-specific signals | retain hardware candidate status; verify against scan |

This is an initial source audit, not a completed compatibility claim. No RTL changed. Next: A07 focused regression and correction, then A03/A06 and Q3 timing. Run existing VHDL, synthesis and FPGA workflows on this branch; report actual results, including speed grades where configured. No hardware qualification implied.
