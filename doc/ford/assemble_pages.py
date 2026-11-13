#!/usr/bin/env python3
"""
Prepare the markdown page folder of one FORD build.

Usage: assemble_pages.py <release|general> <version> <markdown_dir> <out_dir>

The documentation is made of two FORD sites:
  * general : version independent pages  (markdown_dir/general/*.md)  -> <ford_output>/general/
  * release : pages of one release       (markdown_dir/release/*.md + mainpage.md) -> <ford_output>/<version>/
In the markdown sources the pages are written in the folders general/ and release/, and refer to each other
with relative links. Here the pages of the requested site are copied (flat) to out_dir and the links are
rewritten to the final location of the target page:
   same site   : X.html
   other site  : ../../general/page/X.html  (from a release page)
                 ../../<version>/page/X.html (from a general page)
The general pages link to the release documentation of <version>.
"""
import re
import shutil
import sys
from pathlib import Path

LINK = re.compile(r'(\]\()([^)\s#]*?)((?:#[^)\s]*)?\))')


def main(site, version, md_dir, out_dir):
    md_dir, out_dir = Path(md_dir), Path(out_dir)
    sets = {
        "general": sorted((md_dir / "general").glob("*.md")),
        "release": sorted((md_dir / "release").glob("*.md")) + [md_dir / "mainpage.md"],
    }
    if site not in sets:
        sys.exit(__doc__)
    other = "release" if site == "general" else "general"
    names = {s: {p.stem for p in files} for s, files in sets.items()}
    cross_root = f"../../{version}" if site == "general" else "../../general"

    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True)

    def rewrite(m):
        target = m.group(2)
        if not target.endswith(".html"):
            return m.group(0)
        proc = re.match(r"(\.\./)+proc/(.*)", target)
        if proc:                      # code pages are in the release site only
            new = f"../proc/{proc.group(2)}" if site == "release" else f"{cross_root}/proc/{proc.group(2)}"
            return m.group(1) + new + m.group(3)
        parts = target.split("/")
        stem = parts[-1][:-5]
        if "general" in parts[:-1]:
            owner = "general"
        elif "release" in parts[:-1]:
            owner = "release"
        elif len(parts) == 1:
            owner = site               # plain link: same folder as the page
        else:
            return m.group(0)
        if owner == site:
            new = parts[-1]
        else:
            new = f"{cross_root}/page/{parts[-1]}"
        return m.group(1) + new + m.group(3)

    for src in sets[site]:
        text = LINK.sub(rewrite, src.read_text(encoding="utf-8"))
        (out_dir / src.name).write_text(text, encoding="utf-8")
    print(f"{site}: {len(sets[site])} pages in {out_dir}")


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
