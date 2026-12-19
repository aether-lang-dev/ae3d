"""Offline tests for the Mac timing report."""
import unittest

from mac_queue import timing_summary


def job(name, created, start, end):
    def stamp(minute):
        return f"2026-01-01T00:{minute:02d}:00Z"

    return dict(name=name, created_at=stamp(created), started_at=stamp(start),
                completed_at=stamp(end), runner_name="hosted", conclusion="success")


class MacTiming(unittest.TestCase):
    def test_overlapping_queues_and_different_longest_job(self):
        rows = [job("macos", 0, 5, 25), job("macos-2", 0, 18, 28),
                job("linux", 0, 3, 47)]
        self.assertEqual(timing_summary(rows), ("macos-2", "28:00", "20:00", "8:00"))

    def test_staggered_creation_and_reused_job(self):
        rows = [job("macos", 0, 0, 8), job("macos-2", 5, 7, 16),
                job("macos-3", 6, 0, 5)]
        self.assertEqual(timing_summary(rows), ("macos-2", "16:00", "14:00", "2:00"))
        self.assertIsNone(timing_summary(rows[-1:]))

    def test_pending_or_failed_attempt_has_no_estimate(self):
        ok = job("macos", 0, 0, 1)
        for status in (None, "failure", "cancelled"):
            self.assertIsNone(timing_summary([ok, dict(ok, conclusion=status)]))


if __name__ == "__main__":
    unittest.main()
