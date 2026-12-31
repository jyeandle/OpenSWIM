# Release 0.133 — voltage translation
Preliminary only; no host connection or fabrication.

Select TI SN74LVC8T245 for eight-bit host data bus, A=3.3 V candidate FPGA domain, B=5 V candidate host domain. DIR high A to B, low B to A; OE high isolates both. External pullup and hardware interlock required. Source https://www.ti.com/product/SN74LVC8T245 and https://www.ti.com/lit/ds/symlink/sn74lvc8t245.pdf (SCES584D). Manufacturer lists active, dual rails 1.65–5.5 V, Ioff and supply isolation. Verify actual host VOH against 5 V CMOS VIH before accepting; TTL-level host output may not meet threshold. Verify timing, load, turnaround and power ramp. No orderable suffix selected.

SN74LVC1T45 not selected for phase/Q3 because no dedicated OE. Source https://www.ti.com/product/SN74LVC1T45. Five independently bidirectional channels require explicit isolation, potentially separate receive and tri-state transmit buffers. Nine fixed inputs and eight fixed outputs require threshold-compatible buffers with partial power-down protection; exact parts pending. Write outputs require independent inhibit. Host power availability and exact package mapping unverified. No RTL changes.
