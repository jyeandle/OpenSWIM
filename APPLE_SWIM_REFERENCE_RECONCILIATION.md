# Apple SWIM reference reconciliation — FPGA branch
Baseline e0b472ee9bbae28dcc73731f39cb19bc12c12dae (Release 0.207). This branch is authoritative; no main or reconciliation-branch source imported.
Primary source: Apple SWIM Chip User's Reference rev 1.5, 11 Jan 1988, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf . Printed page numbers below. Extracted text reviewed; scan diagrams and physical timing still require independent verification.

| ID | Apple page | Branch finding | Disposition |
|---|---|---|---|
| A01 | 21 | swim_ism_registers initializes and resets phase to F0 | implemented; retain |
| A02 | 21 | phase input readback implemented behind EXPERIMENTAL_PHASE_READBACK=false | promote after regression |
| A03 | 4,21 | shared phase latch optional; swim_top preserves direction mask in IWM when enabled, contrary to forced output requirement | correct direction and test mode transitions |
| A04 | 4,22 | Q3 input on reset required; experimental Q3 capture defaults false and top enables it only in ISM | audit IWM and ISM capture selection, do not import discarded architecture |
| A05 | 4,25 | DAT1BYTE follows FIFO-ready handshake while selected | implemented; verify existing test |
| A06 | 25 | handshake bit 4 uses raw mode bit, not effective delayed motor | connect effective motor state and test timeout |
| A07 | 11 | IWM handshake reserved low six bits currently zero | change to ones with regression |
| A08 | 21 | parameter RAM pointer resets on reset and register 6; increments on reads/writes | implemented; verify wrap |
| A09 | 21 | timing parameter byte mapping matches named fields | mapping present; semantics not verified |
| A10 | 11 | IWM underrun status uses not under; write-state qualification and sticky behavior need audit | open |
| A11 | 12 | IWM clock division and motor timer semantics need verification | open |
| A12 | 13–20 | programmable receive transition resolution, correction acquisition and ACTION-dependent reads not established | open; inspect dedicated modules |
| A13 | 4 | board ALLOW_WRITE defaults true; standalone core false | retain board normal write policy; independent fault inhibition |
| A14 | 24–25 | first-error latch and FIFO occupancy handshake present; error mapping and CRC alignment provisional | audit |
| A15 | 4 | physical pin polarity and package-specific signals | retain hardware candidate status; verify against scan |

This is an initial source audit, not a completed compatibility claim. No RTL changed. Next: A07 focused regression and correction, then A03/A06 and Q3 timing. Run existing VHDL, synthesis and FPGA workflows on this branch; report actual results, including speed grades where configured. No hardware qualification implied.

## Production evaluation baseline

Authoritative branch: release-0.61-fpga-mapping. No automatic imports from main. ECP5 25K CABGA256 speed grade 8; 96 MHz minimum, 105.6 MHz preferred. Programmable MFM + Q3, normal writes enabled, phase readback enabled; shared phase and motor timer remain disabled pending reconciliation. Routine core and board evaluation each push, manual seeds 1–5. Grade 6/7 not routine targets.

A04 sampled OR-edge IWM implementation and top-level mode tests passed functional regression through f3cf178. Latest-edge byte retention, one completion per select, no-edge suppression and IWM override of HDSEL are provisional engineering interpretations; physical timing remains unverified.

Evaluation 158 (3213303, grade 6, seed 1): final routed core 104.25 MHz, 2127 COMB, 895 FF; board 101.65 MHz, 2289 COMB, 901 FF. Both use zero block RAM and DSP. Grade 8 evaluation 159 (ee752d3) pending at time of recording. These are fabric results, not electrical qualification.

