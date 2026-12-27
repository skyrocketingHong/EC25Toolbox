"""Regression checks for release numbering. No bundle creation or network access."""

import plistlib
import runpy
import unittest
from pathlib import Path
from unittest.mock import patch

module = runpy.run_path(str(Path(__file__).resolve().parents[1] / "Tools" / "stamp-build.py"))
stamp = module["stamp"]


def source(target="27.2.2", baseline="27.2.1 1C2 28", counter="29"):
    return {
        "CFBundleIdentifier": "org.example.app",
        "CFBundleName": "App",
        "CFBundleDisplayName": "App",
        "CFBundleShortVersionString": target,
        "CFBundleVersion": counter,
        "FuyaoBuildBaseline": baseline,
    }


class VersionTests(unittest.TestCase):
    def test_channels_reuse_counter_and_release_with_nine_is_not_beta(self):
        info = source("27.0.1", "27.0.0 1A8 8", "9")
        beta = stamp(info, "beta")
        self.assertEqual(beta["FuyaoBuildTrain"], "1A98")
        self.assertEqual(beta["CFBundleShortVersionString"], "27.0.0")
        self.assertEqual(beta["CFBundleIdentifier"], "org.example.app.beta")
        self.assertEqual(beta["CFBundleDisplayName"], "App Beta")
        release = stamp(info, "release")
        self.assertEqual(release["FuyaoBuildTrain"], "1A9")
        self.assertEqual(release["CFBundleVersion"], beta["CFBundleVersion"])
        self.assertEqual(release["CFBundleIdentifier"], "org.example.app")
        self.assertNotIn("FuyaoBuildBaseline", release)
        self.assertEqual(stamp(info, "release"), release)

    def test_patch_minor_and_generation(self):
        for info, expected in [
            (source(), "1C3"),
            (source(counter="31"), "1C4"),
            (source("27.1.0", "27.0.0 1A9 9", "10"), "1B1"),
            (source("27.2.0", "27.1.0 1B1 10", "12"), "1C2"),
            (source("27.26.0", "27.25.1 1Z14 28"), "1AA1"),
            (source("28.0.0", counter="30"), "2A2"),
        ]:
            self.assertEqual(stamp(info, "release")["FuyaoBuildTrain"], expected)

    def test_reject_invalid_steps_counters_and_train(self):
        for info in [source("27.2.0"), source("27.2.3"), source("27.3.1"),
                     source("27.4.0"), source("28.1.0"), source("29.0.0"),
                     source("27.02.2"), source(counter="28"), source(counter="029"),
                     source(baseline="27.2.1 1B2 28"), source(baseline="27.2.1 1C02 28")]:
            with self.subTest(info=info), self.assertRaises(ValueError):
                stamp(info, "release")

    def test_stale_baseline_rejected_against_published_version(self):
        previous = source("27.2.1", "27.2.0 1C1 27", "28")
        plist = plistlib.dumps(previous)
        with patch("subprocess.check_output", side_effect=[b"27.2.1\n", plist] * 2):
            module["check_release"](source())
            with self.assertRaises(ValueError):
                module["check_release"](source(baseline="27.2.1 1C1 27"))


if __name__ == "__main__":
    unittest.main()
