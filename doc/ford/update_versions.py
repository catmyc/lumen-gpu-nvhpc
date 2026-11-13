#!/usr/bin/env python3
"""
Maintain the list of published documentation versions.

Usage: update_versions.py <ford_output_root> <version> [--general-needed]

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


def release_versions(root):
    """Release folders: every sub-folder with the structure of a FORD site (index.html and lists/) but "general"."""
    return [p.name for p in Path(root).iterdir()
            if p.name != "general" and (p / "index.html").is_file() and (p / "lists").is_dir()]


def general_needed(root, version):
    """'yes' if the general documentation has to be (re)generated together with release <version>:
    it does not exist yet, or <version> is the newest numbered release."""
    root = Path(root)
    if not (root / "general" / "index.html").is_file():
        return "yes"
    numbered = [v for v in release_versions(root) + [version] if numeric_key(v)]
    return "yes" if numeric_key(version) and version == max(numbered, key=numeric_key) else "no"


def main(root, version):
    root = Path(root)
    root.mkdir(parents=True, exist_ok=True)
    db = root / "versions.json"
    # every sub-folder with the structure of a FORD site (index.html and lists/) is a published version
    versions = release_versions(root)
    if version not in versions:
        sys.exit(f"{root / version / 'index.html'} not found: generate the documentation first")
    versions = sort_versions(versions)
    numbered = [v for v in versions if numeric_key(v)]
    latest = numbered[0] if numbered else (versions[0] if versions else version)
    db.write_text(json.dumps({"latest": latest, "versions": versions}, indent=2) + "\n")

    general = ('  <p><a href="general/page/index.html">General documentation</a> '
               '(theory and methods, valid for all releases)</p>\n'
               if (root / "general" / "index.html").is_file() else "")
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
{general}  <h2>Release documentation</h2>
  <ul>
{items}
  </ul>
</body>
</html>
""")
    print(f"versions: {', '.join(versions)}  (latest: {latest})")


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[3] == "--general-needed":
        print(general_needed(sys.argv[1], sys.argv[2]))
        sys.exit(0)
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
