import tempfile
import unittest
from pathlib import Path
from ci_dependencies import validate_manifest

class ManifestTests(unittest.TestCase):
    def test_manifest(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            (root/"a.vhd").touch()
            (root/"rtl.f").write_text("a.vhd\n")
            self.assertEqual(validate_manifest(root),{"a.vhd"})
            for invalid in ("", "a.vhd\na.vhd\n", "missing.vhd\n", "../a.vhd\n", "a.vhd \n"):
                with self.subTest(invalid=invalid):
                    (root/"rtl.f").write_text(invalid)
                    with self.assertRaises(ValueError):
                        validate_manifest(root)
