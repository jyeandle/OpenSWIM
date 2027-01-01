# Experimental Q3 transaction association

The source-clocked Q3 snapshot and bundled-data receiver are separate from production host logic. A selected Q3 event can reach the core after the sampled DEV completion. Do not commit fallback data until the Q3 observation window has closed.

## Proposed contract
- Latch address, direction and capture mode for each DEV transaction.
- Retain fallback data and transaction metadata at sampled DEV release.
- In synchronous mode defer write completion for four additional core cycles after sampled DEV completion, initially as an experimental guard.
- Associate only selected Q3 events with the pending transaction. Clear ownership on reset and completion.
- Treat multiple selected Q3 events or overlapping transactions as explicit experimental protocol errors until original semantics are established.
- Preserve asynchronous mode latency and default write capability.
- Verify guard length against the actual source-to-destination latency and physical CDC constraints before adoption.

## Required tests
Q3 before DEV release by 1 ns, event delivery before/same/after sampled completion, unselected events, fallback, reset during guard, consecutive transactions, mode changes, duplicate events.

## Open limitations
A fixed guard is not proof of metastability resolution or physical edge ordering. Added completion latency may violate Apple's 55 ns control-output requirement; measure end-to-end latency and consider parallel capture/commit or a different architecture. The guard is a prototype decision, not a production timing specification.
