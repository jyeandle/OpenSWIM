# Hardware interface qualification baseline

Target candidate: ECP5-25K CABGA256 speed grade 8; fabric clock 96 MHz. This is not a verified socket pinout or a board-ready design.

| RTL port | Direction | Width | Qualification required |
|---|---|---:|---|
| clk | in | 1 | oscillator tolerance, clock routing |
| reset_n | in | 1 | startup and reset release |
| fclk | in | 1 | 15.6672 MHz nominal; CDC and duty cycle |
| dev_n | in | 1 | host select timing |
| address | in | 4 | host setup/hold |
| host_data_in | in | 8 | input translation and capture |
| host_data_out | out | 8 | output translation and access time |
| host_data_oe | out | 1 | bus turnaround and contention |
| rddata_n | in | 1 | pulse capture and CDC |
| sense | in | 1 | input levels and sampling |
| phases | out | 4 | drive interface and polarity |
| phases_oe | out | 4 | per-phase output enable |
| drive1, drive2 | out | 2 | drive select polarity and loading |
| wrreq, wrdata | out | 2 | write gate, pulse timing and reset inhibition |
| ism_mode | out | 1 | diagnostic or internal signal; physical use TBD |

40 logical port bits, not 40 required socket pins. Host input/output paths may share physical bidirectional pins through a qualified interface. No package ball or socket pin assignments are approved here.

## Release gates

1. Obtain exact original SWIM variant, socket pinout and target host schematic; reconcile direction, polarity, supply and timing for every pin.
2. Establish voltage translation, output-enable behavior, power sequencing, configuration-time safe states and bank supplies. Do not assume direct 5 V compatibility.
3. Audit asynchronous crossings and host bus timing before assigning exceptions; do not blanket false-path asynchronous inputs.
4. Create board-specific pin and timing constraints only from verified evidence. Verify external input/output delays and clock uncertainty.
5. Verify no unintended write gate during power-up, reset or faults; normal commanded writes remain enabled by default.
6. Bench-test with controlled loads before attaching a real drive or host. No bitstream or PCB release until pin and electrical review is complete.
