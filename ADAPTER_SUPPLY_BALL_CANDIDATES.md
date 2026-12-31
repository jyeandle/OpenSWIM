# Release 0.154 — candidate supply map
Source: Numato Mimas ECP5 Mini schematic v2.1 page 6, U3H LFE5U-45F-7BG256I, https://docs.numato.com/wp-content/uploads/2022/02/Mimas_ECP5_Mini_SCH_V2.1.pdf . All 48 coordinates agree with prior 41 candidates and complete seven missing coordinates. This is a different density in same package, not authoritative 25F verification. Lattice FPGA-DS-02012-3.4 section 4.3.2 confirms matching supply counts for 25F and 45F, not coordinates.
VCC: G6 G7 G9 L8 L9 L10
VCCAUX: G11 L7
GND: A1 A16 D2 D15 F8 F9 G8 G10 H1 H8 H9 H10 H16 J8 J9 J10 K6 K7 K8 K9 K10 N2 N15 T1 T5 T12 T16
VCCIO0: F6 F7
VCCIO1: F10 F11
VCCIO2: H11 J11
VCCIO3: K11 L11
VCCIO6: J6 J7
VCCIO7: H6 H7
VCCIO8: L6
Automated checks: 48 distinct coordinates, zero overlaps with 53 candidate LPF signals. Manufacturer exact-device ball map and configuration audit remain mandatory before fabrication. No RTL or LPF changes.