## A11 clock architecture evidence
Apple IWM Device Specification rev 19 (1982), printed p.2: asynchronous slow 7M/8M cells are 28/32 original FCLK periods; fast 8M is 16. Synchronous writes use Q3 timing. https://mirrors.apple2.org.za/ftp.apple.asimov.net/documentation/hardware/storage/disks/Apple%202%20IWM%20Spec%201982.pdf
Apple SWIM reference rev 1.5 pp.4,12: Macintosh FCLK 15.6672 MHz; mode bits 3/4 select fast/slow and 7/8 descriptor. Derived candidate SWIM asynchronous counts 56,28,64,32 for mode bits 4:3 = 00,01,10,11. Internal prescale not directly established; do not claim silicon equivalence. ISM setup bit 3 is a separate function. Production currently ignores IWM mode bit 4. Keep synchronous Q3 timing and receive recovery as distinct verification items.


## A11.24 — documented receive qualification basis

Apple SWIM User's Reference rev 1.5 (1988-01-11), pp. 5–6,12: normal GCR has MSB set and at most two consecutive zeros, including byte boundaries. 0x80 is an exploratory invalid-media stress case, not a normal GCR acceptance gate. Preserve its failure record. Use legal GCR sequences, self-sync and sector marks for compatibility tests. ±1/2% duration offsets and ±5% jitter are engineering probes, not Apple limits.

Apple IWM rev 19 (1982-09-24), p.4: https://mirrors.apple2.org.za/ftp.apple.asimov.net/documentation/hardware/storage/disks/Apple%202%20IWM%20Spec%201982.pdf — receive interval windows for 1/01/001 are 7–20/21–34/35–48 for 7M and 8–23/24–39/40–55 for 8M, in original internal timing counts. SWIM drawing 343S0061-A sheet 53: https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_343S0061-A_1988.pdf — digital one-shot windows reset on transitions; exact SWIM clock scaling and edge boundaries require verification. Phase centering is directionally consistent, not yet equivalent. Do not require a frequency-adaptive PLL without evidence.

Mode audit: existing integrated tests write mode*8, leaving bits 1:0 zero (synchronous, no latch). Prior asynchronous qualification labels are incorrect. Test asynchronous latch mode with mode*8+3 and separately verify synchronous data visibility, valid-read clearing, port mode and Q3 write timing. Do not infer mode semantics from nominal byte transfers. Keep both platforms and speed-8 FPGA matrix.

## A11.34 — User-supplied Q3 and serial timing clarification

Treat these as project inputs, not independently verified Apple reference quotations. Q3 OR /DEV rising edges capture host write data; multiple qualifying edges capture the latest byte, with intermediate register side effects still to be resolved. Host hold time may be approximately 10 ns; sampled live data after a synchronizer is not electrically qualified. Apple II Q3 is asymmetric approximately 2 MHz; Macintosh SE Q3 is C8M approximately 7.8336 MHz. Q3/HDSEL is multiplexed. Serial timing uses FCLK (14.318 MHz Apple II, 15.6672 MHz Macintosh); IWM compatibility timing may align to internal Q3/divided-FCLK events, but exact phase/division and mode dependence require reference verification. ISM MFM serial timing is independent of Q3. RDDATA is asynchronous active-low flux pulses. Use synchronized clock enables in the 96 MHz fabric, not a gated Q3 clock. Retain existing FCLK cell timing and leave staged serial Q3 edge detector disconnected until exact behavior is established. Audit host capture setup/hold and CDC before hardware qualification. MFM data rate is distinct from encoded channel-cell rate (500 kbps data corresponds to 1 us channel cells; 250 kbps to 2 us). No production RTL change in this clarification.


### A11.92 — SWIM synchronous serialization clock clarification

User-confirmed design requirement: SWIM synchronous slow-mode serialization is independently FCLK-derived. Do not import original IWM Q3-derived serialization into the SWIM implementation. Retain the existing FCLK cell generator, fast/slow and divide-by-7/8 selections. External Macintosh Q3 is 1.9584 MHz, Apple II nominal 2 MHz; no additional Q3 division. Raw Q3 remains relevant to host capture; the experimental Q3-based synchronous acceptance window is a separate candidate and is not established by this clarification. This is a user-supplied requirement, not independent silicon verification.


