#!/usr/bin/env python3
"""Shadow-only conservative lexical dependency report; never gates CI."""
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from ci_execution_policy import execution_policy, validated_decisions

ROOT = Path(__file__).resolve().parent.parent
TARGETS = {
    "ecp5": "swim_top",
    "board_ecp5": "swim_board",
    "csls_ecp5": "swim_csls_pipeline",
    "csls_tagged_ecp5": "swim_csls_tagged",
    "csls_lifecycle_ecp5": "swim_csls_lifecycle",
    "csls_pair_ecp5": "swim_csls_pair_resolver",
    "resolver_pipe_ecp5": "swim_transition_resolve_pipe",
    "csls_observer_ecp5": "swim_csls_observer",
    "csls_stream_observer_ecp5": "swim_csls_stream_observer",
    "transition_observed_ecp5": "swim_transition_observed",
    "transition_observed_reg_ecp5": "swim_transition_observed_reg",
    "csls_threshold_ecp5": "swim_csls_threshold_eval",
    "csls_compare_ecp5": "swim_csls_compare_eval",
    "csls_compare_pipe_ecp5": "swim_csls_compare_pipe",
    "csls_compare_tagged_ecp5": "swim_csls_compare_tagged",
    "csls_bank_adapter_ecp5": "swim_csls_bank_eval",
    "csls_observed_compare_ecp5": "swim_csls_observed_compare_eval",
    "csls_following_compare_ecp5": "swim_csls_following_compare_eval",
    "csls_dual_compare_ecp5": "swim_csls_dual_compare_eval",
    "transition_dual_observed_ecp5": "swim_transition_dual_observed_eval",
    "transition_dual_observed_reg_ecp5": "swim_transition_dual_observed_reg_eval",
}
DIAGNOSTICS = set("swim_flux_interval swim_transition_bounds swim_correction_params swim_correction_acquire swim_correction_path".split())

def validate_manifest(root):
    entries = (root / "rtl.f").read_text().splitlines()
    if not entries or len(entries) != len(set(entries)):
        raise ValueError("empty or duplicate RTL manifest")
    for entry in entries:
        if not re.fullmatch(r"[A-Za-z0-9_]+\.vhd", entry) or not (root / entry).is_file():
            raise ValueError("invalid RTL manifest entry: " + entry)
    return set(entries)

def report(base, head):
    files = sorted(ROOT.glob("*.vhd"))
    units, tokens, graph = {}, {}, {}
    opaque = set()
    for path in files:
        source = re.sub(r"--[^\n]*", "", path.read_text()).lower()
        names = set(re.findall(r"\b(?:entity|package|configuration|context)\s+(\w+)\s+is\b", source))
        if not names or re.search(r"\bpackage\s+body\s+\w+\s+is\b", source):
            opaque.add(path.name)
        for name in names:
            if name in units and units[name] != path.name:
                raise ValueError("duplicate design unit " + name)
            units[name] = path.name
        tokens[path.name] = set(re.findall(r"\b[a-z][a-z0-9_]*\b", source))
    for path, words in tokens.items():
        graph[path] = sorted({units[w] for w in words & units.keys()} - {path})
    def closure(names):
        todo = [units[n] for n in names]
        seen = set()
        while todo:
            node = todo.pop()
            if node not in seen:
                seen.add(node)
                todo.extend(graph[node])
        return sorted(seen)
    targets = {job: closure({unit}) for job, unit in TARGETS.items()}
    workflow = (ROOT / ".github/workflows/fpga.yml").read_text()
    actual = set(re.findall(r"^  (\w+):\s*$", workflow, re.M))
    extra = {"standalone_synthesis"} if "ecp5" in TARGETS else set()
    if actual != (TARGETS.keys() | extra | ({"diagnostic_summary", "execution_plan"} if extra else set())):
        raise ValueError("FPGA job inventory changed")
    if extra:
        manifest = validate_manifest(ROOT)
        targets["standalone_synthesis"] = closure(DIAGNOSTICS)
        for job, deps in targets.items():
            outside = set(deps) - manifest
            allowed = {TARGETS[job] + ".vhd"} if job in TARGETS and TARGETS[job].endswith("_eval") else set()
            if outside - allowed:
                raise ValueError("unmanifested dependencies: " + job + ": " + str(sorted(outside - allowed)))
    changed = subprocess.check_output(["git", "diff", "--name-only", "--no-renames", base, head], cwd=ROOT, text=True).splitlines()
    unknown = [p for p in changed if (p not in graph or p in opaque) and not p.lower().endswith(".md")]
    if opaque and any(p.lower().endswith(".vhd") for p in changed):
        unknown.extend(sorted(opaque - set(unknown)))
    # Testbench changes remain full coverage until regression selection is validated.
    full = bool(unknown or any(p.startswith("tb_") for p in changed))
    selected = [j for j, deps in targets.items() if full or set(changed).intersection(deps)]
    return {"mode":"shadow", "changed":changed, "full_fallback":full, "unknown":unknown,
            "graph":graph, "target_dependencies":targets, "candidate_selected":selected,
            "candidate_skipped":sorted(set(targets)-set(selected)),
            "actual_selected":sorted(targets)}

def comparison_base(base, head, baseline):
    if baseline:
        if not re.fullmatch(r"[0-9a-f]{40}", baseline):
            raise ValueError("invalid qualified baseline SHA")
        subprocess.check_call(["git", "merge-base", "--is-ancestor", baseline, head], cwd=ROOT)
        base = baseline
    return base, baseline

if __name__ == "__main__":
    try:
        base, head = sys.argv[1:]
        base, baseline = comparison_base(base, head, os.environ.get("QUALIFIED_BASELINE", ""))
        result = report(base, head)
        result["comparison_base"] = base
        result["comparison_head"] = head
        result["qualified_baseline"] = bool(baseline)
    except Exception as exc:
        result = {"mode":"shadow", "full_fallback":True, "error":str(exc),
                  "candidate_selected":sorted(set(TARGETS) | {"standalone_synthesis"}), "actual_selected":sorted(set(TARGETS) | {"standalone_synthesis"})}
    targets = set(TARGETS) | {"standalone_synthesis"}
    policy = execution_policy(result, targets,
                              enabled=os.environ.get("TARGETED_EXECUTION") == "true",
                              event=os.environ.get("GITHUB_EVENT_NAME", ""),
                              ref=os.environ.get("GITHUB_REF", ""))
    result["execution_policy"] = policy
    result["job_decisions"] = {job: job in policy["selected"] for job in sorted(targets)}
    result["job_decisions"] = validated_decisions(result, targets)
    print(json.dumps(result, indent=2, sort_keys=True))
