#!/usr/bin/env python3
"""
Add custom navigation menu to FORD generated documentation.
This script injects a documentation menu into the generated HTML files.
"""

import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from page_sections import page_path  # noqa: E402

VERSION_SWITCH_JS = r"""
<script>
/* Version menu: clicking on "Lumen <version>" (top left) lists the releases found in <root>/versions.json
   (written by update_versions.py). Choosing one opens the same page in that release, or its main page if the page
   does not exist there. An old release also shows a banner pointing to the latest one.
   Silently does nothing more if versions.json is not reachable (e.g. pages opened from the file system). */
(function () {
  var box = document.getElementById('ford-version-switch');
  if (!box || !window.fetch) return;
  var menu = box.querySelector('.dropdown-menu');
  var current = box.dataset.version, root = new URL(box.dataset.root, location.href);
  var general = box.dataset.site === 'general';   // general pages: valid for all the releases
  function go(v) {
    if (general) { location.href = new URL(v + '/index.html', root); return; }
    var here = location.pathname.slice(root.pathname.length + current.length + 1);
    var target = new URL(v + '/' + here, root), fallback = new URL(v + '/index.html', root);
    fetch(target, {method: 'HEAD'}).then(function (r) { location.href = r.ok ? target : fallback; })
                                   .catch(function () { location.href = fallback; });
  }
  fetch(new URL('versions.json', root)).then(function (r) { return r.json(); }).then(function (db) {
    var hr = document.createElement('li');
    hr.innerHTML = '<hr class="dropdown-divider">';
    menu.appendChild(hr);
    db.versions.forEach(function (v) {
      var li = document.createElement('li'), a = document.createElement('a');
      a.className = 'dropdown-item' + (!general && v === current ? ' active' : '');
      a.href = '#';
      a.textContent = 'Lumen ' + v + (v === db.latest ? ' (latest)' : '');
      a.onclick = function (e) { e.preventDefault(); if (general || v !== current) go(v); };
      li.appendChild(a); menu.appendChild(li);
    });
    if (!general && db.latest && current !== db.latest && /^[0-9]/.test(current)) {
      var b = document.createElement('div');
      b.style.cssText = 'background:#FEF3C7;color:#92400E;border:1px solid #F59E0B;padding:8px 12px;margin:0 0 12px 0;text-align:center;';
      b.innerHTML = 'You are reading the documentation of Lumen ' + current + '. The latest release is ' +
                    '<a href="' + new URL(db.latest + '/index.html', root) + '">Lumen ' + db.latest + '</a>.';
      document.body.insertBefore(b, document.body.firstChild);
    }
  }).catch(function () {});
})();
</script>
"""

