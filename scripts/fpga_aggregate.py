#!/usr/bin/env python3
"""Aggregate preserved per-job summaries; never infer success from missing artifacts."""
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
expected = int(sys.argv[2])
rows = []
for path in sorted(root.rglob("timing-summary.json")):
    try:
        data = json.loads(path.read_text())
        rows.append({"artifact":str(path.parent.relative_to(root)), **data})
    except Exception as exc:
        rows.append({"artifact":str(path.parent.relative_to(root)), "status":"INCOMPLETE","errors":[str(exc)]})
counts = {s:sum(r["status"]==s for r in rows) for s in ("PASS","FAIL","INCOMPLETE")}
missing = max(0,expected-len(rows))
report = {"expected":expected,"received":len(rows),"missing":missing,"counts":counts,"evaluations":rows}
Path("fpga-matrix-summary.json").write_text(json.dumps(report,indent=2)+"\n")
lines = ["## FPGA diagnostic matrix", "", f"Expected: {expected}; received: {len(rows)}; missing: {missing}", "",
         "| Artifact | Status | Minimum reported Fmax (MHz) |", "|---|---|---:|"]
for r in rows:
    values = [c["mhz"] for c in r.get("clocks",{}).values()]
    lines.append(f"| {r['artifact']} | {r['status']} | {min(values):.2f} |" if values else f"| {r['artifact']} | {r['status']} | — |")
Path("fpga-matrix-summary.md").write_text("\n".join(lines)+"\n")
