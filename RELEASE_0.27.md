# Release 0.27 — Regression infrastructure

No functional RTL changes. All 19 testbenches now emit an explicit completion marker and call qualified std.env.finish. The runner rejects a successful simulator exit without that marker (including stop-time expiry). Elaboration and simulation run in the temporary directory to avoid polluting the source tree. GitHub Actions workflow installs GHDL on Ubuntu 24.04 and retains the regression log. This workflow is supplied, not deployed or executed. Package versions are not pinned; the simulator version is logged.

Static audit: compilation order includes all 30 RTL source files; all 19 testbenches are listed. CRC request coalescing, FIFO-first ordering, ACTION cancellation versus graceful finish, synthetic initial transition, and programmable receive timing remain unresolved. No new primary-source evidence was obtained. Both write generics remain false by default. GHDL/NVC unavailable locally; no actual VHDL results.

To run on Ubuntu: sudo apt-get update && sudo apt-get install ghdl; then sh run_tests.sh. Alternatively place the extracted contents at the root of a GitHub repository and run the VHDL regression workflow. Return the regression log for correction.
