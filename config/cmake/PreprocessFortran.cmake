#=== Conditioanal flags program entry ===

# The preprocessing step must only preprocess (no compiling/linking)
if(NOT CMAKE_Fortran_PREPROCESSOR_FLAGS MATCHES "(^| )-E( |$)")
  set(CMAKE_Fortran_PREPROCESSOR_FLAGS "-E -P ${CMAKE_Fortran_PREPROCESSOR_FLAGS}")
endif()

# Warning, if this action is done before calling find(MPI), cmake fails
#string(APPEND CMAKE_C_FLAGS "${CMAKE_Fortran_PREPROCESSOR_FLAGS}")
#string(APPEND CMAKE_C_FLAGS "-D_yambo ${CMAKE_Fortran_PREPROCESSOR_FLAGS}")
add_definitions(-D_yambo)

if(ENABLE_GPU)
  if(ENABLE_CUDA)
    add_definitions(-D_CUDA)
  endif()
  if(ENABLE_HIP)
    add_definitions(-D_HIP)
  endif()
endif()


if(ENABLE_MPI)
	#set(WITH_MPI ON)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_MPI")
	#string(APPEND CMAKE_C_FLAGS " -D_MPI")
	add_definitions(-D_MPI)
endif()


if(ENABLE_PAR_IO)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_HDF5_LIB -D_HDF5_IO -D_PAR_IO")
	#string(APPEND CMAKE_C_FLAGS " -D_HDF5_LIB -D_HDF5_IO -D_PAR_IO")
	add_definitions(-D_HDF5_LIB -D_HDF5_IO -D_PAR_IO)
endif()


if(ENABLE_OPENMP)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_OPENMP")
	string(APPEND CMAKE_Fortran_FLAGS " -fopenmp")
	#string(APPEND CMAKE_C_FLAGS " -D_OPENMP")
	add_definitions(-D_OPENMP)
endif()


if(ENABLE_DOUBLE)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_DOUBLE")
	#string(APPEND CMAKE_C_FLAGS " -D_DOUBLE")
	add_definitions(-D_DOUBLE)
endif()

# Sanity check : FFT
if(WITH_FFTQE AND WITH_FFTW)
  message(FATAL_ERROR "Cannot enable both FFTQE and FFTW simultaneously.")
endif()

if(NOT WITH_FFTQE AND NOT WITH_FFTW)
  message(FATAL_ERROR "You must enable either FFTQE or FFTW.")
endif()

if(WITH_FFTW)
	set(ENABLE_FFTW ON)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_FFTW")
	#string(APPEND CMAKE_C_FLAGS " -D_FFTW")
	add_definitions(-D_FFTW)
endif()


if(WITH_FFTQE)
	set(ENABLE_FFTQE ON)
	string(APPEND CMAKE_Fortran_PREPROCESSOR_FLAGS " -D_FFTQE")
	#string(APPEND CMAKE_C_FLAGS " -D_FFTQE")
	add_definitions(-D_FFTQE)
endif()

# Set the Fortran preprocessor to the Fortran compiler if not already set
if(NOT CMAKE_Fortran_PREPROCESSOR)
  set(CMAKE_Fortran_PREPROCESSOR ${CMAKE_Fortran_COMPILER})
endif()

message(STATUS "Fortran flags: '${CMAKE_Fortran_FLAGS}' ")
message(STATUS "Fortran preprocessor flags: '${CMAKE_Fortran_PREPROCESSOR_FLAGS}' ")
message(STATUS "C flags: '${CMAKE_C_FLAGS}' ")


set(tmp_Fortran_PREPROCESSOR_FLAGS
	${CMAKE_Fortran_PREPROCESSOR_FLAGS}
)

separate_arguments(tmp_Fortran_PREPROCESSOR_FLAGS_LIST UNIX_COMMAND "${CMAKE_Fortran_PREPROCESSOR_FLAGS}")
#message(STATUS "tmp_Fortran_PREPROCESSOR_FLAGS_LIST = [${tmp_Fortran_PREPROCESSOR_FLAGS_LIST}]")

function(preprocess_fortran output_var)
  set(result_files "")
  set(PP_INCLUDE_FLAGS "")
  foreach(inc_dir IN LISTS YAMBO_INCLUDE_DIRS)
    list(APPEND PP_INCLUDE_FLAGS -I${inc_dir})
  endforeach()

  foreach(src ${ARGN})
    # Ensure full path to source file
    get_filename_component(src_abs ${src} ABSOLUTE)
    if(NOT EXISTS ${src_abs})
      message(STATUS "preprocess_fortran: skipping missing source ${src_abs}")
      continue()
    endif()
    get_filename_component(src_name ${src} NAME_WE)
    get_filename_component(src_path ${src} PATH)

    #set(fpp_file "${CMAKE_BINARY_DIR}/${src_name}.Fpp")
    #set(out_file "${CMAKE_BINARY_DIR}/${src_name}.f90")

    string(REPLACE ${CMAKE_SOURCE_DIR} ${CMAKE_BINARY_DIR}  intermediate_file ${src_abs})
    # only the extension is replaced (not any "F90" in the path)
    get_filename_component(_int_dir ${intermediate_file} DIRECTORY)
    get_filename_component(_int_name ${intermediate_file} NAME_WE)
    set(fpp_file "${_int_dir}/${_int_name}.Fpp")
    set(out_file "${_int_dir}/${_int_name}.f90")

    string(REPLACE ${CMAKE_SOURCE_DIR} ""  src_msg ${src_abs})
    string(REPLACE ${CMAKE_BINARY_DIR} ""  fpp_msg ${fpp_file})
    string(REPLACE ${CMAKE_BINARY_DIR} ""  out_msg ${out_file})

    add_custom_command(
      OUTPUT ${fpp_file}
      COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}
      #COMMAND ${CMAKE_Fortran_PREPROCESSOR} ${tmp_Fortran_PREPROCESSOR_FLAGS_LIST} -cpp ${CMAKE_Fortran_PREPROCESSOR_flags} ${PP_INCLUDE_FLAGS} ${src_abs} -o ${fpp_file}
      COMMAND ${CMAKE_Fortran_PREPROCESSOR} ${tmp_Fortran_PREPROCESSOR_FLAGS_LIST} -cpp ${PP_INCLUDE_FLAGS} ${src_abs} -o ${fpp_file}
      DEPENDS ${src}
      #COMMENT "Preprocessing Fortran macros for ${src_abs} -> ${fpp_file}"
      COMMENT "Preprocessing Fortran macros for ${src_msg} -> ${fpp_msg}"
    )

    add_custom_command(
      OUTPUT ${out_file}
      COMMAND ${Python3_EXECUTABLE} ${CMAKE_SOURCE_DIR}/scripts/replacer.py ${fpp_file} ${out_file}
      DEPENDS ${fpp_file} ${CMAKE_SOURCE_DIR}/scripts/replacer.py
      #COMMENT "Running replacer.py on ${fpp_file} -> ${out_file}"
      COMMENT "Running replacer.py on ${fpp_msg} -> ${out_msg}"
    )

    list(APPEND result_files ${out_file})
  endforeach()

  set(${output_var} "${result_files}" PARENT_SCOPE)
endfunction()
