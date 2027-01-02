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

## A13.00.09 — active circuit reuse and direct host release candidate
Retain existing U14/U15 NAND schematic and active-low FPGA request pin assignments. For host data only, evaluate a host-powered TTL-input OR gate after U14A: HOST_TX_OE_FINAL_N = HOST_TX_OE_SAFE_N OR HOST_DEV_N (raw host /DEV, not sampled FPGA signal). Other six groups unchanged. This permits direct asynchronous deselection without traversing FPGA capture or request inverter. Candidate SN74AHCT1G32 subject to exact datasheet, power-off leakage, host loading and propagation qualification. Do not substitute this gate into the schematic until verified. The extra gate also delays assertion and FPGA-request release; account for both paths. Truth table (RUN_OK, FPGA_REQUEST_N, HOST_DEV_N, existing OE_N, proposed OE_N):
```csv
0,0,0,1,1
0,0,1,1,1
0,1,0,1,1
0,1,1,1,1
1,0,0,0,0
1,0,1,0,1
1,1,0,1,1
1,1,1,1,1
```
Only 1,0,0 enables host data. No manual write arm or read-only restriction is introduced. Existing NAND and inverter chain still requires partial-power and startup qualification; Boolean verification is not electrical validation. No RTL or LPF change.