### A11.93 — Separate host capture from disk-side acceptance

User-confirmed SWIM requirement supersedes the experimental original-IWM Q3 window interpretation: Q3 OR /DEV qualifies host write/mode register capture only. Internal buffer-to-shift-register acceptance windows, bit cells, shift loading, WRDATA, handshake and underrun timing derive from FCLK (or FCLK/2 according to mode). Macintosh external Q3 remains 1.9584 MHz per explicit prior correction. Do not promote the Q3-based scheduler or treat its passing tests as SWIM compatibility evidence. Replace it with a disk-side FCLK-derived acceptance mechanism, separating host buffer capture from serializer transfer. Exact FCLK window counts, mode-dependent division and boundary semantics remain to be established; do not infer four/eight Q3 counts for SWIM. Existing FCLK serialization remains. User-supplied requirement, not independent silicon verification.


### A11.98 — Eight-cell serializer acceptance window

User-confirmed requirement: exact SWIM serializer acceptance windows are eight FCLK-derived bit cells after data is latched. Fast divide7/8: 224/256 FCLK periods; slow divide7/8: 448/512 FCLK periods. Q3 qualifies host capture only and must not count disk-side windows. Preserve separate holding and shift registers. Do not restart the active byte's serialization on pending host writes. Qualify the latch-to-window origin, eighth-cell boundary priority, pending-byte replacement and empty-buffer/underrun behavior with directed tests; the user's statement establishes duration, not all simultaneous-event priorities. User-supplied requirement, not independent silicon verification.


### A11.102 — Synchronous empty-buffer behavior confirmed

User-confirmed requirement: after the eight-cell window expires with no replacement byte, synchronous IWM-compatible SWIM serialization continues emitting zero bits until another byte arrives. Empty buffer alone must not assert sticky underrun or terminate WRREQ; resume at an eligible FCLK-derived cell boundary without session restart. Preserve asynchronous sticky underrun behavior. Exact coincident-event priority and latch-to-window origin remain qualification items. User-supplied requirement, not independent silicon verification.


### A11.105 — Q7/Q6 transition clarification

User confirms synchronous start 01->11, active Q7-high handshake polling 11->10->11, and Q7-low termination. Preserve FCLK-derived serialization and Q3-qualified host capture. User's supplied mode-write table specifies 10 while accompanying prose specifies 01; existing RTL selects 11 with motor disabled (or test-mode exception). Do not change decode without reconciling Apple primary documentation. User supplies unlock bytes 57,17,57,57 (bit6 1,0,1,1); verify existing unlock detector and register gating. The supplied reference to final-byte underrun must not override the explicit prior synchronous zero-extension requirement; distinguish asynchronous underrun from synchronous completion. ISM direct register addressing and ENABLE polarity/meaning require separate audit. User-supplied clarification, not independent source verification.


### A11.106 — Mode register programming clarification

User confirms Macintosh software sequence: read status, MOTOR off (DFF1FF), Q6H (DFFBFF), write desired mode byte at Q7H (DFFFFF), read status to verify and retry if necessary. This resolves A11.105 conflicting decode descriptions in favor of Q7/Q6=11 for mode writes with drive disabled, matching current controller baseline. Retain test-mode exception pending separate qualification. Status exposes low five mode bits; full byte readback is not implied. Effective motor countdown versus commanded motor-off gating remains a separate qualification item.


### A11.107 — Effective motor gating confirmed

User explicitly requires mode writes only after motor timer expiry; during countdown route eligible writes to write data. Remove test-mode bypass of effective motor gating, superseding A11.3 candidate exception. Test accelerated countdown data routing, unchanged mode, and post-expiry mode write. Immediate shutdown behavior retained. Coincident expiry uses pre-edge motor state.


### A11.113 — Holding register versus shift register timing

