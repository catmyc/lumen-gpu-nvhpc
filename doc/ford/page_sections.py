"""
Organisation of the markdown pages (doc/markdown/general and doc/markdown/release) in the sections of the
left menu of the documentation: SECTIONS[site] = [(folder, menu title, description, [page names])].
Pages of a site that are not listed here stay at the top level of the menu.
Used by assemble_pages.py (page folders of the FORD builds) and add_nav_menu.py (links in the footer menu).
"""

SECTIONS = {
    "general": [
        ("theory", "Theory and methods",
         "Theory of the many-body methods implemented in Lumen: GW, BSE, basis sets, symmetries and the main formulas.",
         ["YAMBO_PAPER_2019_THEORY", "YAMBO_THEORY_DOCUMENTATION", "YAMBO_THEORY_VISUAL_GUIDE",
          "YAMBO_THEORY_CODE_EXAMPLES", "YAMBO_FORMULAS_QUICK_REFERENCE", "EXCPH_THEORY"]),
        ("realtime", "Real-time theory",
         "Theory of the real-time propagation: non-equilibrium Green's functions, screening and observables.",
         ["YAMBO_RT_THEORY_DOCUMENTATION", "YAMBO_RT_VISUAL_GUIDE", "YAMBO_RT_NEGF_THEORY",
          "YAMBO_RT_SCREENING_THEORY", "RT_OBSERVABLES_THEORY", "TWO_TIME_GREEN_FUNCTION_RECONSTRUCTION",
          "TWO_TIME_RECONSTRUCTION_SUMMARY"]),
    ],
    "release": [
        ("io", "Input and I/O",
         "Input variables, I/O system and database formats of this release.",
         ["INPUT_FLAGS", "IO_System_Architecture", "IO_System_Flowchart", "IO_Quick_Reference",
          "DATABASE_IO_DIPOLES", "DATABASE_IO_ELPH"]),
        ("memory", "Memory and code structure",
         "Memory allocation system and structure of the code.",
         ["YAMBO_ALLOC_ARCHITECTURE", "YAMBO_ALLOC_DOCUMENTATION", "YAMBO_ALLOC_EXAMPLES",
          "YAMBO_ALLOC_QUICK_REFERENCE", "YAMBO_CODE_FLOW_ARCHITECTURE"]),
        ("realtime", "Real-time and exciton-phonon implementation",
         "Implementation of the real-time, screening and exciton-phonon modules, and the YPP post-processing.",
         ["YAMBO_RT_NEGF_IMPLEMENTATION", "YAMBO_RT_NEGF_QUICK_REFERENCE", "YAMBO_RT_SCREENING_IMPLEMENTATION",
          "KADANOFF_BAYM_IMPLEMENTATION", "EXCPH_IMPLEMENTATION", "YPP_RT_DOCUMENTATION", "YPP_RT_FLOWCHARTS"]),
    ],
}


def page_folder(site, name):
    """Folder (relative to page/) of the page <name> of <site>: '' for the top level."""
    for folder, _, _, pages in SECTIONS[site]:
        if name in pages:
            return folder
    return ""


def page_path(site, name):
    """Path of the page <name>.html relative to the page/ folder of its site."""
    folder = page_folder(site, name)
    return f"{folder}/{name}.html" if folder else f"{name}.html"
