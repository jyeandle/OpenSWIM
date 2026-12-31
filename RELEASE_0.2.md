# OpenSWIM 0.2
Adds independent synchronous IWM soft-switch latch bank and ISM mode register. Prior 0.1 files retained unchanged. Not integrated or compiled.

IWM switch vector bits 0..7: phase 0..3, motor, drive, L6, L7. Reset all zero is provisional. Access strobe must be qualified externally and asserted once per bus cycle. Post-access register selection is not implemented.

ISM mode module: entry sets bit 6; set/clear masks; falling FIFO-clear bit generates initialization pulse; write error clears ACTION in write mode. Exit is blocked if prior motor command bit is set; this is a conservative approximation, not verified delayed MOTOREN behavior. Simultaneous set/clear prioritizes set; external interface must prevent simultaneous strobes. FIFO pulse is an abstraction; actual reset timing remains unresolved.

Original 0.1 mode switch remains unmodified and requires motor gating and integration in a later release. Pin mapping, host timing, RAM pointer behavior and datapath not verified. Do not use as physical replacement.

Sources: https://bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf (mode and register tables); https://lisalist2.com/lisalist1/att-0818/APPLE_2_SWIM_SPEC_19870929.pdf (combination logic).
