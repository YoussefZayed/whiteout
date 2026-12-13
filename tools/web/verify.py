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


def check(remote, local, attempts=3):
    url = urljoin(remote, local.name if local.name != "index.html" else "")
    expected = digest(local.read_bytes())
    if local.suffix == ".bin":
        assert re.fullmatch(r"[0-9a-f]{24}", local.stem) and expected.startswith(local.stem)
    for attempt in range(attempts):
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
        except (ValueError, OSError) as exc:
            if attempt + 1 == attempts:
                raise RuntimeError(f"Could not verify {url}: {exc}") from exc
            delay = min(2 ** attempt, 8)
            print(f"Retrying {local.name} in {delay}s ({exc})", flush=True)
            time.sleep(delay)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--rollout", action="store_true",
                        help="Allow the new index about a minute to reach the edge")
    args = parser.parse_args()
    remote = args.url.rstrip("/") + "/"
    if urlsplit(remote).scheme not in ["https", "http"]:
        parser.error("Use a full URL including https://")
    if not (SITE / ".whiteout-build").exists():
        parser.error("Run tools/web/build.py first")
    files = [f for f in sorted(SITE.iterdir()) if f.is_file() and not f.name.startswith(".")]
    # A successful deploy can briefly serve the previous manifest. Wait for
    # the matching index before fetching any content-addressed chunks.
    index = SITE / "index.html"
    files.remove(index)
    attempts = 10 if args.rollout else 3
    total = check(remote, index, attempts)
    # The shell and large files can arrive at the edge at different times.
    with ThreadPoolExecutor(max_workers=5) as pool:
        total += sum(pool.map(lambda path: check(remote, path, attempts), files))
    print(f"{1 + len(files)} files, {total:,} bytes verified at {remote}")


if __name__ == "__main__":
    main()
