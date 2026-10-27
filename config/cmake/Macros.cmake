# config/cmake/Macros.cmake

macro(link_optional_dependency TARGET DEP_NAME)
  string(TOUPPER "${DEP_NAME}" DEP)
  set(WITH_VAR "WITH_${DEP}")

  if(${WITH_VAR})

    # Try common known imported target patterns
    set(_possible_targets
      ${DEP_NAME}::${DEP_NAME}
      ${DEP_NAME}::${DEP_NAME}_Fortran
      ${DEP_NAME}::${DEP_NAME}_C
      ${DEP_NAME}::${DEP_NAME}_CXX
    )

    set(_linked FALSE)

    foreach(tgt IN LISTS _possible_targets)
      if(TARGET ${tgt})
        target_link_libraries(${TARGET} PRIVATE ${tgt})
        message(STATUS "Linked ${DEP_NAME} via imported target ${tgt}")
        set(_linked TRUE)
        break()
      endif()
    endforeach()

    # Try variables
    if(NOT _linked)
      if(DEFINED ${DEP}_LIBRARIES AND DEFINED ${DEP}_INCLUDE_DIRS)
        target_link_libraries(${TARGET} PRIVATE ${${DEP}_LIBRARIES})
        target_include_directories(${TARGET} PRIVATE ${${DEP}_INCLUDE_DIRS})
        message(STATUS "Linked ${DEP_NAME} using *_LIBRARIES and *_INCLUDE_DIRS")
        set(_linked TRUE)
      elseif(DEFINED ${DEP}_LIBRARY AND DEFINED ${DEP}_INCLUDE_DIR)
        target_link_libraries(${TARGET} PRIVATE ${${DEP}_LIBRARY})
        target_include_directories(${TARGET} PRIVATE ${${DEP}_INCLUDE_DIR})
        message(STATUS "Linked ${DEP_NAME} using *_LIBRARY and *_INCLUDE_DIR")
        set(_linked TRUE)
      endif()
    endif()

    # Fallback warning
    if(NOT _linked)
      message(WARNING "${DEP_NAME} requested but not found or incomplete")
    endif()

  endif()
endmacro()

# link_executable_to_bin(<target>)
# As in the configure/Makefile build, <build>/bin contains links to the executables
function(link_executable_to_bin name)
  set(_bin ${CMAKE_BINARY_DIR}/bin)
  file(RELATIVE_PATH _rel ${_bin} ${CMAKE_CURRENT_BINARY_DIR}/${name})
  add_custom_command(TARGET ${name} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E make_directory ${_bin}
    COMMAND ${CMAKE_COMMAND} -E create_symlink ${_rel} ${_bin}/${name}
    VERBATIM)
endfunction()
