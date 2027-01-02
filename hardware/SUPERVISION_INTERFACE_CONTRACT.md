# Release 0.205 — supervision interface contract

Four supervisor open-drain outputs require isolated noninverting qualification into the 3.3 V domain. A released open drain is not proof of valid supply: require supervisor supply validity and fail-low behavior on loss of either domain. Do not short V_SUP to 3V3 or directly join raw outputs to FPGA inputs. Exact translator and supply-valid circuit remain unselected. RX_OK is AND of four qualified rails; RUN_OK additionally requires CONFIG_DONE, INIT_N, FPGA_HOST_RESET_N and FPGA_READY, with delayed assertion and asynchronous fault clearing. FPGA_READY and RX_OK must not depend on RUN_OK. FPGA_HOST_RESET_N is the existing translated reset net; confirm against integrated sheet. No manual write arm in normal operation. Earlier write-arm requirement superseded. Supervisor manufacturer pinout and thresholds are not independently verified in available evidence; earlier claims of source retrieval must not be relied on. No schematic or ERC performed in this release.

Verification at 0.204 commit 5e4b2b51bba697c2a6a942a2d843e5936879cb12: regression 44/44 job 164141268269; synthesis job 164142308122 success; FPGA run 53010558826 all 16 success. Board final Fmax MHz standard write 100.63, experimental write 100.38, standard read-only 106.50, experimental read-only 104.50. External timing unqualified. Earlier failed logs unavailable.

## A13.00.16 — fail-low rail interface candidate
Use four independent optocoupler channels as a screening alternative to direct open-drain translation. For each channel, connect LED anode through a current-setting resistor to V_SUP and cathode to the raw active-low RESET output **only if an additional inversion stage is used**; direct LED sinking would indicate fault, not valid. Preferred candidate instead uses a V_SUP-domain pull-up on RESET, driving a normally-off transistor LED current sink through a resistor. LED current therefore represents released RESET with supervisor supply present. On the 3V3 side use a phototransistor collector at 3V3 and emitter with pull-down to GND, feeding a Schmitt input; dark state is low. This is a topology candidate, not a selected component or approved schematic. A separate V_SUP-valid gate is mandatory because RESET may release before supervisor operation is guaranteed. Check minimum CTR across temperature/aging, leakage, saturation, propagation on fault, supply ramp and backfeed. Do not use slow optocouplers on the /DEV data turnaround path. Common ground remains; optical coupling is for domain isolation, not safety isolation.

Threshold screening: existing 0.1% divider ranges are core 1.036238–1.059790 V, auxiliary 2.368092–2.423996 V, IO 3.087372–3.160748 V, host UV 4.703776–4.816416 V, host OV 5.178026–5.302187 V. These are historical calculated ranges, not accepted rail limits. For each undervoltage channel require minimum trip >= device minimum operating voltage plus fault-response droop allowance, and maximum release threshold below minimum normal regulated voltage including ripple. For OV require maximum trip <= device maximum operating voltage minus overshoot allowance, and minimum trip above maximum normal rail. Include hysteresis, input leakage and temperature. If no overlap, tighten regulator tolerance or redesign supervision rather than accept an unsafe threshold. Host window topology and polarity remain to verify.

Use FPGA_HOST_RESET_N consistently for translated reset; older HOST_RESET_N shorthand in SUPERVISION_LOGIC.md is not a separate net. Historical write-arm statement is superseded by WRITE_DEFAULT_POLICY.md; electrical output qualification remains. No schematic, RTL or physical qualification performed in this checkpoint.

## A13.00.17 — operating-limit screening
Lattice DS1044 (2015), recommended operating conditions, https://www.mouser.com/datasheet/2/225/lattice_ECP5-1174597.pdf, and FPGA-DS-02012-3.3 (2024), table 3.11 (mirror https://www.scribd.com/document/878498458/Fpga-Ds-02012-3-3-Ecp5-Ecp5g-Family-Data-Sheet-1), support screening limits 1.045–1.155 V core, 2.375–2.625 V aux, 3.135–3.465 V LVCMOS33. Existing 0.1% divider minima fall below these by 8.762, 6.908 and 47.628 mV respectively. Reject existing dividers for final qualification. Screening alternatives with 10k lower resistor, 0.1% independent tolerance and 396–404 mV reference:

| Rail | Upper kOhm | Min trip V | Max trip V | Margin above minimum V |
|---|---:|---:|---:|---:|
| core | 16.9 | 1.063903 | 1.088127 | 0.018903 |
| aux | 50.5 | 2.391804 | 2.448284 | 0.016804 |
| io | 69.8 | 3.154557 | 3.229565 | 0.019557 |

Not approved values: check actual available resistor series, supervisor input leakage, hysteresis, response delay, regulator minimum output and ripple before schematic changes. Negative or insufficient dynamic margin is a failure. No physical or RTL change. Current manufacturer revision and exact part still require signoff.

## A13.00.18 — combined regulator screening
TI SLVSAM2E section 7.5, https://www.ti.com/lit/ds/symlink/tps62162.pdf, specifies initial PWM accuracy +/-3%, power-save -3.5/+4%, excluding line/load effects and external adjustable divider. At nominal 1.1 V and 3.3 V, PWM minima are 1.067 and 3.201 V; power-save minima 1.0615 and 3.1845 V. Against A13.00.17 maximum trip values 1.088127 and 3.229565 V, PWM clearance is -21.127 and -28.565 mV, power-save clearance -26.627 and -45.065 mV. Reject these regulator/supervisor pairings as currently dimensioned. PG falling threshold 87–93% cannot substitute for FPGA 95% minimum. Even optimizing the divider, core minimum trip 1.045 V implies max trip at least 1.06611 V from reference tolerance alone, leaving under 1 mV PWM clearance and negative power-save clearance before resistor tolerance. For IO, 3.135 V implies max trip at least 3.19833 V, leaving 2.67 mV PWM clearance and negative power-save clearance. Screen tighter regulators and/or more accurate supervisors; do not merely raise nominal voltage without checking upper operating limits. Auxiliary LDO accuracy not independently checked in this iteration. No schematic or RTL change.

## A13.00.19 — replacement component screening
Manufacturer product pages retrieved: https://www.ti.com/product/TPS62825A (2 A forced PWM, 2.4–5.5 V input, adjustable 0.6–4 V, 1% feedback accuracy, 470 nH nominal inductor); https://www.ti.com/product/TPS7A20 (300 mA, 1.5% maximum output tolerance); https://www.ti.com/product/TPS3703 (0.7% maximum threshold accuracy, adjustable/window options, open-drain reset). Select TPS62825A as preferred buck candidate for both core and IO, retain TPS7A20 auxiliary candidate, screen TPS3703 as replacement monitor. Exact ordering suffixes and threshold realization not selected.

Idealized UV screening, excluding divider errors, hysteresis, ripple, line/load effects not included in quoted accuracy, and response delay:
| Rail V | Reg min V | Target trip V | Trip min V | Trip max V | Fault margin mV | Normal margin mV |
|---|---|---|---|---|---|---|
| 1.1 | 1.0890 | 1.067 | 1.05953 | 1.07447 | 14.53 | 14.53 |
| 2.5 | 2.4625 | 2.43 | 2.41299 | 2.44701 | 37.99 | 15.49 |
| 3.3 | 3.2670 | 3.2 | 3.17760 | 3.22240 | 42.60 | 44.60 |

These are target thresholds, not verified available TPS3703 options. Positive static margins justify further screening only. Verify actual adjustable threshold accuracy and hysteresis, feedback divider tolerances, dynamic response and supply-loss isolation. No schematic or RTL changes.
