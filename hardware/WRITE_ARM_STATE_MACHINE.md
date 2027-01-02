# Historical — superseded

Manual write-arm authorization is retired as a production requirement. See `hardware/WRITE_DEFAULT_POLICY.md` at the repository root. The following proposal is retained for historical reference only.

# Release 0.182 — write arm state machine candidate
Physical implementation pending. ARM is a debounced momentary physical input, not a software register. States DISARMED, WAIT_RELEASE, READY_TO_ARM, ARMED. Any loss of RUN_OK or physical disarm asynchronously clears arm and returns DISARMED. On qualified startup enter WAIT_RELEASE; observe ARM low before READY_TO_ARM. In READY_TO_ARM accept a new rising ARM edge only if core_wrreq=0; rejected edge returns WAIT_RELEASE. ARMED persists until fault or physical disarm. WRREQ_N = NOT (RUN_OK AND ARMED AND core_wrreq), conditional on unverified active-low polarity. WRDATA idle polarity unresolved. No auto rearm with held button. Hardware implementation requires debounce, edge capture, asynchronous reset and host-powered default inhibit; do not implement solely in FPGA. Simultaneous request/arm timing must be resolved with setup/hold and safe rejection. No physical circuit or tests claimed.
