"""Stamp a staged macOS Info.plist. Rebuilding one source batch reuses its number."""

import os
import plistlib
import re
import sys
from pathlib import Path


def build_number(info, phase):
    last, anchor, counter = info.pop("FuyaoBuildBaseline").split()
    current = info["CFBundleShortVersionString"]
    numeric = info["CFBundleVersion"]
    for value in (last, current):
        if not re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", value):
            raise ValueError("CFBundleShortVersionString must use Y.M.P")
    if not re.fullmatch(r"[1-9][0-9]*", numeric) or int(numeric) <= int(counter):
        raise ValueError("CFBundleVersion must exceed the last build counter")
    batches = int(numeric) - int(counter)
    previous = tuple(map(int, last.split(".")))
    target = tuple(map(int, current.split(".")))
    train = re.fullmatch(r"([1-9][0-9]*)([A-Z]+)([1-9][0-9]*)", anchor)
    if not train:
        raise ValueError("Invalid Build Number baseline")
    generation, letters, serial = train.groups()
    n = int(serial) + batches - 1
    if phase == "beta":
        if previous != target:
            raise ValueError("Beta builds must retain the baseline product version")
        return f"{generation}{letters}9{n}"
    if phase != "release" or target < previous:
        raise ValueError("Invalid build phase or product version rollback")
    if target == previous:
        return f"{generation}{letters}{n + 1}"
    if target[0] != previous[0]:
        if target[1:] != (0, 0):
            raise ValueError("An annual upgrade resets both minor and patch")
        return f"{int(generation) + 1}A{batches}"
    if target[1] != previous[1]:
        if target[2]:
            raise ValueError("A minor upgrade resets the patch")
        stem = letters.rstrip("Z")
        next_letter = stem[:-1] + chr(ord(stem[-1]) + 1) if stem else "A"
        letters = next_letter + "A" * (len(letters) - len(stem))
        return f"{generation}{letters}{batches}"
    return f"{generation}{letters}{max(int(serial) + 1, n)}"


if __name__ == "__main__":
    path = Path(sys.argv[1])
    phase = os.environ.get("FUYAO_BUILD_PHASE", "release")
    info = plistlib.loads(path.read_bytes())
    info["FuyaoBuildTrain"] = build_number(info, phase)
    if phase == "beta":
        info["CFBundleIdentifier"] += ".beta"
        info["CFBundleDisplayName"] += " Beta"
        info["CFBundleName"] += " Beta"
    path.write_bytes(plistlib.dumps(info, sort_keys=False))
    print(info["CFBundleDisplayName"], info["FuyaoBuildTrain"])
