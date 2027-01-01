import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import ci_dependencies as ci

class BaselineTests(unittest.TestCase):
    def test_cumulative_changes(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            def git(*args):
                return subprocess.check_output(["git",*args],cwd=root,text=True).strip()
            git("init","-q")
            git("config","user.email","test@example.invalid")
            git("config","user.name","Test")
            (root/"a.vhd").write_text("initial")
            git("add",".")
            git("commit","-qm","baseline")
            baseline=git("rev-parse","HEAD")
            (root/"a.vhd").write_text("changed")
            git("commit","-qam","cancelled intermediate")
            previous=git("rev-parse","HEAD")
            (root/"b.vhd").write_text("new")
            git("add",".")
            git("commit","-qm","latest")
            head=git("rev-parse","HEAD")
            with patch.object(ci,"ROOT",root):
                base,_=ci.comparison_base(previous,head,baseline)
                self.assertEqual(set(git("diff","--name-only",base,head).splitlines()),{"a.vhd","b.vhd"})
                with self.assertRaises(subprocess.CalledProcessError):
                    ci.comparison_base(previous,baseline,head)

    def test_invalid_sha(self):
        with self.assertRaises(ValueError):
            ci.comparison_base("previous","head","invalid")

    def test_no_baseline(self):
        self.assertEqual(ci.comparison_base("previous","head",""),("previous",""))

if __name__ == "__main__":
    unittest.main()
