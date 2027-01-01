import unittest
from fpga_summary import summarize

class SummaryTests(unittest.TestCase):
    def test_final_route(self):
        r = summarize("Max frequency for clock 'clk': 92.47 MHz (FAIL at 96.00 MHz)\nMax frequency for clock 'clk': 107.15 MHz (PASS at 96.00 MHz)\nTRELLIS_COMB: 1748/24288\nTRELLIS_FF: 591/24288\nProgram finished normally.")
        self.assertEqual(r["status"], "PASS")
        self.assertEqual(r["clocks"]["clk"]["mhz"], 107.15)
        self.assertEqual(r["clocks"]["clk"]["headroom_percent"], 11.61)
        self.assertEqual(r["resources"]["TRELLIS_COMB"]["used"],1748)
    def test_multiple_clocks(self):
        r = summarize("Max frequency for clock 'a': 110 MHz (PASS at 96 MHz)\nMax frequency for clock 'b': 90 MHz (FAIL at 96 MHz)\nProgram finished normally.")
        self.assertEqual(r["status"],"FAIL")
        self.assertEqual(len(r["clocks"]),2)
    def test_placement_failure(self):
        r = summarize("ERROR: Unable to place cell 'params[88]'")
        self.assertEqual(r["status"],"FAIL")
        self.assertFalse(r["route_complete"])
    def test_incomplete(self):
        for log in ["", "garbled", "Max frequency for clock 'clk': 110 MHz (PASS at 96 MHz)", "Program finished normally."]:
            self.assertEqual(summarize(log)["status"],"INCOMPLETE")
    def test_error_overrides_pass(self):
        self.assertEqual(summarize("Max frequency for clock 'clk': 110 MHz (PASS at 96 MHz)\nERROR: failed\nProgram finished normally.")["status"],"FAIL")

if __name__ == "__main__":
    unittest.main()
