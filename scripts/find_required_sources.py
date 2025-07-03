import re
from pathlib import Path
from collections import deque

# Config
entry_file = Path("interfaces/p2y/p2y.F9090")
source_dirs = [Path("./"),]  # Add other folders if needed
valid_exts = [".f90", ".F9090", ".f"]  # Allowed source extensions

# Collect all Fortran source files
all_sources = [p for d in source_dirs for p in d.rglob("*") if p.suffix in valid_exts]

# Map: module name (lowercase) -> file path
module_to_file = {}
module_regex = re.compile(r"^\s*module\s+(\w+)", re.IGNORECASE)

for file in all_sources:
    try:
        with file.open("r", errors="ignore") as f:
            for line in f:
                match = module_regex.match(line)
                if match:
                    modname = match.group(1).lower()
                    module_to_file[modname] = file
                    break
    except Exception as e:
        print(f"Error reading {file}: {e}")

# Parse USE statements recursively
needed_files = set()
visited_modules = set()
visited_names = {}  # Map lowercase -> original case

queue = deque()

def extract_used_modules(path):
    used = set()
    use_regex = re.compile(r"^\s*use\s+(\w+)", re.IGNORECASE)
    try:
        with path.open("r", errors="ignore") as f:
            for line in f:
                match = use_regex.match(line)
                if match:
                    used.add(match.group(1).lower())
    except Exception as e:
        print(f"Error reading {path}: {e}")
    return used

# Start with entry point
needed_files.add(entry_file.resolve())
queue.extend(extract_used_modules(entry_file))

while queue:
    mod = queue.popleft()
    if mod in visited_modules:
        continue
    visited_modules.add(mod)
    if mod in module_to_file:
        mod_file = module_to_file[mod]
        needed_files.add(mod_file.resolve())
        queue.extend(extract_used_modules(mod_file))
    else:
        print(f"WARNING: Module '{mod}' not found in source tree")

# Print result
print("\n# === Required source files ===")
for mod in sorted(visited_modules):
    print(f'add_needed_source(FORTRAN_SRC {mod})')
for file in sorted(needed_files):
    print(str(file.relative_to(Path.cwd())))

