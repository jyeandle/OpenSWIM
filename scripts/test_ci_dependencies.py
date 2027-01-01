import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import ci_dependencies as ci

class DependencyTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        (self.root / ".github/workflows").mkdir(parents=True)
        (self.root / ".github/workflows/fpga.yml").write_text("jobs:\n  target:\n")
        for name, body in {
            "leaf": "entity leaf is end;",
            "mid": "entity mid is end; architecture rtl of mid is begin u: entity work.leaf; end;",
            "top": "entity top is end; architecture rtl of top is begin u: entity work.mid; end;",
            "other": "entity other is end;",
            "pkg": "package pkg is end;",
        }.items():
            (self.root / (name + ".vhd")).write_text(body)
        for name, value in [("ROOT", self.root), ("TARGETS", {"target":"top"})]:
            p = patch.object(ci, name, value)
            p.start()
            self.addCleanup(p.stop)

    def report(self, changed):
        with patch.object(ci.subprocess, "check_output", return_value="\n".join(changed)):
            return ci.report("base", "head")

    def test_transitive(self):
        r = self.report(["leaf.vhd"])
        self.assertEqual(r["candidate_selected"], ["target"])
        self.assertEqual(r["target_dependencies"]["target"], ["leaf.vhd","mid.vhd","top.vhd"])

    def test_unrelated(self):
        r = self.report(["other.vhd"])
        self.assertEqual(r["candidate_skipped"], ["target"])
        self.assertEqual(r["actual_selected"], ["target"])

    def test_package(self):
        p = self.root / "leaf.vhd"
        p.write_text("use work.pkg.all; " + p.read_text())
        self.assertEqual(self.report(["pkg.vhd"])["candidate_selected"], ["target"])

    def test_unknown(self):
        for name in ["removed.vhd","rtl.f","tests.f","tb_top.vhd",".github/workflows/fpga.yml"]:
            with self.subTest(name=name):
                r = self.report([name])
                self.assertTrue(r["full_fallback"])
                self.assertEqual(r["candidate_selected"], ["target"])

    def test_documentation(self):
        self.assertEqual(self.report(["README.md"])["candidate_selected"], [])

    def test_inventory(self):
        (self.root / ".github/workflows/fpga.yml").write_text("jobs:\n  new_target:\n")
        with self.assertRaises(ValueError):
            self.report(["leaf.vhd"])

    def test_duplicate(self):
        (self.root / "duplicate.vhd").write_text("entity leaf is end;")
        with self.assertRaises(ValueError):
            self.report(["leaf.vhd"])

if __name__ == "__main__":
    unittest.main()
