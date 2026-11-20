#!/bin/bash
#
# License-Identifier: GPL
#
# Copyright (C) 2026 The Lumen Team
#
# Authors (see AUTHORS file for details): DS
#
#

# Define the list of folders you want to explicitly exclude
# (You can use the full name or partial path matches here)
EXCLUDE_FOLDERS=(
    "lib/math77"
    "lib/slatec"
    "lib/qe_pseudo"
    "abinit2lumen"
    "e2y"
    "pw2lumen"
    "c2y"
    "src/wf_and_fft"
    "src/tools"
    "src/modules"
    "src/parser"
)


# Loop through 1st and 2nd level directories from the current path
for dir in */ */*/; do
    dir="${dir%/}"
    
    # Check exclusion list
    skip_dir=false
    for exclude in "${EXCLUDE_FOLDERS[@]}"; do
        if [[ "$dir" == *"$exclude"* ]]; then
            skip_dir=true
            break
        fi
    done
    [[ "$skip_dir" = true ]] && continue
    
    # Run only if BOTH control files exist in the target subfolder
    if [[ -f "$dir/.objects" && -f "$dir/CMakeLists.txt" ]]; then
        echo "Processing conditional sync for: $dir/"
        
        # Clear scratch pad variables and control flags
        output_blocks=""
        base_objs=""
        has_slk=false
        has_slepc=false
        has_chase=false
        has_gpu=false
        has_qed=false
        
        # Temporary parsing files
        raw_clean="$dir/raw_clean.tmp"
        
        # Step 1: Strip out line continuation backslashes and normalize whitespace
        awk '{gsub(/\\/, ""); print}' "$dir/.objects" | tr -s ' ' > "$raw_clean"
        
        # Step 2: Use an internal loop to process blocks dynamically
        current_var=""
        nested_var=""
        
        while IFS= read -r line || [[ -n "$line" ]]; do
            # Trim leading/trailing spaces
            line=$(echo "$line" | xargs)
            [[ -z "$line" ]] && continue
            
            # Catch condition blocks and scope adjustments
            if [[ "$line" =~ ^ifeq ]]; then
                if [[ "$line" =~ scalapack ]]; then 
                    has_slk=true
                    if [ "$current_var" == "CHASE_objs" ]; then nested_var="CHASE_objs_SCALAPACK"; else current_var="SLK_objs"; fi
                elif [[ "$line" =~ slepc ]]; then has_slepc=true; current_var="SLEPC_objs"
                elif [[ "$line" =~ chase ]]; then has_chase=true; current_var="CHASE_objs"
                elif [[ "$line" =~ _GPU ]]; then has_gpu=true; current_var="GPU_objs"
                elif [[ "$line" =~ qed ]]; then has_qed=true; current_var="QED_objs"
                fi
                continue
            fi
            
            # Reset variables when passing standard Makefile block closings
            if [[ "$line" == "endif" ]]; then
                if [ -n "$nested_var" ]; then
                    nested_var=""
                else
                    current_var=""
                fi
                continue
            fi

            # Identify variable assignments (e.g., SLK_objs =, objs =)
            if [[ "$line" =~ ^([A-Za-z0-9_]+)[[:space:]]*\+?=[[:space:]]*(.*) ]]; then
                var_name="${BASH_REMATCH[1]}"
                inline_remainder="${BASH_REMATCH[2]}"
                
                if [ "$var_name" == "objs" ]; then
                    current_var="objs"
                fi
                line="$inline_remainder"
            fi
            
            # Word-by-word parser
            for word in $line; do
                if [[ "$word" =~ \.o$ && ! "$word" =~ \$\( ]]; then
                    f90="${word%.o}.F90"
                    
                    if [ "$nested_var" == "CHASE_objs_SCALAPACK" ]; then
                        CHASE_objs_nested_list+='        '"$f90"$'\n'
                    elif [ "$current_var" == "SLK_objs" ]; then
                        SLK_objs_list+='    '"$f90"$'\n'
                    elif [ "$current_var" == "SLEPC_objs" ]; then
                        SLEPC_objs_list+='    '"$f90"$'\n'
                    elif [ "$current_var" == "CHASE_objs" ]; then
                        CHASE_objs_list+='    '"$f90"$'\n'
                    elif [ "$current_var" == "GPU_objs" ]; then
                        GPU_objs_list+='    '"$f90"$'\n'
                    elif [ "$current_var" == "QED_objs" ]; then
                        QED_objs_list+='    '"$f90"$'\n'
                    elif [ "$current_var" == "objs" ] || [ -z "$current_var" ]; then
                        base_objs+=$'\n'"  $f90"
                    fi
                fi
            done
        done < "$raw_clean"
        
        # Step 3: Build the visual CMake text syntax block cleanly
        cmake_block=""
        objs_module_variables=""
        
        if [ "$has_slk" = true ] && [ -n "$SLK_objs_list" ]; then
            eval clean_list=\$SLK_objs_list
            cmake_block+="# Conditional objects based on SCALAPACK support
if(WITH_SCALAPACK)
    set(SLK_objects
${clean_list%?}    )
endif()

"
            objs_module_variables+=$'\n'"  \${SLK_objects}"
        fi
        
        if [ "$has_slepc" = true ] && [ -n "$SLEPC_objs_list" ]; then
            eval clean_list=\$SLEPC_objs_list
            cmake_block+="# Conditional objects based on SLEPC support
if(WITH_SLEPC)
    set(SLEPC_objects
${clean_list%?}    )
endif()

"
            objs_module_variables+=$'\n'"  \${SLEPC_objects}"
        fi
        
        if [ "$has_chase" = true ] && { [ -n "$CHASE_objs_list" ] || [ -n "$CHASE_objs_nested_list" ]; }; then
            eval clean_list=\$CHASE_objs_list
            cmake_block+="# Conditional objects based on CHASE support
if(WITH_CHASE)
    set(CHASE_objs
${clean_list%?}"
            if [ -n "$CHASE_objs_nested_list" ]; then
                eval clean_nested=\$CHASE_objs_nested_list
                cmake_block+="
         if(WITH_SCALAPACK)
${clean_nested%?}         endif()"
            fi
            cmake_block+="
    )
endif()

"
            objs_module_variables+=$'\n'"  \${CHASE_objs}"
        fi
        
        if [ "$has_gpu" = true ] && [ -n "$GPU_objs_list" ]; then
            eval clean_list=\$GPU_objs_list
            cmake_block+="# Conditional objects based on GPU and PGI compiler support
if(ENABLE_GPU AND ENABLE_PGI)
    set(GPU_objects
${clean_list%?}    )
endif()

"
            objs_module_variables+=$'\n'"  \${GPU_objects}"
        fi

        if [ "$has_qed" = true ] && [ -n "$QED_objs_list" ]; then
            eval clean_list=\$QED_objs_list
            cmake_block+="# Conditional objects based on QED support
if(WITH_QED)
    set(QED_objects
${clean_list%?}    )
endif()

"
            objs_module_variables+=$'\n'"  \${QED_objects}"
        fi
        
        cmake_block+="set(OBJS_MODULE${base_objs}${objs_module_variables}\n)"

        # Step 4: Ultra-Precise In-Place Replacement Block Engine
        # This targets ONLY the explicit 'set(OBJS_MODULE ...)' pattern zone for substitution.
        tmp_cmake="$dir/CMakeLists.txt.tmp"
        
        export NEW_CMAKE_BLOCK="$cmake_block"
        awk '
            BEGIN { 
                RS="\0"
                new_block=ENVIRON["NEW_CMAKE_BLOCK"]
                gsub(/\\n/, "\n", new_block)
            }
            {
                # Clean out existing conditional block remnants if they exist ahead of the target token
                gsub(/# Conditional objects based on [^\n]+\nif\([^)]+\)\n  *set\([^)]+\)\nendif\(\)\n\n/, "")
                gsub(/# Conditional objects based on [^\n]+\nif\([^)]+\)\n  *set\([^)]+(\n *if\([^)]+\)\n[^)]+\n *endif\(\))?\n *\) *\nendif\(\)\n\n/, "")
                
                # Regex target to match "set(OBJS_MODULE ... )" crossing multiple lines smoothly
                if (match($0, /set\(OBJS_MODULE[^\)]*\)/)) {
                    printf "%s%s%s", substr($0, 1, RSTART-1), new_block, substr($0, RSTART+RLENGTH)
                } else {
                    print $0
                }
            }
        ' "$dir/CMakeLists.txt" > "$tmp_cmake"
        
        # Replace the working configuration file cleanly
        mv "$tmp_cmake" "$dir/CMakeLists.txt"
        
        # Clear localized storage values
        unset SLK_objs_list SLEPC_objs_list CHASE_objs_list CHASE_objs_nested_list GPU_objs_list QED_objs_list
        rm -f "$raw_clean"
    fi
done
echo "All target directories synchronized successfully!"
