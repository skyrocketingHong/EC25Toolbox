"""Validate release metadata and stamp a staged macOS Info.plist before signing."""

import argparse
import os
import plistlib
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "Resources" / "EC25Toolbox-Info.plist"
VERSION = "CFBundleShortVersionString"
COUNTER = "CFBundleVersion"
BASELINE = "FuyaoBuildBaseline"
NUMBER = "FuyaoBuildTrain"  # Historical bundle key stores the full Build Number.


def train_letters(minor):
    letters = ""
    index = minor + 1
    while index:
        index, remainder = divmod(index - 1, 26)
        letters = chr(ord("A") + remainder) + letters
    return letters


def version(value):
    if not re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", value):
        raise ValueError("Expected a full Y.M.P version without leading zeros")
    return tuple(map(int, value.split(".")))


def build_number(info, phase):
    last, anchor, counter = info[BASELINE].split()
    year, minor, patch = version(last)
    target = version(info[VERSION])
    numeric = info[COUNTER]
    if not all(re.fullmatch(r"[1-9][0-9]*", v) for v in (counter, numeric)):
        raise ValueError("Build counters must be positive decimal integers")
    batches = int(numeric) - int(counter)
    if batches < 1:
        raise ValueError("CFBundleVersion must exceed the previous release counter")
    train = re.fullmatch(r"([1-9][0-9]*)([A-Z]+)([1-9][0-9]*)", anchor)
    if not train or train[2] != train_letters(minor):
        raise ValueError(f"Baseline {last} requires train {train_letters(minor)}")
    if target not in ((year, minor, patch), (year, minor, patch + 1),
                      (year, minor + 1, 0), (year + 1, 0, 0)):
        raise ValueError(f"Version rollback or invalid step from {last} to {info[VERSION]}")
    generation, letters, serial = train.groups()
    n = int(serial) + batches - 1
    if phase == "beta":
        return f"{generation}{letters}9{n}"
    if phase != "release":
        raise ValueError("Expected beta or release")
    if target[:2] != (year, minor):
        generation = int(generation) + (target[0] - year)
        return f"{generation}{train_letters(target[1])}{batches}"
    if target[2] == patch:  # Local build of the same product version.
        return f"{generation}{letters}{n + 1}"
    return f"{generation}{letters}{max(int(serial) + 1, n)}"


def stamp(info, phase):
    info = info.copy()
    info[NUMBER] = build_number(info, phase)
    last = info.pop(BASELINE).split()[0]
    if phase == "beta":
        info[VERSION] = last
        info["CFBundleIdentifier"] += ".beta"
        info["CFBundleDisplayName"] += " Beta"
        info["CFBundleName"] += " Beta"
    return info


def check_release(info):
    """Compare the proposed baseline with the latest tagged production source."""
    def git(*args):
        return subprocess.check_output(["git", *args], cwd=ROOT)

    tags = {}
    for tag in git("tag", "--list").decode().splitlines():
        match = re.fullmatch(r"([0-9]+(?:\.[0-9]+){0,2})", tag)
        if match:
            full = match[1] + ".0" * (2 - match[1].count("."))
            tags[version(full)] = tag
    # A retry on the same immutable tag must validate against its predecessor.
    target = version(info[VERSION])
    if target in tags:
        current = tags.pop(target)
        if (current not in git("tag", "--points-at", "HEAD").decode().splitlines()
                or info != plistlib.loads(git("show", f"HEAD:{SOURCE.relative_to(ROOT)}"))):
            raise ValueError(f"Version is already tagged as {current}")
    if not tags:
        raise ValueError("No prior release tag available")
    latest = max(tags)
    tag = tags[latest]
    old = plistlib.loads(git("show", f"refs/tags/{tag}:{SOURCE.relative_to(ROOT)}"))
    if version(old[VERSION]) != latest or version(info[VERSION]) <= latest:
        raise ValueError(f"Release must follow the latest production tag {tag}")
    expected = f"{old[VERSION]} {build_number(old, 'release')} {old[COUNTER]}"
    if info[BASELINE] != expected:
        raise ValueError(f"Set {BASELINE} to {expected}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("staged", nargs="?", type=Path, help="staged plist to stamp")
    mode.add_argument("--lint", action="store_true", help="preview both channels")
    mode.add_argument("--release", action="store_true", help="check against production tags")
    mode.add_argument("--verify", type=Path, help="compare a packaged plist to the source")
    args = parser.parse_args()
    phase = os.environ.get("FUYAO_BUILD_PHASE", "release")
    try:
        if args.staged and args.staged.resolve() == SOURCE:
            raise ValueError("Only a staged plist may be stamped")
        info = plistlib.loads((args.staged or SOURCE).read_bytes())
        # Mirror the optional local packaging overrides in Tools/ec25.swift.
        if args.verify:
            for key, variable in ((VERSION, "APP_VERSION"), (COUNTER, "BUILD_NUMBER"),
                                  ("CFBundleIdentifier", "BUNDLE_IDENTIFIER")):
                info[key] = os.environ.get(variable, info[key])
        if args.release:
            check_release(info)
        if args.release or args.lint:
            for channel in ("beta", "release"):
                result = stamp(info, channel)
                print(channel, result[VERSION], result[NUMBER], result[COUNTER])
            return
        result = stamp(info, phase)
        if args.verify:
            actual = plistlib.loads(args.verify.read_bytes())
            for key in (VERSION, NUMBER, COUNTER, "CFBundleIdentifier"):
                if actual.get(key) != result[key]:
                    raise ValueError(f"{key} must be {result[key]}")
        else:
            args.staged.write_bytes(plistlib.dumps(result, sort_keys=False))
        print(result["CFBundleDisplayName"], result[NUMBER])
    except (KeyError, TypeError, ValueError, OSError, subprocess.CalledProcessError,
            plistlib.InvalidFileException) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
