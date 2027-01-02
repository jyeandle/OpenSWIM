# Historical — superseded

Manual write-arm authorization is retired as a production requirement. See `hardware/WRITE_DEFAULT_POLICY.md` at the repository root. The following proposal is retained for historical reference only.

# Release 0.183 — discrete interlock implementation candidate
Use two edge-triggered D flip-flops with asynchronous clear (candidate SN74LVC2G74 or two SN74LVC1G74; exact availability and pinout unverified). FF1 records a sampled released arm button after qualification; FF2 records authorization on a subsequent debounced press. A rejected press must consume release eligibility. A local independent clock and synchronized button/request inputs are required for a synchronous implementation; asynchronous fault clear must override both state bits. Do not clock a flip-flop directly from an unconditioned switch. Final host-side WRREQ gate must independently default inhibit when local power is missing. Candidate logic netlist below is functional, not a pin-level circuit. WRDATA idle polarity remains unknown. No physical connection authorized.

```csv
block,input,output,requirement
DEBOUNCE,ARM_SWITCH,ARM_CLEAN,default released and reject bounce
SYNC,ARM_CLEAN,ARM_SYNC,independent clock
SYNC,CORE_WRREQ,REQ_SYNC,resolve asynchronous request
STATE,ARM_SYNC;REQ_SYNC;RUN_OK;DISARM,ARMED,consume rejected press and asynchronously clear on fault
FINAL_GATE,ARMED;RUN_OK;CORE_WRREQ,WRREQ_N,host powered default inhibit
DATA_GATE,ARMED;RUN_OK;CORE_WRDATA,WRDATA,verified idle polarity pending
```
