#!/usr/bin/env python3
"""Compare every file on a deployed static site to the local release."""
import argparse
import hashlib
import re
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import urlsplit, urljoin
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[2]
SITE = ROOT / "build/site"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check(remote, local):
    url = urljoin(remote, local.name if local.name != "index.html" else "")
    expected = digest(local.read_bytes())
    if local.suffix == ".bin":
        assert re.fullmatch(r"[0-9a-f]{24}", local.stem) and expected.startswith(local.stem)
    for attempt in range(3):
        try:
            req = Request(url, headers={"Accept-Encoding": "identity", "Cache-Control": "no-cache"})
            with urlopen(req, timeout=45) as result:
                raw = result.read(local.stat().st_size + 1)
                if digest(raw) != expected:
                    raise ValueError(f"{url} does not match this release")
                mime = result.headers.get_content_type()
                if local.suffix == ".js" and "javascript" not in mime:
                    raise ValueError(f"{url} returned {mime}")
                if local.suffix == ".html" and mime != "text/html":
                    raise ValueError(f"{url} returned {mime}")
            print(f"OK  {local.name}  {len(raw):,} bytes", flush=True)
            return len(raw)
        except (ValueError, OSError):
            if attempt == 2:
                raise
            time.sleep(2 ** attempt)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    args = parser.parse_args()
    remote = args.url.rstrip("/") + "/"
    if urlsplit(remote).scheme not in ["https", "http"]:
        parser.error("Use a full URL including https://")
    if not (SITE / ".whiteout-build").exists():
        parser.error("Run tools/web/build.py first")
    files = [f for f in sorted(SITE.iterdir()) if f.is_file() and not f.name.startswith(".")]
    with ThreadPoolExecutor(max_workers=5) as pool:
        total = sum(pool.map(lambda path: check(remote, path), files))
    print(f"{len(files)} files, {total:,} bytes verified at {remote}")


if __name__ == "__main__":
    main()
