#!/usr/bin/env python3
"""Extract diagnostic summaries without overriding tool exit status."""
import json
import re
import sys
from pathlib import Path

def summarize(log):
    clocks = {}
    for name, mhz, status, target in re.findall(
        r"Max frequency for clock '([^']+)':\s*([\d.]+) MHz \((PASS|FAIL) at ([\d.]+) MHz\)", log):
        clocks[name] = {"mhz":float(mhz), "target_mhz":float(target), "status":status,
                        "headroom_percent":round((float(mhz)/float(target)-1)*100,2)}
    resources = {}
    for name, used, capacity in re.findall(r"\b(TRELLIS_[A-Z_]+|DP16KD|MULT18X18D):\s*(\d+)/(\d+)",log):
        resources[name] = {"used":int(used),"capacity":int(capacity)}
    errors = [line.strip() for line in log.splitlines() if re.search(r"\bERROR:",line)]
    complete = "Program finished normally" in log
    status = "FAIL" if errors or any(c["status"]=="FAIL" for c in clocks.values()) else (
        "PASS" if complete and clocks else "INCOMPLETE")
    return {"status":status,"route_complete":complete,"clocks":clocks,"resources":resources,"errors":errors}

def main():
    directory = Path(sys.argv[1])
    directory.mkdir(parents=True,exist_ok=True)
    path = directory / "timing.log"
    result = summarize(path.read_text(errors="replace") if path.exists() else "")
    (directory / "timing-summary.json").write_text(json.dumps(result,indent=2)+"\n")
    print(json.dumps(result,indent=2))

if __name__ == "__main__":
    main()
