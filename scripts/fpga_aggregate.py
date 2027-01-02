#!/usr/bin/env python3
"""Aggregate preserved per-job summaries; never infer success from missing artifacts."""
import json
import csv
import math
import os
import re
from collections import Counter
from itertools import product
import sys
from pathlib import Path

def expected_artifacts(seeds):
    names = set()
    for fclk, sync, msb, seed in product((15667200,14318000),("false","true"),("false","true"),seeds):
        names.add(f"ecp5-sync-tx-rx-{sync}-msb-{msb}-fclk-{fclk}-programmable_write-seed-{seed}-phase-true-shared-true-timer-true-q3-true")
        names.add(f"board-ecp5-sync-tx-rx-{sync}-msb-{msb}-fclk-{fclk}-programmable-q3-seed-{seed}")
    for name in ("csls","csls-tagged","csls-lifecycle","csls-pair","resolver-pipe","csls-observer","csls-stream-observer","transition-observed","transition-observed-reg","csls-threshold","csls-compare","csls-compare-pipe","csls-compare-tagged","csls-bank-adapter","csls-observed-compare","csls-following-compare","csls-dual-compare","transition-dual-observed","transition-dual-observed-reg"):
        names.add(name+"-ecp5-speed8-seed1")
    return names

def selected_artifacts(seeds, selected):
    selected = set(selected)
    result = set()
    for name in expected_artifacts(seeds):
        if name.startswith("ecp5-sync-"):
            job = "ecp5"
        elif name.startswith("board-ecp5-sync-"):
            job = "board_ecp5"
        else:
            job = name.removesuffix("-ecp5-speed8-seed1").replace("-", "_") + "_ecp5"
        if job in selected:
            result.add(name)
    return result

def qualification_report(rows, expected, universe):
    if not expected <= universe:
        raise ValueError("expected identities outside matrix")
    identities = identity_report(rows, expected)
    return {**identities, "intentionally_skipped": sorted(universe-expected),
            "scope": "full" if expected == universe else "targeted",
            "qualification_pass": not any(identities.values()) and all(r.get("status") == "PASS" for r in rows)}

def identity_report(rows, expected):
    counts = Counter(r["artifact"].split("/")[0] for r in rows)
    return {"missing_identities":sorted(expected-counts.keys()),
            "unexpected_identities":sorted(counts.keys()-expected),
            "duplicate_identities":sorted(k for k,v in counts.items() if v>1)}

def validate_timing(data):
    if not isinstance(data, dict) or data.get("status") not in ("PASS","FAIL","INCOMPLETE"):
        raise ValueError("invalid status")
    clocks = data.get("clocks", {})
    if not isinstance(clocks, dict):
        raise ValueError("invalid clock inventory")
    for name, clock in clocks.items():
        if not isinstance(clock, dict):
            raise ValueError("invalid clock record")
        for key in ("mhz","target_mhz"):
            v = clock.get(key)
            if type(v) not in (int,float) or not math.isfinite(v) or v <= 0:
                raise ValueError("invalid clock frequency")
        if clock.get("status") not in ("PASS","FAIL"):
            raise ValueError("invalid clock status")
    if data["status"] == "PASS":
        if data.get("route_complete") is not True or not clocks or data.get("errors") != []:
            raise ValueError("PASS lacks completed error-free routing")
        if any(c["status"] != "PASS" or c["target_mhz"] < 96 or c["mhz"] < c["target_mhz"] for c in clocks.values()):
            raise ValueError("PASS contradicts mandatory timing")
    return data

def aggregate(root, expected):
    rows = []
    for path in sorted(root.rglob("timing-summary.json")):
        try:
            data = json.loads(path.read_text())
            validate_timing(data)
            rows.append({**data, "artifact":str(path.parent.relative_to(root))})
        except Exception as exc:
            rows.append({"artifact":str(path.parent.relative_to(root)), "status":"INCOMPLETE","errors":[str(exc)]})
    counts = {s:sum(r["status"]==s for r in rows) for s in ("PASS","FAIL","INCOMPLETE")}
    missing = max(0,expected-len(rows))
    return {"expected":expected,"received":len(rows),"missing":missing,"excess":max(0,len(rows)-expected),"counts":counts,"evaluations":rows}

