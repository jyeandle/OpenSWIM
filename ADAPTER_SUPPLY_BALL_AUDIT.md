# Release 0.153
Secondary references (not manufacturer qualification): https://github.com/sharebrained/library-kicad/blob/master/lattice.lib (BG256 symbol, aliases 12F); https://caeis.etech.fh-augsburg.de/beckmanf/eboard.git/tree/kicad/lib/eboard_fpga.kicad_sym (25F symbol). Core/aux/GND from first, bank 0/2/6 from second. Candidate coordinates:
VCC: G6 G7 G9 L8 L9 L10
VCCAUX: G11 L7
GND: A1 A16 D2 D15 F8 F9 G8 G10 H1 H8 H9 H10 H16 J8 J9 J10 K6 K7 K8 K9 K10 N2 N15 T1 T5 T12 T16
VCCIO0: F6 F7
VCCIO2: H11 J11
VCCIO6: J7 J6
41 distinct supply balls; overlaps with candidate LPF: []. Remaining seven VCCIO balls pending (banks 1,3,7,8). Manufacturer verification required for all. Do not fabricate.
Standard constrained job 164103066511 run 52999854197 passed 107.52 MHz, async-async 9.59 ns, input-register 8.29 ns, register-output 10.10 ns. Experimental 114.85 MHz. No RTL or LPF changes.
