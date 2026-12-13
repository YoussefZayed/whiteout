#!/usr/bin/env python3
"""Pack a single-threaded Godot export for an ordinary static site."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED
import gzip
import hashlib
import json
import re
import shutil

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
RAW = ROOT / "build/web"
SITE = ROOT / "build/site"
CHUNK = 16 * 1024**2
LIMIT = 25 * 1024**2


def build():
    html = (RAW / "index.html").read_text()
    config = json.loads(re.search(r"const GODOT_CONFIG = (.*);", html)[1])
    if "const GODOT_THREADS_ENABLED = false" not in html:
        raise ValueError("Export the Web preset with threads disabled")
    config["ensureCrossOriginIsolationHeaders"] = False
    manifest = {}
    if SITE.exists():
        # Refuse to remove unexpected user files from the build output.
        stamp = SITE / ".whiteout-build"
        if not stamp.exists():
            raise FileExistsError(f"Move {SITE} aside before generating a new site")
        shutil.rmtree(SITE)
    SITE.mkdir(parents=True)
    (SITE / ".whiteout-build").touch()
    for path in [*RAW.glob("index*.js"), RAW / "index.icon.png", HERE / "summit.jpg",
                 ROOT / "LICENSE", ROOT / "THIRD_PARTY.txt", *ROOT.glob("art/*-license.txt")]:
        shutil.copyfile(path, SITE / path.name)
    for name in ("index.wasm", "index.pck"):
        parts = []
        manifest[name] = parts
        with (RAW / name).open("rb") as stream:
            while block := stream.read(CHUNK):
                packed = gzip.compress(block, compresslevel=6, mtime=0)
                digest = hashlib.sha256(packed).hexdigest()[:24]
                slug = f"{digest}.bin"
                (SITE / slug).write_bytes(packed)
                # Validate each part before shipping the manifest.
                assert gzip.decompress((SITE / slug).read_bytes()) == block
                parts.append([slug, len(packed), len(block)])
        assert config["fileSizes"][name] == sum(p[2] for p in parts)
    shell = (HERE / "shell.html").read_text()
    shell = shell.replace("/* WHITEOUT_CONFIG */", json.dumps(config))
    shell = shell.replace("/* WHITEOUT_PARTS */", json.dumps(manifest))
    (SITE / "index.html").write_text(shell)
    files = sorted(f for f in SITE.iterdir() if not f.name.startswith("."))
    total = sum(f.stat().st_size for f in files)
    largest = max(f.stat().st_size for f in files)
    if largest > LIMIT or total > 1024**3:
        raise ValueError("Static hosting limit exceeded")
    with ZipFile(ROOT / "build/Whiteout-web.zip", "w") as bundle:
        for f in files:
            # The chunks already contain gzip streams. A second pass can
            # actually expand them on some deflate implementations.
            method = ZIP_STORED if f.suffix in (".bin", ".jpg", ".png") else ZIP_DEFLATED
            bundle.write(f, f.name, compress_type=method)
    print(f"{len(files)} files, {total:,} bytes, largest {largest/1024**2:.2f} MiB")


if __name__ == "__main__":
    build()