STANDALONE_UNITS = set("swim_flux_interval swim_transition_bounds swim_correction_params swim_correction_acquire swim_correction_path".split())

def standalone_report(root):
    try:
        path = root / "standalone-synthesis-diagnostics" / "summary.csv"
        with path.open(newline="") as stream:
            reader = csv.DictReader(stream)
            if reader.fieldnames != ["unit","status"]:
                raise ValueError("invalid standalone summary header")
            rows = list(reader)
        counts = Counter(r["unit"] for r in rows)
        passed = set(counts) == STANDALONE_UNITS and all(v == 1 for v in counts.values()) and all(r["status"] == "PASS" and None not in r for r in rows)
        return {"pass":passed,"rows":rows,"missing":sorted(STANDALONE_UNITS-counts.keys()),"unexpected":sorted(counts.keys()-STANDALONE_UNITS),"duplicates":sorted(k for k,v in counts.items() if v>1)}
    except Exception as exc:
        return {"pass":False,"error":str(exc),"rows":[]}

def planned_jobs(root, targets, head=None, baseline=None):
    from ci_execution_policy import validated_decisions
    try:
        plan = json.loads((root / "fpga-execution-plan" / "fpga-execution-plan.json").read_text())
        if head is not None or baseline is not None:
            if not all(isinstance(v, str) and re.fullmatch(r"[0-9a-f]{40}", v) for v in (head, baseline)) or plan.get("comparison_head") != head or plan.get("comparison_base") != baseline or plan.get("qualified_baseline") is not True:
                return set(targets)
        decisions = validated_decisions(plan, targets)
        return {job for job, enabled in decisions.items() if enabled}
    except Exception:
        return set(targets)

def main():
    from ci_dependencies import TARGETS
    root = Path(sys.argv[1])
    full_count = int(sys.argv[2])
    if full_count not in (35,99):
        raise ValueError("unknown qualification matrix")
    targets = set(TARGETS) | {"standalone_synthesis"}
    seeds = range(1,6) if full_count == 99 else [1]
    universe = expected_artifacts(seeds)
    selected = targets if full_count == 99 else planned_jobs(root, targets, os.environ.get("GITHUB_SHA", ""), os.environ.get("QUALIFIED_BASELINE", ""))
    expected_ids = selected_artifacts(seeds, selected)
    expected = len(expected_ids)
    report = aggregate(root, expected)
    identities = identity_report(report["evaluations"], expected_ids)
    report.update(qualification_report(report["evaluations"], expected_ids, universe))
    report["scope"] = "full" if selected == targets else "targeted"
    report["qualification_head"] = os.environ.get("GITHUB_SHA")
    report["reference_baseline"] = os.environ.get("QUALIFIED_BASELINE")
    report["selected_jobs"] = sorted(selected)
    report["skipped_jobs"] = sorted(targets-selected)
    report["identity_complete"] = not any(identities.values())
    report["standalone_synthesis"] = standalone_report(root) if "standalone_synthesis" in selected else {"pass": not (root / "standalone-synthesis-diagnostics").exists(), "skipped":True}
    report["qualification_pass"] = report["qualification_pass"] and report["standalone_synthesis"]["pass"]
    Path("fpga-matrix-summary.json").write_text(json.dumps(report,indent=2)+"\n")
    lines = ["## FPGA diagnostic matrix", "", f"Expected: {expected}; received: {report['received']}; missing: {report['missing']}", "",
             "| Artifact | Status | Minimum reported Fmax (MHz) |", "|---|---|---:|"]
    for r in report["evaluations"]:
        values = [c["mhz"] for c in r.get("clocks",{}).values()]
        lines.append(f"| {r['artifact']} | {r['status']} | {min(values):.2f} |" if values else f"| {r['artifact']} | {r['status']} | — |")
    lines.extend(["", "Scope: " + ("full" if selected == targets else "targeted"), "Standalone synthesis: " + ("SKIPPED" if report["standalone_synthesis"].get("skipped") else "PASS" if report["standalone_synthesis"]["pass"] else "FAIL")])
    lines.extend(["", "Qualification: " + ("PASS" if report["qualification_pass"] else "FAIL")])
    Path("fpga-matrix-summary.md").write_text("\n".join(lines)+"\n")

if __name__ == "__main__":
    main()
