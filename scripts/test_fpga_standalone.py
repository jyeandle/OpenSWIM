import tempfile
import unittest
from pathlib import Path
from fpga_aggregate import standalone_report, STANDALONE_UNITS

class StandaloneTests(unittest.TestCase):
    def test_standalone_coverage(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            self.assertFalse(standalone_report(root)["pass"])
            folder=root/"standalone-synthesis-diagnostics"
            folder.mkdir()
            path=folder/"summary.csv"
            rows=[u+",PASS" for u in sorted(STANDALONE_UNITS)]
            for data,expected in [(rows,True),(rows[:-1],False),(rows+[rows[0]],False),(rows[:-1]+["unknown,PASS"],False),(rows[:-1]+[rows[-1].replace("PASS","FAIL")],False)]:
                path.write_text("unit,status\n"+"\n".join(data)+"\n")
                self.assertEqual(standalone_report(root)["pass"],expected)
            path.write_text("bad,header\n")
            self.assertFalse(standalone_report(root)["pass"])