def get_nav_menu_html(depth, version, site="release"):
    """Get navigation menu HTML with correct relative paths based on file depth."""
    # Calculate relative path prefix based on depth
    if depth == 0:
        prefix = ""
    else:
        prefix = "../" * depth
    
    # prefixes of the general pages, of the release pages and of the release site (lists/, ...)
    if site == "release":
        gen = f"{prefix}../general/page/"
        rel = f"{prefix}page/"
        site_rel = prefix
    else:
        gen = f"{prefix}page/"
        rel = f"{prefix}../{version}/page/"
        site_rel = f"{prefix}../{version}/"
    pp_INPUT_FLAGS = page_path("release", "INPUT_FLAGS")
    pp_IO_System_Architecture = page_path("release", "IO_System_Architecture")
    pp_YAMBO_ALLOC_DOCUMENTATION = page_path("release", "YAMBO_ALLOC_DOCUMENTATION")
    pp_YAMBO_PAPER_2019_THEORY = page_path("general", "YAMBO_PAPER_2019_THEORY")
    pp_YAMBO_RT_NEGF_QUICK_REFERENCE = page_path("release", "YAMBO_RT_NEGF_QUICK_REFERENCE")
    pp_YAMBO_RT_THEORY_DOCUMENTATION = page_path("general", "YAMBO_RT_THEORY_DOCUMENTATION")
    pp_YAMBO_THEORY_DOCUMENTATION = page_path("general", "YAMBO_THEORY_DOCUMENTATION")
    pp_YPP_RT_DOCUMENTATION = page_path("release", "YPP_RT_DOCUMENTATION")
    nav_menu = f'''
<!-- Documentation Navigation Menu -->
<div class="ford-doc-nav" style="background-color: #F9FAFB; border-top: 2px solid #D1D5DB; padding: 12px 20px; margin-top: 20px;">
  <div style="max-width: 1200px; margin: 0 auto;">
    <div style="display: flex; flex-wrap: wrap; gap: 20px; font-size: 14px;">
      <div>
        <strong style="color: #1F2937;">📚 General documentation</strong>
        <ul style="list-style: none; padding: 8px 0 0 0; margin: 0;">
          <li><a href="{gen}index.html" style="color: #3B82F6;">Overview</a></li>
          <li><a href="{gen}{pp_YAMBO_THEORY_DOCUMENTATION}" style="color: #3B82F6;">Theory Guide</a></li>
          <li><a href="{gen}{pp_YAMBO_PAPER_2019_THEORY}" style="color: #3B82F6;">Yambo 2019 Paper</a></li>
        </ul>
      </div>
      <div>
        <strong style="color: #1F2937;">🛠️ Release documentation</strong>
        <ul style="list-style: none; padding: 8px 0 0 0; margin: 0;">
          <li><a href="{rel}index.html" style="color: #3B82F6;">Overview</a></li>
          <li><a href="{rel}{pp_INPUT_FLAGS}" style="color: #3B82F6;">Input Flags</a></li>
          <li><a href="{rel}{pp_IO_System_Architecture}" style="color: #3B82F6;">I/O System</a></li>
          <li><a href="{rel}{pp_YAMBO_ALLOC_DOCUMENTATION}" style="color: #3B82F6;">Memory Mgmt</a></li>
        </ul>
      </div>
      <div>
        <strong style="color: #1F2937;">⏱️ Real-Time</strong>
        <ul style="list-style: none; padding: 8px 0 0 0; margin: 0;">
          <li><a href="{gen}{pp_YAMBO_RT_THEORY_DOCUMENTATION}" style="color: #3B82F6;">RT Theory</a></li>
          <li><a href="{rel}{pp_YAMBO_RT_NEGF_QUICK_REFERENCE}" style="color: #3B82F6;">RT Reference</a></li>
          <li><a href="{rel}{pp_YPP_RT_DOCUMENTATION}" style="color: #3B82F6;">YPP Tool</a></li>
        </ul>
      </div>
      <div>
        <strong style="color: #1F2937;">🔗 Code API</strong>
        <ul style="list-style: none; padding: 8px 0 0 0; margin: 0;">
          <li><a href="{site_rel}lists/modules.html" style="color: #3B82F6;">Modules</a></li>
          <li><a href="{site_rel}lists/procedures.html" style="color: #3B82F6;">Procedures</a></li>
          <li><a href="{site_rel}lists/files.html" style="color: #3B82F6;">Source Files</a></li>
          <li><a href="{site_rel}lists/types.html" style="color: #3B82F6;">Types</a></li>
        </ul>
      </div>
    </div>
  </div>
</div>
{VERSION_SWITCH_JS}
'''
    return nav_menu

NAVBAR_ITEM = re.compile(r'<li class="nav-item"><a class="nav-link" href="([^"]*)index\.html">[^<]*</a></li>')
# entries of the code lists (source files, modules, ...) in the navbar and the code panel of the main page
# code lists of the release site, linked in the navbar of the general site
CODE_LISTS = [("files", "Source Files"), ("modules", "Modules"), ("procedures", "Procedures"),
              ("types", "Derived Types"), ("programs", "Programs")]
NAVBAR_TABS_END = re.compile(r'(?=\s*</ul>\s*<div class="d-flex)')
CODE_NAV_ITEM = re.compile(r'<li class="nav-item">\s*<a class="nav-link" href="[^"]*(?:lists|sourcefile)/[^"]*">[^<]*</a>\s*</li>\s*')
CODE_PANEL = re.compile(r'<div class="row">\s*<hr>.*?(?=\s*<hr>\s*</div> <!-- /container -->)', re.S)
NAVBAR_BRAND = re.compile(r'<a class="navbar-brand" href="([^"]*)">Lumen <small>([^<]*)</small></a>')


