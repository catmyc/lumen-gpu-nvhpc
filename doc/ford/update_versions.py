#!/usr/bin/env python3
"""
Maintain the list of published documentation versions.

Usage: update_versions.py <ford_output_root> <version>

The documentation of every release is generated in its own folder
<ford_output_root>/<version>/ . This script

  * lists the version folders found in <ford_output_root> in <ford_output_root>/versions.json,
  * rewrites the landing page <ford_output_root>/index.html, which redirects to
    the newest numbered release ("latest") and lists all the available versions.

Versions that are not numeric (e.g. "dev") are listed but never selected as latest.
"""
import html
import json
import re
import sys
from pathlib import Path


def numeric_key(version):
    """Sort key of a numeric version like 2.10.1, None if the version is not numeric."""
    if re.fullmatch(r"\d+(\.\d+)*", version):
        return tuple(int(x) for x in version.split("."))
    return None


def sort_versions(versions):
    numbered = sorted((v for v in versions if numeric_key(v)), key=numeric_key, reverse=True)
    others = sorted(v for v in versions if not numeric_key(v))
    return numbered + others


def main(root, version):
    root = Path(root)
    root.mkdir(parents=True, exist_ok=True)
    db = root / "versions.json"
    # every sub-folder with the structure of a FORD site (index.html and lists/) is a published version
    versions = [p.name for p in root.iterdir() if (p / "index.html").is_file() and (p / "lists").is_dir()]
    if version not in versions:
        sys.exit(f"{root / version / 'index.html'} not found: generate the documentation first")
    versions = sort_versions(versions)
    numbered = [v for v in versions if numeric_key(v)]
    latest = numbered[0] if numbered else (versions[0] if versions else version)
    db.write_text(json.dumps({"latest": latest, "versions": versions}, indent=2) + "\n")

    items = "\n".join(
        f'      <li><a href="{html.escape(v)}/index.html">Lumen {html.escape(v)}</a>'
        f'{" (latest)" if v == latest else ""}</li>'
        for v in versions
    )
    (root / "index.html").write_text(f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta http-equiv="refresh" content="0; url={html.escape(latest)}/index.html">
  <title>Lumen documentation</title>
  <style>
    body {{ font-family: sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }}
  </style>
</head>
<body>
  <h1>Lumen documentation</h1>
  <p>Redirecting to the documentation of the latest release,
     <a href="{html.escape(latest)}/index.html">Lumen {html.escape(latest)}</a>.</p>
  <h2>Available versions</h2>
  <ul>
{items}
  </ul>
</body>
</html>
""")
    print(f"versions: {', '.join(versions)}  (latest: {latest})")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
