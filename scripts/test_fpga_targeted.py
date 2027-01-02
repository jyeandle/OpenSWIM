import unittest
from fpga_aggregate import expected_artifacts, selected_artifacts, qualification_report

class TargetedAccountingTests(unittest.TestCase):
    def test_selection(self):
        self.assertEqual(len(selected_artifacts([1],["ecp5","board_ecp5"])),16)
        self.assertEqual(selected_artifacts([1],["csls_bank_adapter_ecp5"]),{"csls-bank-adapter-ecp5-speed8-seed1"})
        self.assertEqual(selected_artifacts([1],["standalone_synthesis"]),set())
        self.assertEqual(selected_artifacts([1],["csls_observed_compare_ecp5"]),{"csls-observed-compare-ecp5-speed8-seed1"})
        self.assertEqual(selected_artifacts([1],["csls_following_compare_ecp5"]),{"csls-following-compare-ecp5-speed8-seed1"})
        self.assertEqual(selected_artifacts([1],["csls_dual_compare_ecp5"]),{"csls-dual-compare-ecp5-speed8-seed1"})
    def test_targeted(self):
        universe=expected_artifacts([1])
        expected=selected_artifacts([1],["csls_bank_adapter_ecp5"])
        rows=[{"artifact":n,"status":"PASS"} for n in expected]
        r=qualification_report(rows,expected,universe)
        self.assertTrue(r["qualification_pass"])
        self.assertEqual(r["scope"],"targeted")
        self.assertEqual(len(r["intentionally_skipped"]),33)
        self.assertFalse(qualification_report([],expected,universe)["qualification_pass"])
        rows[0]["status"]="FAIL"
        self.assertFalse(qualification_report(rows,expected,universe)["qualification_pass"])
    def test_full(self):
        universe=expected_artifacts([1])
        rows=[{"artifact":n,"status":"PASS"} for n in universe]
        self.assertTrue(qualification_report(rows,universe,universe)["qualification_pass"])
        self.assertEqual(qualification_report(rows,universe,universe)["scope"],"full")
