import os
import re

def fix_fixed_form_file(filepath, backup=True):
    with open(filepath, 'r') as f:
        lines = f.readlines()

    fixed_lines = []
    for i, line in enumerate(lines):
        stripped = line.lstrip('\n')
        
        if stripped == '':
            fixed_lines.append('\n')
        elif line.lstrip().startswith('#'):
            fixed_lines.append(line)  # Leave preprocessor lines untouched
        elif re.match(r'^\s*&', line):
            # Continuation line — keep leading &, remove trailing &, indent properly
            content = line.strip().lstrip('&').rstrip('& \t\n')
            fixed_lines.append(f"{' ' * 5}&{content}\n")
        else:
            # Regular code line — remove trailing &, indent with 6 spaces
            content = line.strip().rstrip('& \t')
            fixed_lines.append(f"{' ' * 6}{content}\n")

    if backup:
        os.rename(filepath, filepath + '.bak')

    with open(filepath, 'w') as f:
        f.writelines(fixed_lines)

def fix_all_f_files(root_dir):
    for subdir, _, files in os.walk(root_dir):
        for file in files:
            if file.endswith('.F'):
                full_path = os.path.join(subdir, file)
                print(f"Fixing: {full_path}")
                os.rename(full_path, full_path+'90')
                #fix_fixed_form_file(full_path)

# Run this on your project root directory
if __name__ == '__main__':
    import sys
    if len(sys.argv) != 2:
        print("Usage: python fix_fortran_indent.py /path/to/project")
    else:
        fix_all_f_files(sys.argv[1])
