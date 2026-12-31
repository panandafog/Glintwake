"""Copy successful FramePilot exports into the tracked store folder; validate PNGs.

Usage: python3 Scripts/export-store-screenshots.py Build/FramePilot/Runs/<run> [...]
Original run folders and diagnostics stay under ignored Build/.
"""
import json
import pathlib
import re
import shutil
import struct
import subprocess
import sys

from release.scenes import SCENES, screenshot_name

ROOT = pathlib.Path(__file__).resolve().parents[1]
DEST = ROOT / "AppStore/screenshots"
ACCEPTED = {"iPhone": {(1320, 2868), (1290, 2796), (1260, 2736), (1284, 2778), (1242, 2688)},
            "iPad": {(2064, 2752), (2048, 2732)}, "macOS": {(1280, 800), (2560, 1600), (1440, 900), (2880, 1800)}}
DUO_SIZES = {"primary": {(1398, 2034), (2034, 1398)},
             "primary-1": {(2007, 2853), (2853, 2007)}}


def png_info(path):
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"Not a PNG: {path}")
    width, height, depth, color = struct.unpack(">IIBB", data[16:26])
    if color not in (0, 2):
        # FramePilot exports opaque RGB. Reject alpha and indexed ambiguity.
        raise ValueError(f"Expected opaque grayscale/RGB PNG: {path}")
    return width, height


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    staged = []
    identities = set()
    expected = set()
    for run_arg in sys.argv[1:]:
        run = pathlib.Path(run_arg).resolve()
        manifest = json.loads((run / "run.json").read_text())
        if not manifest.get("finishedAt") or manifest.get("cancelled") or manifest.get("errors"):
            raise SystemExit(f"Run is unfinished, cancelled or has errors: {run}")
        config = manifest["configuration"]
        devices = {}
        for device in config["devices"]:
            is_duo = device.get("deviceType") == "com.apple.CoreSimulator.SimDeviceType.iPhone-Duo"
            for display in device.get("displays") or [None]:
                if is_duo and display not in DUO_SIZES:
                    raise SystemExit(f"Duo needs an explicit supported display: {device}")
                label = device["name"] + (f" · дисплей {display}" if display else "")
                devices[label] = ("iPhone-Duo" if is_duo else device["family"], display)
        matrix = {(family, display, language, scene) for family, display in devices.values()
                  for language in config["languages"] for scene in config["scenes"]}
        expected.update((family, display, language, scene) for family, display in devices.values()
                        for language in ("en-US", "ru-RU") for scene in SCENES)
        actual = set()
        for artifact in manifest["artifacts"]:
            family, display = devices.get(artifact["device"], (None, None))
            name = artifact["name"]
            # xcresulttool adds an occurrence/UUID suffix to macOS attachment names.
            scene = next((item for item in SCENES if name == item or
                          (family == "macOS" and re.fullmatch(re.escape(item) + r"_\d+_[0-9A-Fa-f-]+\.png", name))), None)
            if scene is None or family not in (*ACCEPTED, "iPhone-Duo") or artifact.get("display") != display:
                raise SystemExit(f"Unexpected artifact: {artifact}")
            language = artifact["language"]
            identity = (family, display, language, scene)
            if identity in identities:
                raise SystemExit(f"Duplicate artifact: {identity}")
            source = pathlib.Path(artifact["filePath"])
            width, height = png_info(source)
            sizes = DUO_SIZES[display] if family == "iPhone-Duo" else ACCEPTED[family]
            warning = artifact.get("validation")
            # FramePilot's generic iPhone size list predates Duo; only its exact
            # known size warning is allowed after independent display validation.
            known_duo_warning = (family == "iPhone-Duo" and warning ==
                                 f"Размер {width} × {height} не входит в основной набор App Store. Проверьте категорию перед загрузкой.")
            if (width, height) not in sizes or (warning and not known_duo_warning):
                raise SystemExit(f"Invalid store dimensions/validation: {source}: {width}×{height}")
            folder = DEST / family / display if display else DEST / family
            target = folder / language / screenshot_name(scene)
            staged.append((source, target, width, height, str(run)))
            identities.add(identity)
            actual.add(identity)
        if actual != matrix:
            raise SystemExit(f"Incomplete capture matrix in {run}: missing {matrix - actual}")
    if not expected or identities != expected:
        raise SystemExit(f"Provide all scenes and languages together. Missing {expected - identities}")
    # Check all content before copying anything, including launch frames which
    # show Duo's status area but no game. This complements manual visual review.
    subprocess.run(["xcrun", "swift", str(ROOT / "Scripts/verify-screenshot-content.swift"),
                    *(str(source) for source, *_ in staged)], check=True)
    for source, target, width, height, run in staged:
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, target)
        print(f"{target.relative_to(ROOT)}: {width}×{height}")
    print(f"Exported {len(staged)} screenshots. Inspect them visually before submission.")


if __name__ == "__main__":
    main()