def patch_navbar(content, version, depth, site="release"):
    """Navbar: "Documentation" (general) and "Release" tabs, and the version menu on "Lumen <version>"."""
    if 'ford-version-switch' in content:
        return content
    root = '../' * (depth + 1)

    def tabs(m):
        base = m.group(1)   # relative path of the page/ folder
        if site == "release":
            doc_link, rel_link = f"{root}general/page/index.html", f"{base}index.html"
        else:
            doc_link, rel_link = f"{base}index.html", f"{root}{version}/page/index.html"
        return (
            f'<li class="nav-item"><a class="nav-link" href="{doc_link}">Documentation</a></li>'
            f'<li class="nav-item"><a class="nav-link" href="{rel_link}">Release</a></li>'
        )

    def brand(m):
        home, ver = m.group(1), m.group(2)
        label = f"Lumen <small>{ver}</small>" if site == "release" else "Lumen <small>general</small>"
        return (
            f'<div class="dropdown" id="ford-version-switch" data-version="{version}" data-root="{root}" data-site="{site}">'
            f'<a class="navbar-brand dropdown-toggle" href="{home}" role="button" data-bs-toggle="dropdown" '
            f'aria-expanded="false" title="Switch the version of the documentation">{label}</a>'
            f'<ul class="dropdown-menu"><li><a class="dropdown-item" href="{home}">Main page</a></li></ul></div>'
        )
    if site == "general":      # no source code in the general site
        content = CODE_NAV_ITEM.sub('', content)
        code = ''.join(
            f'<li class="nav-item"><a class="nav-link" href="{root}{version}/lists/{page}.html">{label}</a></li>'
            for page, label in CODE_LISTS)
        content = NAVBAR_TABS_END.sub(lambda m: code, content, count=1)
        content = CODE_PANEL.sub('', content, count=1) if depth == 0 else content
    content = NAVBAR_ITEM.sub(tabs, content, count=1)
    return NAVBAR_BRAND.sub(brand, content, count=1)


def add_menu_to_file(filepath, doc_dir, version, site="release"):
    """Add navigation menu to HTML file."""
    try:
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        # Navbar: general/release split and version selector
        rel_path = os.path.relpath(filepath, doc_dir)
        patched = patch_navbar(content, version, rel_path.count(os.sep), site)
        changed = patched != content
        content = patched

        # Check if menu already exists
        if 'ford-doc-nav' in content:
            if changed:
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(content)
            return changed
        
        # Calculate depth (number of directories from doc_dir to filepath)
        rel_path = os.path.relpath(filepath, doc_dir)
        # Count slashes to determine depth - each slash means we need one level up
        depth = rel_path.count(os.sep)
        
        # Get navigation menu with correct relative paths
        nav_menu = get_nav_menu_html(depth, version, site)
        
        # Find footer or body closing tag
        if '</body>' in content:
            content = content.replace('</body>', nav_menu + '\n</body>')
            with open(filepath, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
    except Exception as e:
        print(f"Error processing {filepath}: {e}")
        return False
    
    return False

def process_directory(doc_dir, version, site="release"):
    """Process all HTML files in documentation directory."""
    count = 0
    for root, dirs, files in os.walk(doc_dir):
        for file in files:
            if file.endswith('.html'):
                filepath = os.path.join(root, file)
                if add_menu_to_file(filepath, doc_dir, version, site):
                    count += 1
    return count

def replace_version_token(doc_dir, version):
    """Replace the @VERSION@ placeholder used in the markdown pages by the documentation version."""
    count = 0
    for root, dirs, files in os.walk(doc_dir):
        for file in files:
            if file.endswith('.html'):
                filepath = os.path.join(root, file)
                with open(filepath, 'r', encoding='utf-8') as f:
                    content = f.read()
                if '@VERSION@' in content:
                    with open(filepath, 'w', encoding='utf-8') as f:
                        f.write(content.replace('@VERSION@', version))
                    count += 1
    return count


if __name__ == '__main__':
    # usage: add_nav_menu.py [<documentation folder> <version> [release|general]]
    site = sys.argv[3] if len(sys.argv) == 4 else "release"
    if len(sys.argv) >= 3:
        doc_path = Path(sys.argv[1])
        version = sys.argv[2]
    else:
        doc_path = Path(__file__).parent.parent / 'ford_output'
        version = 'dev'

    if not doc_path.exists():
        print(f"Documentation directory not found: {doc_path}")
        exit(1)

    print(f"Adding navigation menu to {doc_path} (version {version})")
    count = process_directory(str(doc_path), version, site)
    print(f"✓ Updated {count} HTML files with navigation menu")
    count = replace_version_token(str(doc_path), version)
    print(f"✓ Version number set in {count} HTML files")