User clarification: Q3 OR /DEV rising edge captures host byte; internal parallel load precedes MSB-first serialization. Eight-cell byte interval refers to shift-register load, not every host write. Original IWM asynchronous initial load approximately eight FCLK cycles, buffered refill at boundary after preceding LSB. Treat initial latency as candidate pending SWIM-specific clock-domain confirmation. Original IWM synchronous four-Q3-period window recurring every eight Q3 periods and four-to-five-Q3-period load latency are historical reference, not authority to restore Q3 disk-side scheduler: user previously explicitly confirmed SWIM FCLK-derived disk-side windows. Preserve synchronous zero extension and asynchronous underrun. At actual SWIM FCLK use existing 28/32 fast and 56/64 slow counts; quoted 16/32 counts at approximately 8 MHz are not external SWIM FCLK counts. Read D7 latch and delayed clear remain separate qualification items; do not conflate mode bit 0 and mode bit 1. WRDATA pulse versus toggle electrical semantics remain to verify against SWIM documentation. No RTL change in this reconciliation.


### A11.114 — SWIM asynchronous initial load clock confirmed

User explicitly confirms approximately eight cycles of external SWIM FCLK (15.6672 MHz Macintosh, 14.318 MHz Apple II), not eight cycles of a divided clock. Nominal delays 510.62 ns and 558.74 ns. Implement initial parallel-load delay separately from serial cell timing; buffered subsequent bytes transfer at the boundary after preceding LSB, without inserting interbyte delay. Use eight external FCLK ticks as candidate exact digital count; first WRDATA pulse phase relative to load remains separately qualified. No production RTL change in this commit.


### A11.123 — Initial asynchronous first-bit phase audit

Source inspection: swim_iwm_cells resets count when disabled and begins counting FCLK ticks on write-session enable, not on initial parallel load. swim_iwm_serial loads after eight synchronized FCLK ticks from accepted host write, suppresses coincident cell tick, and emits D7 on next eligible cell tick. Therefore startup phase is session-relative, not load-relative; subsequent cells retain selected 28/32/56/64 FCLK intervals. Integrated cancellation and coincident load/cell tests passed VHDL runs 517/500 and 518/501. Exact original SWIM phase remains unresolved: need primary timing evidence or explicit user design decision for D7 at load, one FCLK after load, or next existing cell boundary. Do not change production timer based solely on original IWM FPGA implementation. No new independent Apple source verification in this iteration.


### IWM handshake bit 7 — user-confirmed requirement
Bit 7 is one iff the write holding latch is empty, independent of active shift-register serialization. Accepted write to register 111 clears bit 7; initial parallel load at external FCLK tick 8 releases the latch, with D7 emitted at tick 9 (option B). Subsequent pending bytes transfer at the next byte-load boundary following the preceding LSB, releasing the latch at that transfer. A simultaneous replacement write leaves the latch occupied if retained for the following byte. Bit 6 underrun is independent. Existing RTL uses tx_ready <= not pending; add directed occupancy regression. No independent silicon verification claimed.

### A11.147 — Asynchronous host refill boundary characterization

At 96 MHz fabric clock, integrated Q3-low DEV-release tests on both native FCLK platforms passed functional regression runs 530 and 513 (commit 2ba0f8e). Acceptance counts out of eight platform/mode combinations at 25/30/35/40/45/50 ns were 0/0/0/1/6/8. Apple II divide-8 fast accepted at 40 ns but rejected at 45 ns; independent test sequences do not hold sampling phase constant. Previous commit 1739685 accepted all tested 50 and 75 ns cases and rejected all 0 and 25 ns cases with correct underrun inhibition. Earlier 100–400 ns cases passed. These are nominal simulation observations, not Apple specifications or guaranteed hardware setup margins. Preserve FCLK serialization and sticky underrun; do not change the host pipeline solely on this evidence. Further phase-controlled characterization is required if an original interface requirement demands a smaller margin. FPGA evaluation remains pending at the time of this entry.

