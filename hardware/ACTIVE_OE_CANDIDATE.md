# Release 0.190 — active OE candidate
Replace passive series sinks on fast path with host-powered NAND gates, two SN74AHCT00 candidate packages. TI product page https://www.ti.com/product/SN74AHCT00 and datasheet rev L page 12 inspected: TTL inputs, 4.5–5.5 V, ±8 mA drive, fast input edges required. Positive request = NOT existing FPGA request_n; use adapter-powered inversion with default-low output bias, or future RTL polarity change (not made). RUN_OK and positive requests each default low, candidate 10k pulldowns; actively driven edges required, fault decay must be measured. NAND output actively drives OE_N. Shared RUN_OK must independently clear on fault, not depend on FPGA. Host power ramp, input leakage at VCC=0, buffer Ioff, exact propagation delay and pinout not yet verified. No claim of fail-safe operation outside rated supply. 100nF per package candidate. No schematic or RTL changes. Prior 0.189 source retrieval claims are not independently substantiated in available tool history; retain MOSFET rejection as provisional. 

```csv
gate,request_positive,qualification,output
U14A,HOST_TX_REQUEST,RUN_OK,HOST_TX_OE_SAFE_N
U14B,FIXED_TX_REQUEST,RUN_OK,FIXED_TX_OE_SAFE_N
U14C,PHASE0_REQUEST,RUN_OK,SAFE_PHASE_TX_OE_N0
U14D,PHASE1_REQUEST,RUN_OK,SAFE_PHASE_TX_OE_N1
U15A,PHASE2_REQUEST,RUN_OK,SAFE_PHASE_TX_OE_N2
U15B,PHASE3_REQUEST,RUN_OK,SAFE_PHASE_TX_OE_N3
U15C,Q3_REQUEST,RUN_OK,SAFE_Q3_TX_OE_N
U15D,GND,GND,NC
```
