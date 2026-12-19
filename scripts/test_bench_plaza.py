"""Regression checks for the paired Plaza motion report."""
import unittest

from bench_plaza import FRAMES, readings, score, summarize


def sample(time, splay):
    return [
        f"plaza scorecard {time} s: knees backwards 0 s, legs splayed {splay} s, "
        "figures inside each other 0 s, sunk in the ground 0 s, in the car 0 s, "
        "heads spinning 0.25 s, bodies walked through 0 s, toes skating 0.1 cm "
        "a walker-second, legs flickering 4 times walking",
        f"plaza meters {time} s: walking, a toe skating 8 mm at worst, "
        "a sole 10 mm into the ground, a leg flickering 0.22 rad at worst",
    ]


class MotionReport(unittest.TestCase):
    def test_budget_report_checks_presentation_and_counted_frames(self):
        from plaza_budget import MEASURED, parse
        lines = [f"hash {i} -321" for i in range(1, FRAMES + 1)]
        lines.extend(["profile plaza: fixed update: mean=0.05 worst=1.0",
                      "profile plaza measures: meter: mean=0 calls=0",
                      "profile character: fixed update: mean=1.5 worst=3 at=441 calls=24",
                      "profile present=fifo width=1280 height=720",
                      f"profile frames={MEASURED} (from frame 61)",
                      f"percentiles samples={MEASURED} p50_ns=3 p95_ns=6 p99_ns=9",
                      "peak watch=frame: loop frame=81 budget_ns=0 over=0"])
        for timer in ("frame: loop", "frame: simulation", "frame: drawing", "vulkan: fence wait"):
            lines.append(f"budget {timer}: limit_ns=5 frames={MEASURED} missed=2 excess_ns=3")
        output = "\n".join(lines)
        hashes, rows, timings = parse(output, "fifo", 24)
        rates = output + "\nplaza pose rates full=8000 half=9600 quarter=40000 protected=7500"
        parse(rates, "fifo", 24, lod=True)
        with self.assertRaises(ValueError):
            parse(rates, "fifo", 24)
        for invalid in (output, rates.replace("7500", "8001"), rates.replace("9600", "9599")):
            with self.assertRaises(ValueError):
                parse(invalid, "fifo", 24, lod=True)
        self.assertEqual(len(hashes), FRAMES)
        self.assertEqual(rows["frame: loop"], (5, MEASURED, 2, 3))
        self.assertEqual(timings, (3, 6, 9))
        with self.assertRaises(ValueError):
            parse(output, "immediate", 24)
        with self.assertRaises(ValueError):
            parse(output, "fifo", 100)
        for broken in (output + "\n" + lines[-1],
                       output.replace("missed=2", "missed=5000"),
                       output.replace("excess_ns=3", "excess_ns=0"),
                       output.replace("p99_ns=9", "p99_ns=5"),
                       output.replace("from frame 61", "from frame 62"),
                       "\n".join(lines[:-1])):
            with self.assertRaises(ValueError):
                parse(broken, "fifo", 24)

    def test_crowd_requires_each_walker_in_order(self):
        lines = [f"hash {i} -321" for i in range(1, FRAMES + 1)]
        lines.append("profile plaza: its measures taken: mean=0.05 worst=1.0")
        lines += ["plaza 5 s: 100 walkers;", "plaza scorecard 5 s", "plaza meters 5 s",
                  "plaza thrown up 5 s", *(f"  person {i} (struck 0)" for i in range(100))] * 8
        output = "\n".join(lines)
        readings(output, figures=100)
        with self.assertRaises(ValueError):
            readings(output)
        lines[-1] = lines[-2]
        with self.assertRaises(ValueError):
            readings("\n".join(lines), figures=100)

    def test_viewer_requires_every_hash_without_meter_samples(self):
        hashes = [f"hash {i} -321" for i in range(1, FRAMES + 1)]
        profile = "profile plaza: fixed update: mean=0.05 worst=1.0"
        output = "\n".join([profile, "profile plaza measures: meter: mean=0 calls=0"] + hashes)
        self.assertEqual(readings(output, viewer=True), (hashes, 0.05))
        for extra in ("plaza scorecard 5 s", "profile plaza measures: meter: mean=0.3 calls=1"):
            with self.assertRaises(ValueError):
                readings(output + "\n" + extra, viewer=True)
        with self.assertRaises(ValueError):
            readings(output.replace(hashes[-1], ""), viewer=True)

    def test_final_report_only(self):
        result = score(sample(5, 1) + sample(39, 3))
        self.assertEqual(result["splay (s)"], 3)
        self.assertEqual(result["walking flickers"], 4)
        self.assertEqual(result["worst slide (mm)"], 8)

    def test_paired_changes(self):
        first = score(sample(39, 2))
        second = score(sample(39, 3))
        pairs = [(first, second), (second, first)] * 15
        row = next(line for line in summarize(pairs) if line.startswith("splay"))
        self.assertEqual(row.split()[-1], "15/0/15")
        self.assertEqual(float(row.split()[-3]), 0)
        self.assertAlmostEqual(float(row.split()[-2]), (30 / 29) ** 0.5, places=4)
        with self.assertRaises(ValueError):
            list(summarize(pairs[:-1]))

    def test_invalid_measurements(self):
        for value in ("nan", "inf", -1, "missing"):
            with self.assertRaises(ValueError):
                score(sample(39, value))
        with self.assertRaises(ValueError):
            score([sample(39, 1)[0], sample(35, 1)[1]])


if __name__ == "__main__":
    unittest.main()
