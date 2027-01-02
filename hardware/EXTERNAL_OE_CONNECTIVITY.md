# Release 0.188 — external OE candidate connectivity
Seven transmit groups. Each host OE_N has 4.7k pullup to host 5V, two series NMOS sinks to common ground, upper gate RUN_OK, lower gate inverted active-low FPGA request. Each gate has 10k pulldown. Inverters powered by adapter 3V3; request inputs require default-high bias and qualified power-up behavior. Values preliminary. At 5.25V nominal sink current 1.117mA per enabled group, 7.82mA all seven; RC release depends on actual load. MOSFET threshold, guaranteed conduction at 3.3V, body diode orientation, leakage, gate transients, inverter power-off behavior and buffer Ioff not verified. No direct host pullup to FPGA. RX enable separate. No physical schematic or tests. Existing floppy net CSV has six columns and no enable field; reconcile earlier generated schematic before integration. 

```csv
group,request_n,qualification,pullup_supply,pullup_ohm,request_inverter,series_sink_1,series_sink_2,gate_pulldown_ohm
HOST_TX_OE_SAFE_N,HOST_TX_OE_N,RUN_OK,5V_HOST,4700,INV1,Q1,Q2,10000
FIXED_TX_OE_SAFE_N,FIXED_TX_OE_N,RUN_OK,5V_HOST,4700,INV2,Q3,Q4,10000
SAFE_PHASE_TX_OE_N0,PHASE_TX_OE_N0,RUN_OK,5V_HOST,4700,INV3,Q5,Q6,10000
SAFE_PHASE_TX_OE_N1,PHASE_TX_OE_N1,RUN_OK,5V_HOST,4700,INV4,Q7,Q8,10000
SAFE_PHASE_TX_OE_N2,PHASE_TX_OE_N2,RUN_OK,5V_HOST,4700,INV5,Q9,Q10,10000
SAFE_PHASE_TX_OE_N3,PHASE_TX_OE_N3,RUN_OK,5V_HOST,4700,INV6,Q11,Q12,10000
SAFE_Q3_TX_OE_N,Q3_TX_OE_N,RUN_OK,5V_HOST,4700,INV7,Q13,Q14,10000
```

## A13.00.08 — timing review
The 4.7 kOhm passive OE pullup is not accepted as the final host turnaround circuit. For illustrative total capacitance 10/20/50 pF, time to 2 V from 0 V with a 5 V pullup is approximately 24/48/120 ns (ideal RC, excludes translator disable delay). Actual thresholds and capacitance require verification. Investigate actively driven OE with independent startup isolation and direct DEV release for host data; preserve normal write capability without manual arm. Do not connect 5 V pullups directly to FPGA pins. Existing circuit remains historical candidate pending replacement and electrical qualification.
