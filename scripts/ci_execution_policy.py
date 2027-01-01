"""Conservative execution policy; independent of workflow job gating."""
DEVELOPMENT_REF = "refs/heads/release-0.61-fpga-mapping"

def execution_policy(report, targets, enabled=False, event="", ref=""):
    targets = set(targets)
    reason = None
    if not enabled:
        reason = "targeted execution disabled"
    elif event != "push" or ref != DEVELOPMENT_REF:
        reason = "full qualification event"
    elif not report.get("qualified_baseline") or report.get("full_fallback", True) or report.get("error"):
        reason = "unqualified dependency report"
    else:
        selected = report.get("candidate_selected")
        skipped = report.get("candidate_skipped")
        if not isinstance(selected,list) or not isinstance(skipped,list):
            reason = "missing selection inventory"
        elif set(selected) | set(skipped) != targets or set(selected) & set(skipped) or len(selected)!=len(set(selected)) or len(skipped)!=len(set(skipped)):
            reason = "invalid selection inventory"
    return {"mode":"full" if reason else "targeted",
            "reason":reason or "qualified development selection",
            "selected":sorted(targets if reason else selected),
            "skipped":sorted(set() if reason else skipped)}
