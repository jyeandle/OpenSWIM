# Q3 host integration baseline
Candidate: DIRECT_DELIVERY=true, GUARD_CYCLES=1. Standalone only.
Evidence: commit 2ad5b0efa0f5fd2ab17edb12c53e5ca8f0d04117;
regression runs 53063723712 and 53063723774; fabric run 53063723723.
144 transaction cases and 65 CDC cases pass; 0/96 modeled deadline misses.
Modeled latency 21.460937–52.059893 ns. Routed standalone core
Fmax 275.18, 312.11, 263.57, 267.52, 292.06 MHz.
All 25 fabric jobs pass. This is not external timing closure.

## Decoder integration contract
- Preserve existing read data/OE and D7 behavior; no added read latency.
- Derive begin/end from prev/d2 transitions in swim_host_bus, not
  from already registered access_strobe (which adds a cycle).
- At begin, use aligned a2/w2/token2 and a transaction-latched Q3
  enable. At end, use sample2 (the final sampled byte at that edge
  must be checked against existing sampled semantics).
- Only synchronous writes enter the deferred completion path.
  Reads and asynchronous writes retain existing completion timing.
- Retain address, direction and token until completion; emit exactly
  one access/write strobe, suppress write on association fault.
- Test actual decoder release latency, near-boundary Q3, fallback,
  mode changes, reset, overlap, read OE, and minimum recovery.
- Keep new integration optional until regressions and fabric pass.

## Open risks
Existing synthetic begin/end timing is not actual decoder timing.
The 2.94 ns modeled margin excludes downstream register update,
output routing, level translation and metastability delay.
Q3/HDSEL pin direction and physical bundled-data constraints remain open.
Default write capability must remain enabled.
