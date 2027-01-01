#!/usr/bin/env python3
"""Aggregate preserved per-job summaries; never infer success from missing artifacts."""
import json
import sys
from pathlib import Path

def aggregate(root, expected):
    rows = []
    for path in sorted(root.rglob("timing-summary.json")):
        try:
            data = json.loads(path.read_text())
            if data.get("status") not in ("PASS","FAIL","INCOMPLETE"):
                raise ValueError("invalid status")
            rows.append({**data, "artifact":str(path.parent.relative_to(root))})
        except Exception as exc:
            rows.append({"artifact":str(path.parent.relative_to(root)), "status":"INCOMPLETE","errors":[str(exc)]})
    counts = {s:sum(r["status"]==s for r in rows) for s in ("PASS","FAIL","INCOMPLETE")}
    missing = max(0,expected-len(rows))
    return {"expected":expected,"received":len(rows),"missing":missing,"excess":max(0,len(rows)-expected),"counts":counts,"evaluations":rows}

def main():
    expected = int(sys.argv[2])
    report = aggregate(Path(sys.argv[1]), expected)
    Path("fpga-matrix-summary.json").write_text(json.dumps(report,indent=2)+"\n")
    lines = ["## FPGA diagnostic matrix", "", f"Expected: {expected}; received: {report['received']}; missing: {report['missing']}", "",
             "| Artifact | Status | Minimum reported Fmax (MHz) |", "|---|---|---:|"]
    for r in report["evaluations"]:
        values = [c["mhz"] for c in r.get("clocks",{}).values()]
        lines.append(f"| {r['artifact']} | {r['status']} | {min(values):.2f} |" if values else f"| {r['artifact']} | {r['status']} | — |")
    Path("fpga-matrix-summary.md").write_text("\n".join(lines)+"\n")

if __name__ == "__main__":
    main()
