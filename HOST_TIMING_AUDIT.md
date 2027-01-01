# Host timing audit — iteration 0.324

RTL reviewed: swim_host_bus.vhd, swim_fclk_sync.vhd. Fabric target 96 MHz (10.4167 ns); FCLK nominal 15.6672 MHz (63.827 ns). Fabric timing closure is not external interface timing closure.

## Observations

- FCLK uses s1/s2 synchronizer and registered rising-edge detection. Verify minimum high/low times, jitter, synchronizer placement and MTBF.
- /DEV uses d1/d2/prev sampling. Transaction metadata is captured at first sampled low, and completion is generated on the delayed sampled rising edge. A pulse entirely between sampling edges can be missed.
- Address and direction are captured on the first sampled low; write data is sampled throughout low and pipelined. Coherent capture depends on host setup/hold and pulse width; two registers alone do not guarantee multi-bit CDC correctness.
- Read data and output enable are combinational. External propagation delay, translator delay, address changes during select and bus turnaround require explicit verification.
- Host bus asynchronous reset assertion and release need recovery/removal and startup review. FCLK synchronizer reset is synchronous.
- Experimental D7 capture is first sampled low, not a verified physical edge latch.

## Required evidence before board constraints

Exact target host model and SWIM variant; original socket schematic and pinout; /DEV minimum high and low widths; address/data setup and hold; read access and output disable deadlines; FCLK duty cycle and tolerance; voltage levels and translator delays; reset timing.

## Verification plan

Sweep /DEV phase relative to fabric clock, pulse widths, back-to-back access gaps, address/data setup/hold, reset during access and direction changes. Measure output-enable and read data deadlines. Digital simulation cannot establish metastability MTBF or analog signal integrity. Do not use blanket false paths or invent external delay constraints. Normal commanded writes remain enabled; reset/fault inhibition remains required.
