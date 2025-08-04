set(ADDED_SUBDIRS "")

function(add_unique_subdir src_dir bin_dir)
  string(REPLACE "/" "_" src_key "${src_dir}") # normalize
  #set(src_key "${src_dir}")
  if(NOT DEFINED ADDED_${src_key})
    add_subdirectory(${src_dir} ${bin_dir})
    set(ADDED_${src_key} TRUE CACHE INTERNAL "subdir ${src_dir} added")
  endif()
endfunction()
