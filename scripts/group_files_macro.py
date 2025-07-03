import sys
from pathlib import Path

def group_files_by_macro(folder_path, macro, extensions=(".F9090")):
    macro_files = []
    rest = []

    folder = Path(folder_path)
    if not folder.is_dir():
        print(f"Error: {folder} is not a directory.")
        return macro_files, rest

    for infile in folder.rglob("*"):
        if infile.is_file() and infile.suffix in extensions:
            try:
                with infile.open("r", encoding="utf-8", errors="ignore") as fd:
                    content = fd.read()
                    if f"#if defined {macro}" in content or f"#ifdef {macro}" in content:
                        macro_files.append(str(infile))
                    else:
                        rest.append(str(infile))
            except Exception as e:
                print(f"Warning: Could not read file {infile}: {e}")

    return macro_files, rest

def main(args):
    if len(args) != 1:
        print("Usage: python macro_filter.py <source_folder>")
        sys.exit(1)

    folder_path = args[0]
    macro_files, rest = group_files_by_macro(folder_path, '_SLEPC')

    print("\nFiles containing _SLEPC:")
    for f in macro_files:
        print(f)

    # print("\nOther files:")
    # for f in rest:
    #     print(f)

if __name__ == "__main__":
    main(sys.argv[1:])