### A12.4 — correction acquisition, primary reference pp. 14, 19–24
Source: https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf
Page 19 specifies 32 pairs (64 minimum intervals), alternating even/odd accumulators, and mark qualification of the first non-minimum interval; failed mark qualification restarts acquisition. Page 14's 32 samples refers to each accumulator. Correction readout uses 0..192 as nonnegative and 193..255 as value minus 256, not ordinary signed 8-bit interpretation. Host software averages the two values and recalculates parameters using FCLK' = FCLK*(1+average/256). Setup bit 4 enables CSM; mode bit 3 ACTION starts acquisition in read mode (mode bit 4 clear). Register 8 reads FIFO data with ACTION set and correction bytes with ACTION clear; register 9 permits remaining FIFO data after ACTION clears. Page 24 confirms RPT cumulative timeout and error bits 3 correction, 4 narrow, 5 wide, 6 three consecutive marginal transitions. Exact multiplier accumulator rounding, asymmetry adjustment and mark qualification handshake require implementation validation; do not claim silicon equivalence. 

### A12 correction candidate synthesis checkpoint

Commit 23c9c19570eb3411c9f5ddbba37fdc78b6da6ba2: VHDL runs 537/554 and FPGA run 310 passed. All eight correction-enabled core and eight unchanged board jobs passed seed 1, ECP5 speed 8, 96 MHz. Core post-route range 112.28–118.81 MHz; 3263–3437 COMB, 1117–1164 FF, two DSP multipliers. Static parameter byte slices resolved GHDL synthesis exception; registering bounds and MULT resolved parameter-to-classifier timing. One fabric-clock parameter update latency is introduced. This is not silicon-equivalence qualification: mark association, MULT/CSLS semantics and nonzero integrated acquisition remain open. Production board correction remains disabled.


### A12.37 programmable receive timing checkpoint

Experimental programmable receive is integrated with the existing MFM decoder. Registered threshold sets, captured interval pairs, and registered following-history selection separate the critical arithmetic. At commit 841d1e77, six completed core seed-1 ECP5 speed-8 evaluations achieved 105.15–109.93 MHz against 96 MHz; all eight existing board evaluations passed. Remaining results were pending at initial observation. This is not production qualification: SS-seeded lookahead is provisional, MULT/CSLS equivalence and receive error reporting remain open. The additional pipeline latency must be considered in output scheduling and end-of-stream handling.


## A12.41.12 — Primary reference CSLS reconciliation

Source: Apple SWIM Chip User's Reference rev 1.5 (11 Jan 1988), printed pp. 13–17, 24; https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf

CSLS (RAM byte 7, params(63 downto 56)) compensates when a previously presumed long interval is retrospectively resolved short. The documented parameter equation is CSLS = SLS - trunc(tLSS - tSSS), before the two-FCLK internal delay subtraction and half-clock conversion. The nominal byte 0x1B therefore represents a restored duration of 31 half clocks, not an absolute boundary. MULT is a sync-field frequency correction multiplier, not a transition threshold. Error bit 6 reports three successive marginal transitions; the reference does not specify the complete marginal predicate, retrospective state sequencing, or retrigger policy. Experimental resolver ambiguity is not established as equivalent to marginal. Do not wire it to production error bit 6 on this evidence alone.

## A12.43.1 — Experimental CSLS standalone mapping and stream integration boundary

FPGA run 365, job 164722914536, commit 801cd1dfc9e8ff6142adf14f09b2d279d85e4b22: ECP5-25K CABGA256 speed 8 seed 1, final routed Fmax 470.81 MHz, 23 TRELLIS_COMB, 22 TRELLIS_FF, zero DSP. Unconstrained standalone I/O; not integrated timing qualification. Both VHDL regressions of consolidated pipeline commit 84eecee passed.

