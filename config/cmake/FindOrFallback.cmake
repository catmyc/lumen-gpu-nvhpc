macro(find_or_fallback
  NAME
  MODFILE          # e.g. iotk_module.mod
  FALLBACK_INCLUDE # list or single string
  FALLBACK_LIB     # optional
  OUT_INCLUDE_VAR  # e.g. LUMEN_INCLUDE_DIRS
  OUT_LIB_VAR      # e.g. LUMEN_LIBRARIES
)

  string(TOUPPER ${NAME} UPPER_NAME)

  # Try to find the include directory
  find_path(${UPPER_NAME}_INCLUDE_DIR ${MODFILE}
    PATHS ENV ${UPPER_NAME}_DIR ${CMAKE_PREFIX_PATH}
    PATH_SUFFIXES include
  )

  # Try to find the library if specified
  if(NOT "${FALLBACK_LIB}" STREQUAL "")
    find_library(${UPPER_NAME}_LIBRARY ${NAME}
      PATHS ENV ${UPPER_NAME}_DIR ${CMAKE_PREFIX_PATH}
      PATH_SUFFIXES lib
    )
  endif()

  # Use found or fallback
  if(${UPPER_NAME}_INCLUDE_DIR)
    list(APPEND ${OUT_INCLUDE_VAR} ${${UPPER_NAME}_INCLUDE_DIR})
    message(STATUS "${NAME} include found: ${${UPPER_NAME}_INCLUDE_DIR}")
  else()
    message(WARNING "${NAME} include not found; using fallback")
    list(APPEND ${OUT_INCLUDE_VAR} ${FALLBACK_INCLUDE})
  endif()

  if(NOT "${FALLBACK_LIB}" STREQUAL "")
    if(${UPPER_NAME}_LIBRARY)
      list(APPEND ${OUT_LIB_VAR} ${${UPPER_NAME}_LIBRARY})
      message(STATUS "${NAME} library found: ${${UPPER_NAME}_LIBRARY}")
    else()
      message(WARNING "${NAME} library not found; using fallback")
      list(APPEND ${OUT_LIB_VAR} ${FALLBACK_LIB})
    endif()
  endif()

endmacro()
