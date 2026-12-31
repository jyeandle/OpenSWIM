# Release 0.176 — supervision logic candidate

Not a physical circuit or qualified component selection.

`ALL_OK = CORE_1V1_OK AND AUX_2V5_OK AND IO_3V3_OK AND HOST_5V_OK AND CONFIG_DONE AND INIT_N AND HOST_RESET_N AND FPGA_READY`

`RUN_OK` asserts only after ALL_OK remains true for a yet-to-be-specified qualification interval; any false input asynchronously clears qualification. Timer must restart after every fault. FPGA_READY must not depend on RUN_OK. Configuration reset remains separate. Host-side output-enable logic must be powered and default disabled even if FPGA power is absent.

For each transmit path, `PHYSICAL_OE_N = NOT RUN_OK OR FPGA_REQUEST_N`. The physical implementation must guarantee safe state with missing supplies and floating FPGA pins; Boolean logic alone does not establish that. RX enable requires separate startup qualification: it must allow host reset observation before RUN_OK, avoiding a circular dependency. Host reset input must have a defined asserted default when RX is disabled. Write arm independently clears on fault.

| Path | Safe output enable net |
|---|---|
| HOST_TX | HOST_TX_OE_SAFE_N |
| FIXED_TX | FIXED_TX_OE_SAFE_N |
| PHASE0_TX | SAFE_PHASE_TX_OE_N0 |
| PHASE1_TX | SAFE_PHASE_TX_OE_N1 |
| PHASE2_TX | SAFE_PHASE_TX_OE_N2 |
| PHASE3_TX | SAFE_PHASE_TX_OE_N3 |
| Q3_TX | SAFE_Q3_TX_OE_N |

Thresholds, tolerances, hysteresis, delay, supervisor parts, level isolation and physical schematic remain pending. RTL release 0.163 resets the core on RUN_OK loss; host reinitialization is still required. Truth tables are generated expected vectors, not hardware test results.