Stream audit: select_pending captures the current interval and derives following_long_q from the SS seed boundary; classify_pending consumes that estimate. previous_long is updated from the selected cell count. Neither is a confirmed retrospective resolution event. Do not connect these signals directly as assumed/resolved history to CSLS. An experimental resolver must preserve interval identity and explicitly qualify a resolution before compensation. Timeout/reset/disable must invalidate outstanding events, including in-flight pulses. The exact compensation application, marginal predicate and Apple sequencing remain unverified; no change to production classifier or writes.

### A12.46.3 — Streaming diagnostic qualification and receive tap contract

At commit 0189f3249835bb90cbbe3e56cc8a69d7833e3e35 both VHDL workflows (636, 653) and all 23 FPGA jobs (409) passed. Observer routed Fmax 171.32 MHz (959 COMB, 347 FF); combined stream observer 175.25 MHz (912 COMB, 473 FF), ECP5 speed 8, seed 1, 96 MHz target.

For the actual receive-stream tap, reuse the existing measured interval and qualified transition rather than introducing an independent half-clock counter. Timeout must be qualified on the same edge as the existing deadline decision, not the registered timed_out flag. Suppress capture of a timed-out interval and preserve a coincident transition as a new origin. Supply current-member assumption and previous history at pair completion; do not substitute following_long_q for current-member assumption. Any SS-seeded current assumption is diagnostic only, not verified Apple behavior. Snapshot parameters at pair completion. No compensation, marginal indication, or observer drop may affect production decode or host error reporting until independently qualified. A dedicated integration regression must compare production outputs with and without the tap, including timeout, reset, disable, dense transitions, parameter changes and reacquisition. Standalone timing is not integrated top-level timing.

## A12.47.1 — Diagnostic architecture selection

Retain the direct observed transition interface as preferred experimental architecture. At commit f2774bdde2514542aa2d634af6c94ca80770977a both VHDL workflows 653 and 670 passed, including the 256-value CSLS sweep for both interfaces. ECP5 speed grade 8, 96 MHz target, seed 1: direct 103.72 MHz, 1740 COMB, 591 FF; registered 105.43 MHz, 1761 COMB, 704 FF. The registered alternative adds one diagnostic clock and 113 FF for 1.65% routed Fmax improvement. Retain it as a comparative alternative, not the production default.

The experimental resolver and compensation duration (CSLS byte + 4) are internally qualified, not established as original Apple behavior. The SS-seeded assumption, retrospective event identity, parameter snapshot timing, marginal-error semantics, and compensation application to the receive state machine require independent primary-source or hardware validation. Do not enable production compensation on the basis of these regressions. Existing production decode and normal write capability remain unchanged.

## A12.47.2 — Compensated threshold reference-model acceptance contract

Do not interpret the qualified CSLS duration as an absolute interval boundary or blindly add it to an existing threshold. Before implementing the reference model, establish from the original reference or hardware traces: (1) which interval is retrospectively corrected; (2) which subsequent counter/state receives CSLS; (3) whether the counter is reloaded, extended, or replaced; (4) the counter origin and internal delay convention; (5) the priority of flux arrival versus expiry; (6) whether correction affects narrow/wide/marginal error reporting. Exercise boundary minus one, boundary, boundary plus one, consecutive corrections, timeout, reset, disable, and parameter changes. Keep the current direct observer as the experimental reference. The arithmetic byte+4 and positive-event tests establish internal consistency only. No production feedback until independent semantic evidence and regression qualification.

## A12.47.7 — Candidate threshold qualification

At ca1898295395c1f2ae8f62c5fd3363c1ce511b44, VHDL workflows 662 and 679 passed the candidate regression (205312 nominal sweep cases plus 2048 maximum-range cases). Dedicated csls_threshold_ecp5 job in FPGA run 435 passed: 112.27 MHz routed, 132.21 MHz pre-route, 166 COMB, 93 FF, speed grade 8, seed 1, 96 MHz target. Other FPGA jobs were still running at inspection. Retain the combinational candidate with registered evaluation harness; no additional pipeline is justified by this measurement. The second-extension substitution is a hypothesis only, not verified Apple counter behavior. No production integration or change to normal write behavior is authorized by this result.

