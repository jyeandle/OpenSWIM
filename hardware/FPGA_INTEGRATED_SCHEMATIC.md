# Release 0.198
Eight units of U1, 32 balls each, 256 unique candidate pins, 113 wired labels, 141 unassigned and two write outputs unwired. All pins passive pending verification. Supersedes standalone FPGA power sheet for future integration; do not include both. No parser/ERC, physical footprint or inter-sheet connectivity validation. Local labels only.

## Release 0.202 supersession
115 wired labels including P13 CORE_WRREQ and T15 CORE_WRDATA; 141 unassigned balls remain open. Local labels only; no inter-sheet electrical connection yet.

## A13.00.02 — current FPGA baseline reconciliation

All 53 LPF logical port/ball pairs match the integrated CSV RTL assignments; the CSV contains 256 unique ball rows. Retain these candidate assignments and the 96 MHz internal clock. Speed grade 8 supersedes grade 6 for prototype selection; candidate ordering code LFE5U-25F-8BG256C requires manufacturer ordering and availability confirmation. This is a repository consistency check, not independent package or schematic pin verification. Normal writes remain populated; no manual arm or read-only default. Verify symbol pin numbers, supply/configuration balls, footprint and cross-sheet connectivity before fabrication.
