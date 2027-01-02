# Historical — superseded

Manual write-arm authorization is retired as a production requirement. See `hardware/WRITE_DEFAULT_POLICY.md` at the repository root. The following proposal is retained for historical reference only.

# Release 0.184 — discrete state equations
Encoding Q1 Q0: 00 DISARMED, 01 WAIT_RELEASE, 10 READY_TO_ARM, 11 ARMED.
K = RUN_OK AND NOT DISARM. A = debounced synchronized arm level. W = synchronized request.
D1 = K AND ((Q1 AND Q0) OR (NOT Q1 AND Q0 AND NOT A) OR (Q1 AND NOT Q0 AND (NOT A OR NOT W))).
D0 = K AND ((NOT Q1 AND NOT Q0) OR (NOT Q1 AND Q0 AND A) OR (Q1 AND NOT Q0 AND A) OR (Q1 AND Q0)).
Both flip-flops require asynchronous clear on loss of K, with qualified reset release. Physical write permission uses live independent inhibit and raw request, not solely synchronized request. Synchronization latency can admit a concurrent request at arming; physical timing and safe rejection remain unresolved. WRDATA idle and WRREQ polarity unverified.
Compared equations against existing WRITE_ARM_TRANSITIONS.csv: 64 rows, 0 mismatches. This is a software Boolean comparison, not circuit simulation. No pin-level schematic or hardware qualification.