## A12.47.15 — Select pipelined diagnostic comparator

At 448d5831df766ef8af83d8182d6b357198b1b5ed both VHDL regressions (674, 691) and FPGA workflow 447 passed. Dedicated pipeline measurements from FPGA workflow 445: 184.33 MHz routed, 191.46 MHz pre-route, 303 COMB, 145 FF, ECP5 speed 8 seed 1. Original registered comparator: 101.49 MHz routed, 311 COMB, 66 FF. Select swim_csls_compare_pipe for future diagnostic integration, retaining swim_csls_threshold_compare as reference. Input edge N, result edge N+2, continuous submissions supported, reset/disable cancel pending valid. Future adapter must align interval identity and captured parameters with the retrospective event and cancel on timeout. The candidate currently accepts restored minimum 0..259, whereas the existing production SS+6 calculation can reach 261; extend range and test before connecting to production parameter taps. This is experimental diagnostic arithmetic, not proof of Apple CSLS semantics; no production feedback or write policy change.

## A12.51.13 — Integrated CSLS diagnostic qualification

At commit 3128ab249fb720eab7e9527b3c4846eb66c15956, VHDL workflows 764 and 781, dependency shadow 62, and FPGA workflow 537 (34 jobs) passed. Integrated csls_observed_compare_ecp5 job 164815719229: final routed 172.74 MHz, 1506 COMB, 700 FF, 61 IO, zero DSP and block RAM; ECP5-25K CABGA256 speed 8 seed 1, 96 MHz requirement. The harness serializes parameter loading. These measurements are standalone diagnostic fabric qualification, not production receive timing.

The integrated regression exercises 258 accepted nominal correction pairs, tag rollover, busy rejection, metadata snapshot and cancellation across seven pipeline stages. The nominal current interval 63 resolves to two cells with following interval 94. Both candidate classifiers return two cells because the experimental CSLS substitution changes a later threshold, not the first short-interval boundary. This is an expected internal consistency result, not evidence that CSLS is applied to the correct physical interval. Before selecting current versus following interval for compensation, establish the counter origin, state transition and reload/extension rule from primary documentation or hardware traces. Preserve both interval identities and captured parameters in any comparative experiment. No production correction feedback or write-policy change.


### A12.51 timeout qualification checkpoint

Baseline e51732f: both VHDL workflows and FPGA #569 passed. Direct dual observer routed at 124.55 MHz (2816 COMB, 1234 FF); registered alternative at 137.61 MHz (3334 COMB, 1347 FF), speed grade 8, seed 1. Retain direct for lower latency and area. Revision 5591437 adds 4,255,744 exhaustive reference-predicate comparisons to tb_transition_stream; both regression workflows and FPGA #570 passed. This is arithmetic reference equivalence, not exhaustive RTL state coverage. Multi-seed robustness and authentic CSLS/MULT semantics remain open; no production correction feedback is authorized by these timing results.


### A12.52.3 — Primary-source parameter reconciliation

Verified Apple SWIM Chip User's Reference rev 1.5, 11-Jan-1988, printed pp. 14–17, https://mirrors.apple2.org.za/www.bitsavers.org/pdf/apple/disk/sony/SWIM_Chip_Users_Ref_198801.pdf . CSLS addresses a preceding interval assumed long and resolved short; the current interval is affected. Formula CSLS=SLS-trunc(tLSS-tSSS), then subtract two FCLK periods and round to half-clock units. Worked Macintosh theoretical/practical durations 13.5/15.5 FCLK imply encoded 0x17/0x1B and restored 27/31 half clocks. MULT=floor(65536/(32*t2)), t2 in FCLK periods: Mac 65, Apple II at 14.318 MHz derived 71. These establish parameter arithmetic and intended compensation context, not exact counter reload, event priority or internal multiplier implementation. Keep diagnostic following-interval comparison and production feedback disabled pending those gates.
