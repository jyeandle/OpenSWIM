# Release 0.151 — constrained board evaluation
Run 52999854197, commit 344836ef070a20723f33de9eefc81441741f465d. Mandatory candidate LPF, seed 1, read-only. Tool results:
```json
[
  {
    "name": "board_ecp5 (true)",
    "id": 164103066106,
    "status": "completed",
    "conclusion": "success",
    "lines": [
      "2026-12-31T16:30:13.3947579Z Info: \t          TRELLIS_IO:    53/  197    26%",
      "2026-12-31T16:30:15.1667785Z Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 91.05 MHz (FAIL at 96.01 MHz)",
      "2026-12-31T16:30:15.1668666Z Info: Max delay <async>                           -> <async>                          : 17.15 ns",
      "2026-12-31T16:30:15.1669241Z Info: Max delay <async>                           -> posedge $glbnet$clk$TRELLIS_IO_IN: 12.69 ns",
      "2026-12-31T16:30:15.1669850Z Info: Max delay posedge $glbnet$clk$TRELLIS_IO_IN -> <async>                          : 15.82 ns",
      "2026-12-31T16:30:15.6380181Z Info: Max frequency for clock '$glbnet$clk$TRELLIS_IO_IN': 114.85 MHz (PASS at 96.01 MHz)",
      "2026-12-31T16:30:15.6380905Z Info: Max delay <async>                           -> <async>                          : 9.02 ns",
      "2026-12-31T16:30:15.6381452Z Info: Max delay <async>                           -> posedge $glbnet$clk$TRELLIS_IO_IN: 7.98 ns",
      "2026-12-31T16:30:15.6382058Z Info: Max delay posedge $glbnet$clk$TRELLIS_IO_IN -> <async>                          : 10.59 ns"
    ]
  },
  {
    "name": "board_ecp5 (false)",
    "id": 164103066511,
    "status": "in_progress",
    "conclusion": null,
    "lines": []
  }
]
```
Successful routing establishes tool database acceptance, not manufacturer pinout verification, bank voltage wiring, external timing, or manufacturing approval. Prior claims of direct manufacturer CSV inspection are not independently substantiated in the available evidence. Reconcile all balls against authoritative source before schematic release. No RTL changes.
