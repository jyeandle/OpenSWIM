# Historical — superseded

Manual write-arm authorization is retired as a production requirement. See `hardware/WRITE_DEFAULT_POLICY.md` at the repository root. The following proposal is retained for historical reference only.

# Release 0.185 — minimized write arm logic
D0 = K AND (A OR XNOR(Q1,Q0)).
D1 = K AND ((Q0 AND (Q1 OR NOT A)) OR (Q1 AND (NOT A OR NOT W))).
Verified against 64 existing vectors, 0 mismatches.
Functional gate allocation: inverter A, inverter W, XNOR Q1/Q0, OR A/XNOR, AND K/D0 intermediate, OR Q1/not A, AND Q0/intermediate, OR not A/not W, AND Q1/intermediate, OR two products, AND K/D1 intermediate. Total 11 gates plus two state flip-flops; shared K generation additional. Candidate LVC single/dual/quad gates, exact packages not selected. Asynchronous clear and reset release separate. Concurrent raw request during arm remains unresolved; do not connect write path until resolved. No physical schematic or hardware test.
