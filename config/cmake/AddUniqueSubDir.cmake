# Add a subdirectory only once per configure run.
# A global property is used (and not a cache variable) so that re-running cmake
# in an existing build directory adds the subdirectories again.
function(add_unique_subdir src_dir bin_dir)
  get_property(_added GLOBAL PROPERTY LUMEN_ADDED_SUBDIRS)
  if(NOT src_dir IN_LIST _added)
    add_subdirectory(${src_dir} ${bin_dir})
    set_property(GLOBAL APPEND PROPERTY LUMEN_ADDED_SUBDIRS ${src_dir})
  endif()
endfunction()
