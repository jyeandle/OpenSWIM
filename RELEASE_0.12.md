# Release 0.12 — timing parameter interface
Apple SWIM Chip User's Reference rev 1.5, pp. 13–18, 21, 24, 28–29: https://bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf
Hardware-observed MFM fixture: https://lkml.iu.edu/2609.0/09898.html (Finn Thain, 2026-09-04).
Added named raw parameter byte decoder and RAM write/read regression fixture. No default RAM initialization added. Packed subfields deliberately remain raw until verified. Decoder not connected to timing engine; transition-space and correction machines remain incomplete.
Corrected handshake CRC polarity and first-error retention; simultaneous error priority and clear/event arbitration provisional. FIFO initialization no longer clears error register. Mark-read error and full overrun/underrun semantics remain unresolved.
No compiler available; tests not executed. Not hardware-ready.
