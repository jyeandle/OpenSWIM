"""Conservative execution policy; independent of workflow job gating."""
DEVELOPMENT_REF = "refs/heads/release-0.61-fpga-mapping"

def execution_policy(report, targets, enabled=False, event="", ref=""):
    targets = set(targets)
    reason = None
    if not enabled:
        reason = "targeted execution disabled"
    elif event != "push" or ref != DEVELOPMENT_REF:
        reason = "full qualification event"
    elif not isinstance(report, dict) or report.get("qualified_baseline") is not True or report.get("full_fallback") is not False or report.get("error"):
        reason = "unqualified dependency report"
    else:
        selected = report.get("candidate_selected")
        skipped = report.get("candidate_skipped")
        if not isinstance(selected,list) or not isinstance(skipped,list):
            reason = "missing selection inventory"
        elif any(type(v) is not str for v in selected + skipped):
            reason = "invalid selection item"
        elif set(selected) | set(skipped) != targets or set(selected) & set(skipped) or len(selected)!=len(set(selected)) or len(skipped)!=len(set(skipped)):
            reason = "invalid selection inventory"
    return {"mode":"full" if reason else "targeted",
            "reason":reason or "qualified development selection",
            "selected":sorted(targets if reason else selected),
            "skipped":sorted(set() if reason else skipped)}


def validated_decisions(report, targets):
    targets = set(targets)
    decisions = report.get("job_decisions") if isinstance(report, dict) else None
    if not isinstance(decisions, dict) or set(decisions) != targets or any(type(v) is not bool for v in decisions.values()):
        return dict.fromkeys(sorted(targets), True)
    return decisions
