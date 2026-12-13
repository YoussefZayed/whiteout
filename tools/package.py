#!/usr/bin/env python3
"""Package and verify the embedded Godot desktop exports in build/."""
import argparse
import hashlib
import shutil
import stat
import tempfile
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
COMMON = {
    "README.md": "docs/controls.md",
    "LICENSE": "LICENSE",
    "THIRD_PARTY.txt": "THIRD_PARTY.txt",
    "cinzel-license.txt": "art/cinzel-license.txt",
    "montserrat-license.txt": "art/montserrat-license.txt",
    "mark.svg": "art/mark.svg",
}
EXPORTS = {
    "linux": {"Whiteout": "tools/desktop/Whiteout", "Whiteout.x86_64": "build/Whiteout"},
    "windows": {"Whiteout.exe": "build/Whiteout.exe"},
}


def digest(file):
    h = hashlib.sha256()
    while block := file.read(1024 * 1024):
        h.update(block)
    return h.hexdigest()


def package(platform):
    out = BUILD / f"Whiteout-{platform}-x86_64.zip"
    sources = EXPORTS[platform] | COMMON
    with tempfile.TemporaryDirectory(dir=BUILD) as workspace:
        temp = Path(workspace) / out.name
        with ZipFile(temp, "w") as archive:
            for name, path in sources.items():
                src = ROOT / path
                if not src.is_file() or not src.stat().st_size:
                    raise FileNotFoundError(src)
                entry = ZipInfo(f"Whiteout/{name}")
                entry.create_system = 3  # Preserve Unix execute bits across build hosts.
                mode = 0o755 if name in EXPORTS[platform] else 0o644
                entry.external_attr = (stat.S_IFREG | mode) << 16
                entry.compress_type = ZIP_DEFLATED
                with src.open("rb") as inp, archive.open(entry, "w") as dest:
                    shutil.copyfileobj(inp, dest, 1024 * 1024)
        with ZipFile(temp) as archive:
            if archive.namelist() != [f"Whiteout/{name}" for name in sources]:
                raise ValueError(f"Unexpected files in {out}")
            for name, path in sources.items():
                member = archive.getinfo(f"Whiteout/{name}")
                if name in EXPORTS[platform] and not (member.external_attr >> 16) & 0o111:
                    raise ValueError(f"Missing executable permissions on {name}")
                with archive.open(member) as copy, (ROOT / path).open("rb") as original:
                    if digest(copy) != digest(original):
                        raise ValueError(f"Content mismatch for {name}")
        temp.replace(out)
    print(f"{out.name}   {out.stat().st_size:,} bytes verified")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("platform", choices=["all", *EXPORTS], nargs="?", default="all")
    choice = parser.parse_args().platform
    for target in EXPORTS if choice == "all" else [choice]:
        package(target)
