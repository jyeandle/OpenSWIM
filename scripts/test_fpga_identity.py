import unittest
from fpga_aggregate import expected_artifacts, identity_report

class IdentityTests(unittest.TestCase):
    def test_matrix_sizes(self):
        self.assertEqual(len(expected_artifacts([1])),30)
        self.assertEqual(len(expected_artifacts(range(1,6))),94)

    def test_complete(self):
        expected=expected_artifacts([1])
        self.assertFalse(any(identity_report([{"artifact":n} for n in expected],expected).values()))

    def test_duplicate_masks_missing(self):
        expected={"a","b"}
        r=identity_report([{"artifact":"a/x"},{"artifact":"a/y"}],expected)
        self.assertEqual(r["missing_identities"],["b"])
        self.assertEqual(r["duplicate_identities"],["a"])

    def test_unexpected(self):
        self.assertEqual(identity_report([{"artifact":"other"}],{"a"})["unexpected_identities"],["other"])
