import json
import tempfile
import unittest
from pathlib import Path
from fpga_aggregate import aggregate, validate_timing

class AggregateTests(unittest.TestCase):
    def test_invalid_pass(self):
        valid={"status":"PASS","route_complete":True,"errors":[],"clocks":{"clk":{"mhz":100,"target_mhz":96,"status":"PASS"}}}
        self.assertEqual(validate_timing(valid),valid)
        for change in ({"clocks":{}},{"route_complete":False},{"errors":["ERROR"]},{"clocks":[]},{"clocks":{"clk":{"mhz":95,"target_mhz":96,"status":"PASS"}}},{"clocks":{"clk":{"mhz":95,"target_mhz":90,"status":"PASS"}}},{"clocks":{"clk":{"mhz":float("nan"),"target_mhz":96,"status":"PASS"}}}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                validate_timing({**valid,**change})
        with self.assertRaises(ValueError):
            validate_timing({"status":"PASS"})

    def test_missing(self):
        with tempfile.TemporaryDirectory() as d:
            r=aggregate(Path(d),30)
            self.assertEqual(r["missing"],30)
            self.assertEqual(r["counts"]["PASS"],0)

    def test_mixed(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            for i, payload in enumerate(['{"status":"PASS","route_complete":true,"errors":[],"clocks":{"clk":{"mhz":100,"target_mhz":96,"status":"PASS"}}}','{"status":"FAIL"}','broken','{"status":"UNKNOWN"}']):
                p=root/str(i)
                p.mkdir()
                (p/"timing-summary.json").write_text(payload)
            r=aggregate(root,5)
            self.assertEqual(r["counts"],{"PASS":1,"FAIL":1,"INCOMPLETE":2})
            self.assertEqual(r["missing"],1)
            self.assertEqual(aggregate(root,3)["excess"],1)

if __name__ == "__main__":
    unittest.main()
