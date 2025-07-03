import re
from collections import defaultdict
from pathlib import Path
import os
def parse_object_file(filename):
    with open(filename, "r") as f:
        lines = f.readlines()

    condition_stack = []
    objects_by_condition = defaultdict(list)
    current_objects = {}

    def normalize_condition(cond):
        cond = cond.replace("defined ", "")
        cond = cond.replace("!defined", "not ")
        cond = cond.replace("defined", "")
        cond = cond.replace("&&", "and")
        cond = cond.replace("||", "or")
        return cond.strip()

    current_condition = "always"
    current_var = None
    collecting_assignment = False
    assignment_tokens = []

    for i, line in enumerate(lines):
        line = line.strip()
        if not line:
            continue

        # Handle #if / #endif
        if line.startswith("#if"):
            raw_condition = line[3:].strip()
            current_condition = normalize_condition(raw_condition)
            condition_stack.append(current_condition)
            continue

        if line.startswith("#endif"):
            if condition_stack:
                condition_stack.pop()
            current_condition = condition_stack[-1] if condition_stack else "always"
            continue


        # If currently collecting a multi-line assignment
        if collecting_assignment:
            # Append tokens from this line, removing trailing \
            line_tokens = line.replace("\\", "").split()
            assignment_tokens.extend(line_tokens)
            if not line.endswith("\\"):
                # assignment finished
                current_objects[current_var] = assignment_tokens
                collecting_assignment = False
                assignment_tokens = []
                objects_by_condition[current_condition].extend([o for o in current_objects[current_var] if o])
                current_var = None
                

        # Match new variable assignment
        m = re.match(r"(\w+)\s*=\s*(.*)", line)
        if m:
            current_var, value = m.groups()
            tokens = value.replace("\\", "").split()
            assignment_tokens = tokens
            if line.endswith("\\"):
                collecting_assignment = True
            else:
                current_objects[current_var] = tokens
                collecting_assignment = False
                objects_by_condition[current_condition].extend([o for o in current_objects[current_var] if o])                
                current_var = None

        # Now handle `objs = ...` line (including multiline)
        if line.startswith("objs"):
            # Collect full multi-line value starting from this line
            full_line = line
            idx = i
            while full_line.endswith("\\"):
                idx += 1
                next_line = lines[idx].strip()
                full_line = full_line[:-1] + " " + next_line
            
            m = re.match(r"(\w+)\s*=\s*(.*)", full_line)
            if m:
                current_var, value = m.groups()
                tokens = value.replace("\\", "").split()
                assignment_tokens = tokens
                if line.endswith("\\"):
                    collecting_assignment = True
                    current_objects[current_var] = tokens
                    objects_by_condition['objs'].extend([o for o in current_objects[current_var] if o])                
                    current_var = None

                else:
                    current_objects[current_var] = tokens
                    collecting_assignment = False
                    objects_by_condition[current_condition].extend([o for o in current_objects[current_var] if o])                
                    current_var = None

            # Replace $(VAR) with actual tokens
            obj_line = re.sub(r"\$\((\w+)\)", lambda m: " ".join(current_objects.get(m.group(1), [])), full_line)
            objs = re.split(r"=|\s+", obj_line.strip())[1:]
            # Add to objects_by_condition
            objects_by_condition[current_condition].extend([o for o in objs if o])


    return dict(objects_by_condition)

#ypp, src,interfaces,lib,driver
root_dir = 'interfaces/'
for subdir, _, files in os.walk(root_dir):
    for file in files:
        if file.endswith('.objects'):
            root = f'{subdir}'
            parsed = parse_object_file(f'{root}/.objects')
            for cond, fs in parsed.items():
                if cond.__contains__('objs'):
                    for f in fs:
                        print(root+'/'+f.removesuffix('.o')+'.F9090')