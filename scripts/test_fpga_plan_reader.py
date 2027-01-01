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
