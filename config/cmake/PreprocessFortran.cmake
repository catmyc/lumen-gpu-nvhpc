
#=== Conditioanal flags program entry ===
# Sanity check : FFT
if(WITH_FFTQE AND WITH_FFTW)
  message(FATAL_ERROR "Cannot enable both FFTQE and FFTW simultaneously.")
endif()

if(NOT WITH_FFTQE AND NOT WITH_FFTW)
  message(FATAL_ERROR "You must enable either FFTQE or FFTW.")
endif()

if(WITH_FFTW)
  string(APPEND CMAKE_Fortran_FLAGS " -D_FFTW")
endif()

# if(WITH_OPENMP)
#   string(APPEND CMAKE_Fortran_FLAGS " -D_OPENMP")
# endif()

if(WITH_FFTQE)
  string(APPEND CMAKE_Fortran_FLAGS " -D_FFTQE")
endif()
message(STATUS "Final Fortran flags: '${CMAKE_Fortran_FLAGS}' ")
if(WITH_DOUBLE_PRECISION)
  string(APPEND CMAKE_Fortran_FLAGS " -D_DOUBLE")
endif()

set(tmp_Fortran_FLAGS
  ${CMAKE_Fortran_FLAGS}
)

separate_arguments(tmp_Fortran_FLAGS_LIST UNIX_COMMAND "${CMAKE_Fortran_FLAGS}")
#message(STATUS "tmp_Fortran_FLAGS_LIST = [${tmp_Fortran_FLAGS_LIST}]")

function(preprocess_fortran output_var)
  set(result_files "")
  set(PP_INCLUDE_FLAGS "")
  foreach(inc_dir IN LISTS YAMBO_INCLUDE_DIRS)
    list(APPEND PP_INCLUDE_FLAGS -I${inc_dir})
  endforeach()

  foreach(src ${ARGN})
    # Ensure full path to source file
    get_filename_component(src_abs ${src} ABSOLUTE)
    get_filename_component(src_name ${src} NAME_WE)
    get_filename_component(src_path ${src} PATH)
    #string(REPLACE "/" "_" src_path_underscored "${src_path}")

    set(intermediate_file "${CMAKE_BINARY_DIR}/${src_name}.Fpp")
    set(out_file          "${CMAKE_BINARY_DIR}/${src_name}.f90")

    add_custom_command(
      OUTPUT ${intermediate_file}
      COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}
      COMMAND ${CMAKE_Fortran_COMPILER} ${tmp_Fortran_FLAGS_LIST} -cpp -E -P ${PP_INCLUDE_FLAGS} ${src_abs} -o ${intermediate_file}
      DEPENDS ${src}
      COMMENT "Preprocessing Fortran macros for ${src_abs} -> ${intermediate_file}"
    )

    add_custom_command(
      OUTPUT ${out_file}
      COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/scripts/replacer.py ${intermediate_file} ${out_file}
      DEPENDS ${intermediate_file} ${CMAKE_SOURCE_DIR}/scripts/replacer.py
      COMMENT "Running replacer.py on ${intermediate_file} -> ${out_file}"
    )

    list(APPEND result_files ${out_file})
  endforeach()

  set(${output_var} "${result_files}" PARENT_SCOPE)
endfunction()
