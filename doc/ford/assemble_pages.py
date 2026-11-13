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
Pages are grouped in the sections of page_sections.py (sub-folders of page/, i.e. sub-menus of the left menu);
the links are relative paths to the final location of the target page, also in the other site
(general pages link to the release documentation of <version>). The bullet lists of links of the index pages
are removed, the left menu gives access to all the pages.
"""
import posixpath
import re
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from page_sections import SECTIONS, page_folder  # noqa: E402

LINK = re.compile(r'(\]\()([^)\s#]*?)((?:#[^)\s]*)?\))')


def strip_lists(text):
    """Remove the markdown bullet lists and the headings of the sections from an index page: the pages are
    reachable from the left menu."""
    out = []
    for line in text.split("\n"):
        if line.startswith("- [") or line.startswith("## "):
            continue
        out.append(line)
    return re.sub(r"\n{3,}", "\n\n", "\n".join(out))


def main(site, version, md_dir, out_dir):
    md_dir, out_dir = Path(md_dir), Path(out_dir)
    sets = {
        "general": sorted((md_dir / "general").glob("*.md")),
        "release": sorted((md_dir / "release").glob("*.md")) + [md_dir / "mainpage.md"],
    }
    if site not in sets:
        sys.exit(__doc__)
    names = {s: {p.stem for p in files} for s, files in sets.items()}

    shutil.rmtree(out_dir, ignore_errors=True)
    out_dir.mkdir(parents=True)

    def location(owner, stem):
        """Folder of a page relative to its page/ folder"""
        return "" if stem in ("index", "mainpage") else page_folder(owner, stem)

    def rewrite_for(src_site, src_folder):
        # path of the page folder from the site root: page/<folder>
        here = posixpath.join("page", src_folder) if src_folder else "page"
        up_to_root = posixpath.relpath(".", here)       # e.g. "../.." for page/theory

        def rewrite(m):
            target = m.group(2)
            if not target.endswith(".html"):
                return m.group(0)
            proc = re.match(r"(\.\./)+proc/(.*)", target)
            if proc:                      # code pages are in the release site only
                base = "" if src_site == "release" else f"../{version}/"
                return m.group(1) + posixpath.normpath(f"{up_to_root}/{base}proc/{proc.group(2)}") + m.group(3)
            parts = target.split("/")
            stem = parts[-1][:-5]
            if "general" in parts[:-1]:
                owner = "general"
            elif "release" in parts[:-1]:
                owner = "release"
            elif len(parts) == 1:
                owner = src_site           # plain link: same folder as the page
                if stem not in names[owner] and stem != "index":
                    return m.group(0)
            else:
                return m.group(0)
            if stem != "index" and stem not in names[owner]:
                return m.group(0)
            dest_folder = location(owner, stem)
            dest = posixpath.join("page", dest_folder, parts[-1])
            if owner != src_site:
                other_root = f"../{version}" if owner == "release" else "../general"
                dest = posixpath.join(other_root, dest)
            new = posixpath.relpath(dest, here)
            return m.group(1) + new + m.group(3)
        return rewrite

    for src in sets[site]:
        folder = location(site, src.stem)
        text = src.read_text(encoding="utf-8")
        text = LINK.sub(rewrite_for(site, folder), text)
        if src.stem == "index":
            text = strip_lists(text)
        dest_dir = out_dir / folder
        dest_dir.mkdir(exist_ok=True)
        (dest_dir / src.name).write_text(text, encoding="utf-8")
    for folder, title, description, _ in SECTIONS[site]:
        (out_dir / folder / "index.md").write_text(f"---\ntitle: {title}\n---\n\n# {title}\n\n{description}\n", encoding="utf-8")
    print(f"{site}: {len(sets[site])} pages in {out_dir}")


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
