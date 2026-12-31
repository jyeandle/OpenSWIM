# Superseded by release 0.200
Read-only population is no longer the default. See WRITE_DEFAULT_POLICY.md.

# Release 0.187 — read-only prototype population policy
Initial adapter population shall omit both physical write transmit paths. Do not connect FPGA core_wrreq/core_wrdata to host socket. Do not assume floating host WRREQ is safe: verify original 344S0061-A pin mapping, inactive polarity, host loading and required bias before any host connection. Candidate active-low WRREQ would require host-referenced inactive-high bias, but value and topology are not approved. WRDATA idle polarity and loading remain unresolved. No jumper or software override in initial population. Experimental write-arm guard remains deferred until asynchronous boundary and physical timing are qualified. This policy does not establish safe read-only operation on real hardware. Continue external OE, clock, integration and pin verification independently.
