# CMakeLists.txt.in - Template for module folder

set(MODULE_NAME xc_functionals)

set(OBJS_MODULE
xc_rpa_kp.F90
XC_nlcc_setup.F90
el_magnetization.F90
el_density_and_current.F90
el_density_of_states.F90
XC_potential_driver.F90
XC_libxc_driver.F90
XC_eval_lda_kernel.F90
XC_eval_gga_potential.F90
XC_eval_gga_kernel.F90
XC_eval_pbe-gaux.F90
Build_V_xc_mat.F90
Build_F_xc_mat.F90
)

file(GLOB MODULE_SOURCES
  CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.F90
)

preprocess_fortran(PROCESSED_SOURCES ${OBJS_MODULE})

add_library(${MODULE_NAME}_src OBJECT ${PROCESSED_SOURCES})
set(GLOBAL_SRC_OBJECT_LIBS ${GLOBAL_SRC_OBJECT_LIBS} ${MODULE_NAME}_src CACHE INTERNAL "")

target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

# === Try to use find_package (not likely to succeed on most distros) ===
list(APPEND CMAKE_PREFIX_PATH "/usr/lib/x86_64-linux-gnu") # ? Is this needed?
#libxc
if(WITH_LIBXC)
  find_package(libxc QUIET)
  message(STATUS "Libxc in Target ${MODULE_NAME}")
  target_include_directories(${MODULE_NAME}_src PRIVATE ${LIBXC_INCLUDE_DIR})
  target_link_libraries(${MODULE_NAME}_src PRIVATE ${LIBXC_LIBRARY_PATH})
endif()

#devxlib
if(WITH_DEVXLIB)
  find_package(DevXlib QUIET)
  if (TARGET DevXlib::DevXlib)
    message(STATUS "DevXlib in Target ${MODULE_NAME}")
    target_include_directories(${MODULE_NAME}_src PRIVATE ${DEVXLIB_INCLUDE_DIR})
  endif()
endif()

#final linking
target_link_libraries(${MODULE_NAME}_src PRIVATE modules_src parser_src qe_pseudo)
target_include_directories(${MODULE_NAME}_src PRIVATE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_BINARY_DIR}/src/modules/ ${CMAKE_BINARY_DIR}/src/parser/)
