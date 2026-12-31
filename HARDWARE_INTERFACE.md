# OpenSWIM hardware interface — preliminary

Reference RTL: swim_top.vhd, timing baseline c8357dd4f8422aafdb86a90011bdcb38afc7d21a. No physical pin assignments are verified.

| Logical port | Direction | Width | Adapter requirement |
|---|---|---:|---|
| clk | input | 1 | Local 96 MHz clock |
| reset_n | input | 1 | Verify host reset polarity and electrical levels |
| fclk | input | 1 | Verify source and clock-domain constraints |
| dev_n | input | 1 | Verify host select timing |
| address | input | 4 | Verify register select mapping |
| host_data_in | input | 8 | Host bus receive path |
| host_data_out | output | 8 | Host bus transmit path |
| host_data_oe | output | 1 | Direction/enable interlock; default disabled |
| rddata_n | input | 1 | Verify polarity and pulse width |
| sense | input | 1 | Verify physical sense routing |
| phases | output | 4 | Verify phase functions and electrical drive |
| phases_oe | output | 4 | Individual output enables; default disabled |
| drive1, drive2 | output | 2 | Verify polarity and drive selection |
| wrreq, wrdata | output | 2 | Inhibit physical writes until bench qualification |
| ism_mode | output | 1 | Diagnostic unless physical mapping proves otherwise |

40 logical I/O bits (18 inputs, 22 outputs). These are not package pin numbers. Phase input/readback and Q3/HDSEL behavior require investigation before claiming full replacement.

## Electrical design gates

- Obtain original 344S0061-A package drawing or verified host schematic and reconcile every pin including supply, ground, clocks and no-connects.
- Select translators based on measured or documented voltage thresholds, direction, propagation delay, power-off isolation and output drive. Do not directly connect 5 V signals to unqualified FPGA pins.
- Ensure external hardware holds bus and phase drivers disabled and write gate inactive during FPGA configuration, reset and power sequencing.
- Derive host and floppy timing budgets, including translator delays, before assigning board-specific constraints. Do not treat unconstrained internal timing as interface timing proof.
- Validate read-only first, then write into expendable media after bench checks.

FPGA evaluation device ECP5-25K CABGA256 speed 6 is a candidate, not a finalized physical part or board. No schematic, PCB or pin constraints are released by this document.
