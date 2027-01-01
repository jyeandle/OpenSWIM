import json
import tempfile
import unittest
from pathlib import Path
from fpga_aggregate import planned_jobs

class PlanReaderTests(unittest.TestCase):
    def test_plan_reader(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            targets={"a","b"}
            self.assertEqual(planned_jobs(root,targets),targets)
            folder=root/"fpga-execution-plan"
            folder.mkdir()
            path=folder/"fpga-execution-plan.json"
            for payload in ("broken", "{}", '{"job_decisions":{"a":false}}', '{"job_decisions":{"a":false,"b":0}}'):
                path.write_text(payload)
                self.assertEqual(planned_jobs(root,targets),targets)
            path.write_text(json.dumps({"job_decisions":{"a":True,"b":False}}))
            self.assertEqual(planned_jobs(root,targets),{"a"})

    def test_provenance(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            folder=root/"fpga-execution-plan"
            folder.mkdir()
            path=folder/"fpga-execution-plan.json"
            head,base="a"*40,"b"*40
            targets={"a","b"}
            plan={"job_decisions":{"a":True,"b":False},"comparison_head":head,"comparison_base":base,"qualified_baseline":True}
            path.write_text(json.dumps(plan))
            self.assertEqual(planned_jobs(root,targets,head,base),{"a"})
            for h,b in (("c"*40,base),(head,"c"*40),("",base),(head,"")):
                self.assertEqual(planned_jobs(root,targets,h,b),targets)
            path.write_text(json.dumps({**plan,"qualified_baseline":False}))
            self.assertEqual(planned_jobs(root,targets,head,base),targets)
