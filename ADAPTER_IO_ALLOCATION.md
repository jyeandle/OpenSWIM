# Release 0.145 — board I/O allocation
Declared swim_board inputs: clk, host_reset_n, run_ok, fclk, dev_n (5), address (4), host_rx (8), phase_rx (4), q3_rx, rddata_n, sense (3): 24 total. Outputs: host_tx (8), host_tx_oe_n (1), phase_tx and phase_tx_oe_n (8), q3_tx and q3_tx_oe_n (2), motor_n, drive1_n, drive2_n, drive35_n, hdsel, dat1byte (6), fixed_tx_oe_n, core_wrreq, core_wrdata, fpga_ready (4): 29 total. 53 declared logical I/O, not including dedicated configuration, JTAG, power or ground. Read-only synthesis may optimize constant outputs internally; physical port count must be checked in mapping. Candidate 3.3 V user banks; reserve clock-capable input for clk, separate FCLK input, configuration bank and JTAG per exact package documentation. No ball assignments. Note fixed_tx_oe_n and write gate are distinct; external write protection remains required. Experimental read-only board job 164099827416 passed; standard job 164099828083 was still running at check. Internal timing only. Log excerpt:
```
2026-12-31T16:23:46.9169165Z Info:  5.6  5.6    Net dev_n$TRELLIS_IO_IN budget 1.909000 ns (72,23) -> (8,2)
2026-12-31T16:23:46.9175547Z Info:                Sink u.u_bus.n708_q_TRELLIS_FF_Q_CE_LUT4_Z.C
2026-12-31T16:23:46.9176951Z Info:  0.2  6.9  Source u.u_bus.n708_q_TRELLIS_FF_Q_CE_LUT4_Z.F
2026-12-31T16:23:46.9177541Z Info:  0.6  7.6    Net u.u_bus.n708_q_TRELLIS_FF_Q_CE[0] budget 1.803000 ns (8,3) -> (8,3)
2026-12-31T16:23:46.9180385Z Info:                Sink u.u_bus.n715_q_TRELLIS_FF_Q_4.CE
2026-12-31T16:23:46.9181017Z Info:  0.0  9.9  Setup u.u_bus.n715_q_TRELLIS_FF_Q_4.CE
2026-12-31T16:23:46.9182111Z Info: Critical path report for cross-domain path 'posedge $glbnet$clk$TRELLIS_IO_IN' -> '<async>':
2026-12-31T16:23:46.9183096Z Info:  0.5  0.5  Source u.u_bus.n727_q_TRELLIS_FF_Q.Q
2026-12-31T16:23:46.9205999Z Info:  3.8 11.2    Net host_tx[4]$TRELLIS_IO_OUT budget 1.416000 ns (13,15) -> (72,14)
2026-12-31T16:23:46.9208189Z Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 112.55 MHz (PASS at 96.00 MHz)
2026-12-31T16:23:46.9209537Z Info: Max delay <async>                           -> posedge $glbnet$clk$TRELLIS_IO_IN: 9.86 ns
2026-12-31T16:23:46.9210136Z Info: Max delay posedge $glbnet$clk$TRELLIS_IO_IN -> <async>                          : 11.21 ns
```
