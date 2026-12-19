"""Run with python -m unittest discover -s Scripts -v from the repository root."""

import tempfile
import unittest
from decimal import Decimal
from pathlib import Path

from analyze import ROOT, kl_bits, analyze, csv_text, deviation, percent, switching, verify_inputs


class ArchiveTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = list(analyze())
        cls.index = {(r["core"], r["variant"]): r for r in cls.rows}

    def test_scope_and_reference_values(self):
        self.assertEqual(len(self.index), 15)
        self.assertEqual(sum(r["records"] for r in self.rows), 42503)
        self.assertEqual(sum(r["scope"] == "paper" for r in self.rows), 6)
        for core, ref in [("AES-256", "5.181"), ("ASCON", "0.032"), ("DES", "0.002")]:
            row = self.index[core, "Golden"]
            self.assertEqual(row["dynamic_w"], Decimal(ref))
            self.assertEqual(row["delta_tc"], 0)

    def test_dynamic_screen(self):
        hits = {key for key, row in self.index.items()
                if row["scope"] == "paper" and row["abs_dynamic_gt_5pct"]}
        self.assertEqual(hits, {("DES", "T500"), ("DES", "T2300"), ("ASCON", "T500")})
        self.assertEqual(self.index["ASCON", "T2300"]["dynamic_npd_pct"], Decimal("3.13"))

    def test_power_channels_are_separate(self):
        row = self.index["AES-256", "T2300"]
        self.assertEqual(row["dynamic_npd_pct"], Decimal("-1.24"))
        self.assertEqual(row["total_npd_pct"], Decimal("110.79"))
        self.assertEqual(self.index["AES-256", "Golden"]["matched_nets"], 0)

    def test_thesis_table_5_8(self):
        # Column order in each tuple is T500, T2300, T2600, DoS.
        for core, expected in {
            "DES": (46312, 85, 11825, 131),
            "AES-256": (472, -2, 0, -7),
            "ASCON": (3390, -6675, 310, 5403),
        }.items():
            for case, delta in zip(("T500", "T2300", "T2600", "DoS"), expected):
                with self.subTest(core=core, case=case):
                    self.assertEqual(self.index[core, case]["delta_tc"], delta)

    def test_tz_counts_and_deltas(self):
        self.assertEqual(self.index["ASCON", "T500"]["tz_positive"], 151)
        self.assertEqual(self.index["ASCON", "T500"]["delta_tz_positive"], 0)
        self.assertEqual(self.index["ASCON", "T2300"]["tz_positive"], 308)
        self.assertEqual(self.index["ASCON", "T2300"]["delta_tz_positive"], 157)

    def test_different_windows(self):
        self.assertEqual({key for key, r in self.index.items() if not r["same_duration"]},
                         {("AES-256", "T500"), ("DES", "T500"), ("DES", "T2600")})
        self.assertLess(self.index["AES-256", "T500"]["tc_per_us"],
                        self.index["AES-256", "Golden"]["tc_per_us"])

    def test_results_are_current(self):
        self.assertEqual(csv_text(self.rows), (ROOT / "results.csv").read_text(encoding="utf-8"))


class ValidationTests(unittest.TestCase):
    def test_kl_divergence(self):
        self.assertAlmostEqual(kl_bits([0, 0, 0], [0, 0]), 0)
        self.assertAlmostEqual(kl_bits([0, 1, 1], [1, 1, 0]), 0)
        self.assertAlmostEqual(kl_bits([0, 1], [0, 0, 0, 1]), 0.20751875, places=7)
        with self.assertRaises(ValueError):
            kl_bits([], [1])

    def test_kl_preserves_archive_results(self):
        extra = list(analyze(include_kl=True))
        self.assertEqual(len(extra), 15)
        for row in extra:
            value = float(row.pop("kl_bits"))
            self.assertGreaterEqual(value, 0)
            if row["variant"] == "Golden":
                self.assertEqual(value, 0)
        self.assertEqual(csv_text(extra), (ROOT / "results.csv").read_text(encoding="utf-8"))

    def test_zero_reference_and_rounding(self):
        with self.assertRaises(ValueError):
            deviation(Decimal("0.003"), Decimal(0))
        self.assertEqual(percent(Decimal("3.125")), Decimal("3.13"))

    def test_invalid_duration_and_records(self):
        record = "(T0 2) (T1 4) (TX 2) (TZ 2) (TB 0) (TC 3)"
        trace = "(TIMESCALE 1 ps) (DURATION 10) " + record
        self.assertEqual(switching(trace)["tz_positive"], 1)
        self.assertEqual(switching(trace)["tz_full"], 0)
        for invalid in [trace.replace("10", "9"), trace.replace("1 ps", "1 ns"),
                        trace.replace("TC 3", "TC x"), trace + " (TC 3)"]:
            with self.assertRaises(ValueError):
                switching(invalid)

    def test_missing_and_modified_inputs(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            (path / "Scripts").mkdir()
            (path / "Simulation_SAIF" / "DES").mkdir(parents=True)
            manifest = path / "Scripts" / "manifest.csv"
            manifest.write_text("file,sha256_lf\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "Missing entries"):
                verify_inputs(path)
            (path / "Simulation_SAIF/DES/Golden.saif").write_bytes(b"edited")
            manifest.write_text("file,sha256_lf\nSimulation_SAIF/DES/Golden.saif,abc\n", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "differs from manifest"):
                verify_inputs(path)


if __name__ == "__main__":
    unittest.main()
