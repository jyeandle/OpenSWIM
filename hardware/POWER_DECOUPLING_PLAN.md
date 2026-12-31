# Release 0.158 — preliminary power connectivity (not fabrication approved)
Derived from candidate inventory, not independent manufacturer verification.
```csv
supply,net,candidate_balls,local_100nF_planning_quantity
GND,GND,A1 A16 D2 D15 F8 F9 G8 G10 H1 H8 H9 H10 H16 J8 J9 J10 K6 K7 K8 K9 K10 N2 N15 T1 T5 T12 T16,0
VCCIO0,3V3,F6 F7,2
VCCIO1,3V3,F10 F11,2
VCC,1V1,G6 G7 G9 L8 L9 L10,6
VCCAUX,2V5,G11 L7,2
VCCIO7,3V3,H6 H7,2
VCCIO2,3V3,H11 J11,2
VCCIO6,3V3,J6 J7,2
VCCIO3,3V3,K11 L11,2
VCCIO8,3V3,L6,1
```
Planning allowance: 21 x 100 nF ceramic (one per non-ground supply ball), 3 x 4.7 uF ceramic (one per rail), regulator input/output capacitors additional per exact regulator data sheet. These are budgeting assumptions, not validated PDN design. Verify effective capacitance under DC bias, impedance targets, package escape, regulator stability, startup and sequencing, all bank voltage requirements and manufacturer decoupling guidance. Place local capacitors near associated supply/ground vias; minimize loop inductance. Do not route or energize until exact-device pinout independently verified. Bench 5 V supply separate from host 5 V, common ground, no backfeed. Candidate 1.1 V 500 mA, 2.5 V 150 mA, 3.3 V 250 mA direct load plus auxiliary LDO input 150 mA. No schematic or ERC yet. Prior symbol remains provisional. No RTL/LPF changes.
