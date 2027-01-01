# A12.48 — Dependency-aware qualification

Baseline: 16 FPGA job definitions, 30 push jobs (8 core, 8 board, 14 diagnostic); manual dispatch expands core and board to five seeds, 94 jobs. Each installs tools and analyzes rtl.f. Core jobs repeat five generic-independent standalone synthesis diagnostics (40 invocations on push). vhdl.yml and yhdl.yml both install GHDL on ubuntu-24.04 and execute identical run_tests.sh; vhdl.yml additionally runs run_synthesis.sh.

## Adoption gates
- Preserve all existing testbenches, 96 MHz mandatory timing, ECP5 speed grade 8, platform and configuration matrices, artifacts and failure logs.
- Keep full manual and release qualification. Unknown changes, manifests, shared build infrastructure and unrecognized dependencies select full coverage.
- Determine transitive dependencies from elaboration/source graph, including packages and indirect instantiation. Do not infer independence from filename alone.
- Initially report selection in shadow mode while running full qualification. Validate representative changes and fail closed on uncertainty.
- Check required workflow status names before retiring yhdl.yml. Do not remove a required check without migration.
- Consolidate five standalone synthesis diagnostics while preserving logs and explicit failure reporting (existing core loop prints FAILED but does not fail job).
- Cancellation only for superseded development runs; retain release/manual qualification and failure evidence.
- A targeted pass is not a full release pass. Report evaluated and skipped targets and reasons.
- Existing timing failure in registered observer remains open until verified on optimized counter commit 5352da4194431377072391e4e51d5337bc7a2da9 or successor. No production CSLS feedback before semantic and functional qualification.

No workflow behavior changes in A12.48.1.
