import unittest
from ci_execution_policy import execution_policy, validated_decisions, DEVELOPMENT_REF

class DecisionValidationTests(unittest.TestCase):
    def test_malformed_policy(self):
        valid={"qualified_baseline":True,"full_fallback":False,"candidate_selected":["a"],"candidate_skipped":["b"]}
        for change in ({"qualified_baseline":"true"},{"full_fallback":0},{"candidate_selected":[{}]},{"candidate_skipped":[[]]}):
            r=execution_policy({**valid,**change},{"a","b"},True,"push",DEVELOPMENT_REF)
            self.assertEqual(r["mode"],"full")
    def test_decisions(self):
        targets={"a","b"}
        self.assertEqual(validated_decisions({"job_decisions":{"a":True,"b":False}},targets),{"a":True,"b":False})
        for d in ({},{"a":False},{"a":False,"b":0},{"a":False,"b":False,"c":True},[]):
            self.assertEqual(validated_decisions({"job_decisions":d},targets),{"a":True,"b":True})
