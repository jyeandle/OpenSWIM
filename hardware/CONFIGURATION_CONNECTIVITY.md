# Release 0.159 — configuration connectivity proposal
Not a validated schematic. Ball numbers inherited from candidate inventory; independent exact-device verification outstanding.
- TDO: M10
- CCLK: N9
- CFG0: N10
- DONE: P9
- CFG1: P10
- CSN: R8
- PROGRAMN: R9
- CFG2: R10
- TDI: R11
- MISO: T7
- MOSI: T8
- INITN: T9
- TCK: T10
- TMS: T11
Candidate W25Q32JV 3.3 V SPI NOR, exact suffix and boot compatibility pending. Proposed master SPI single-bit boot: FPGA CCLK to flash CLK, FPGA MOSI to DI, MISO from DO, CSN to /CS; verify native direction and multiplexing against configuration guide before connection. Flash /CS default high; WP/HOLD bias per exact flash and selected boot mode. CFG0/1/2 strap values deliberately unresolved pending authoritative mode table. PROGRAMN open-drain reset request; INITN and DONE monitoring and pullups subject to exact electrical requirements. JTAG connector logical signals TCK/TMS/TDI/TDO/GND/VREF; VREF sense only, no programmer power injection; physical connector pin order pending. Candidate 96 MHz oscillator separate from host FCLK. RUN_OK external qualification must require valid rails, DONE, INITN, host reset released, FPGA_READY; fault disables drivers independently. Verify flash image format and size, boot clock, startup time relative to first host access, blank/corrupt flash, interrupted programming, rail permutations and recovery. No fabrication, no RTL/LPF changes. No claim of manufacturer verification or ERC.
