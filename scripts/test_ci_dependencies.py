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

    def test_opaque_source(self):
        (self.root / "opaque.vhd").write_text("architecture rtl of other is begin end;")
        for changed in ("opaque.vhd", "other.vhd", "leaf.vhd"):
            with self.subTest(changed=changed):
                r = self.report([changed])
                self.assertTrue(r["full_fallback"])
                self.assertEqual(r["candidate_selected"], ["target"])
                self.assertIn("opaque.vhd", r["unknown"])
        self.assertFalse(self.report(["README.md"])["full_fallback"])

    def test_separate_package_body(self):
        (self.root / "pkg_body.vhd").write_text("package body pkg is end;")
        r = self.report(["other.vhd"])
        self.assertTrue(r["full_fallback"])
        self.assertIn("pkg_body.vhd", r["unknown"])

    def test_inventory(self):
        (self.root / ".github/workflows/fpga.yml").write_text("jobs:\n  new_target:\n")
        with self.assertRaises(ValueError):
            self.report(["leaf.vhd"])

    def test_duplicate(self):
        (self.root / "duplicate.vhd").write_text("entity leaf is end;")
        with self.assertRaises(ValueError):
            self.report(["leaf.vhd"])

class RepositoryDependencyTests(unittest.TestCase):
    def report(self, changed):
        with patch.object(ci.subprocess, "check_output", return_value="\n".join(changed)):
            return ci.report("base", "head")

    def test_bank_harness(self):
        for name in ["swim_csls_bank_adapter.vhd", "swim_csls_bank_eval.vhd"]:
            self.assertEqual(set(self.report([name])["candidate_selected"]), {"csls_bank_adapter_ecp5", "csls_observed_compare_ecp5", "csls_dual_compare_ecp5", "transition_dual_observed_ecp5", "transition_dual_observed_reg_ecp5"} if name == "swim_csls_bank_adapter.vhd" else {"csls_bank_adapter_ecp5"})

    def test_compare_pipeline(self):
        self.assertEqual(set(self.report(["swim_csls_compare_pipe.vhd"])["candidate_selected"]),
                         {"csls_compare_pipe_ecp5", "csls_compare_tagged_ecp5", "csls_observed_compare_ecp5", "csls_following_compare_ecp5", "csls_dual_compare_ecp5", "transition_dual_observed_ecp5", "transition_dual_observed_reg_ecp5"})

    def test_stream(self):
        r = self.report(["swim_transition_stream.vhd"])
        self.assertTrue({"ecp5", "board_ecp5", "transition_observed_ecp5",
                         "transition_observed_reg_ecp5", "transition_dual_observed_ecp5", "transition_dual_observed_reg_ecp5"} <= set(r["candidate_selected"]))
        self.assertNotIn("csls_bank_adapter_ecp5", r["candidate_selected"])

    def test_diagnostic(self):
        self.assertIn("standalone_synthesis", self.report(["swim_correction_acquire.vhd"])["candidate_selected"])

    def test_manifest(self):
        r = self.report(["rtl.f"])
        self.assertTrue(r["full_fallback"])
        self.assertEqual(set(r["candidate_selected"]), set(r["actual_selected"]))

if __name__ == "__main__":
    unittest.main()
