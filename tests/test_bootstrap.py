"""Tests for the resampling code, against slow but obvious calculations."""
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
from bootstrap import draw_matches, resampled_medians, resampled_shares  # noqa: E402


class Resampling(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(1)
        self.match = rng.integers(0, 6, 101)
        self.seconds = rng.integers(0, 40, 101) / 10
        self.flag = rng.integers(0, 2, 101)
        self.counts = draw_matches(6, 300, rng)

    def copies(self, values, counts):
        """The obvious way: really copy each match's rows."""
        return np.concatenate([np.repeat(values[self.match == m], c) for m, c in enumerate(counts)])

    def test_each_pretend_dataset_has_the_same_number_of_matches(self):
        self.assertTrue((self.counts.sum(axis=1) == 6).all())

    def test_median_equals_copying_the_rows(self):
        fast = resampled_medians(self.seconds, self.match, self.counts)
        slow = [np.median(self.copies(self.seconds, c)) for c in self.counts]
        np.testing.assert_allclose(fast, slow)

    def test_share_equals_copying_the_rows(self):
        fast = resampled_shares(self.flag, np.ones(101), self.match, self.counts)
        slow = [100 * self.copies(self.flag, c).mean() for c in self.counts]
        np.testing.assert_allclose(fast, slow)

    def test_match_with_no_rows_gives_no_answer_not_zero(self):
        result = resampled_medians([1.0, 2.0], [0, 0], np.array([[0, 2]]))
        self.assertTrue(np.isnan(result[0]))


if __name__ == "__main__":
    unittest.main()
