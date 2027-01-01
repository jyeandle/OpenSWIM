# nextpnr pre-pack clock constraints for standalone Q3 prototype.
# Apple Q3 minimum period: 260 ns high + 190 ns low = 450 ns.
# Round frequency upward conservatively. No external I/O or CDC
# bundled-data timing qualification is implied by these constraints.
ctx.addClock("clk", 96.0)
ctx.addClock("q3", 2.223)
