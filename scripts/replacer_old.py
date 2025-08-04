#!/usr/bin/env python3 
import sys
from pathlib import Path
import re

def fixed_form_newline_replace(text):
    lines = []
    for line in text.splitlines():
        # Split by NEWLINE and add continuation marks
        parts = line.split('NEWLINE')
        for i, part in enumerate(parts):
            if i == 0:
                lines.append(part.rstrip())
            else:
                # Continuation line: column 6 gets a space or char (use space for compatibility)
                # Line starts at col 7 (6 spaces, then actual code)
                lines.append('     ' + part.strip())
    return "\n".join(lines)

def process_file(file):
    content = Path(file).read_text()

    # Replace macro QUOTES spacing with real quotes
    content = re.sub(r'QUOTES\s+', '"', content)
    content = re.sub(r'\s+QUOTES', '"', content)

    # Normalize .not. expressions
    content = re.sub(r'\.\s*not\s*\.', '.not.', content)

    # Handle NEWLINE → actual newline with continuation for fixed form
    content = fixed_form_newline_replace(content)

    return content

def main(files):
    for file in files:
        infile = Path(file)
        outfile = infile.parent / (infile.with_suffix('.f90'))

        print(f"Processing {infile} → {outfile}")
        new_content = process_file(infile)
        outfile.write_text(new_content)

if __name__ == "__main__":
    main(sys.argv[1:])
