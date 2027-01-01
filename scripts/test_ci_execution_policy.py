import unittest
from ci_execution_policy import execution_policy, DEVELOPMENT_REF

class ExecutionPolicyTests(unittest.TestCase):
    def setUp(self):
        self.targets={"core","board"}
        self.report={"qualified_baseline":True,"full_fallback":False,"candidate_selected":["core"],"candidate_skipped":["board"]}
    def run_policy(self, report=None, enabled=True, event="push", ref=DEVELOPMENT_REF):
        return execution_policy(self.report if report is None else report,self.targets,enabled,event,ref)
    def test_default_full(self):
        self.assertEqual(execution_policy(self.report,self.targets)["selected"],["board","core"])
    def test_valid_targeted(self):
        self.assertEqual(self.run_policy()["selected"],["core"])
    def test_other_events(self):
        for event,ref in [("workflow_dispatch",DEVELOPMENT_REF),("pull_request",DEVELOPMENT_REF),("push","refs/heads/main")]:
            self.assertEqual(self.run_policy(event=event,ref=ref)["mode"],"full")
    def test_invalid_report(self):
        for changes in [{"qualified_baseline":False},{"full_fallback":True},{"error":"failed"},{"candidate_selected":["unknown"]},{"candidate_skipped":[]},{"candidate_selected":["core","core"]},{"candidate_skipped":["core","board"]}]:
            self.assertEqual(self.run_policy({**self.report,**changes})["mode"],"full")
