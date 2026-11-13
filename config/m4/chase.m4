
AC_DEFUN([AC_CHASE_SETUP],[

AC_ARG_ENABLE(chase,   AS_HELP_STRING([--enable-chase],[Use ChASE eigensolver. Default is no]))
AC_ARG_WITH(chase_libdir,AS_HELP_STRING([--with-chase-libdir=<path>],[Path to the ChASE lib directory],[32]))
AC_ARG_WITH(chase_includedir,AS_HELP_STRING([--with-chase-includedir=<path>],[Path to the ChASE include directory],[32]))

AC_LANG_PUSH(C++)
AC_CHECK_LIB(mpi_cxx, _init,  [use_libmpi_cxx="yes"; ],[use_libmpi_cxx="no";   ],[])
#AC_CHECK_LIB(nccl, nccl_init, [use_libnccl="yes"; ], [use_libnccl="no"; ])
AC_LANG_POP(C++)

compile_chase="no"
internal_chase="no"
have_chase_cuda="no"
external_chase="yes"
AC_SUBST(compile_chase)
AC_SUBST(internal_chase)
AC_SUBST(external_chase)

AC_MSG_CHECKING([for CHASE])

if test "$enable_chase" = "yes"
then
	if test x"$with_chase_libdir" == "x"; then
		with_chase_libdir="${ChASEROOT}/build/lib64"
	fi
	
	if test x"$with_chase_includedir" == "x"; then
		with_chase_includedir="${ChASEROOT}/build/include"
	fi

	#AC_SUBST([CHASE_LIBS_R],["$with_chase_libdir"])
	#AC_SUBST([CHASE_INCS_R],["$with_chase_includedir"])

        #if test "$have_chase" = no
        #then
        #        echo "Downloading ChASE..."
        #        git clone https://github.com/ChASE-library/ChASE.git
        #        cd ChASE
        #        ChASEROOT=$(pwd)
        #        mkdir build
        #        cd build
        #        cmake .. -DCMAKE_INSTALL_PREFIX=${ChASEROOT} #We assume CMake exists
        #        make install
        #        cd ../..
        #fi

        #AC_CHECK_FILE([$with_chase_libdir/libchase_c.a],[],[AC_MSG_ERROR([lchase_c not found   ])])
        #AC_CHECK_FILE([$with_chase_libdir/libchase_f.a],[],[AC_MSG_ERROR([lchase_f not found   ])])
        # AC_CHECK_FILE([$with_chase_libdir/libchase_cuda_kernels.a],[have_chase_cuda=yes],[have_chase_cuda=no])
        chase_missing=""
        AS_IF([test -r "${with_chase_libdir}/libchase_c.a"], [have_chase_cuda=yes], [chase_missing="libchase_c.a"] )
        AS_IF([test -r "${with_chase_libdir}/libchase_f.a"], [have_chase_cuda=yes], [chase_missing="libchase_f.a"] )
        AS_IF([test -r "${with_chase_libdir}/libchase_cuda_kernels.a"], [have_chase_cuda=yes], [have_chase_cuda=no] )


        AC_SUBST([CHASE_INCS],["${CHASE_INCS} -I$with_chase_includedir"])
        if test "$have_chase_cuda" == "yes" ; then
          AC_SUBST([CHASE_LIBS],["${CHASE_LIBS} -L$with_chase_libdir -lchase_c -lchase_f -lchase_cuda_kernels "])
        else
          AC_SUBST([CHASE_LIBS],["${CHASE_LIBS} -L$with_chase_libdir -lchase_c -lchase_f "])
        fi
        AC_SUBST([CHASE_LIBS],["${CHASE_LIBS} -lstdc++"])
        
        if test "$use_libmpi_cxx" = "yes"; then
          AC_SUBST([CHASE_LIBS],["${CHASE_LIBS} -lmpi_cxx "])
        fi

        if test x"$chase_missing" == "x"; then
          def_chase="-D_CHASE"
          chase_found="external chase library found. Not checked."
        else
          def_chase="-D_CHASE"
          chase_found="no"
        fi
else
        def_chase=""
        chase_found="no"
fi

AC_MSG_RESULT([$chase_found]) ;

#AC_SUBST(CHASE_LIBS)
#AC_SUBST(CHASE_INCS)
AC_SUBST(def_chase)

dnl Process Makefile.in to create Makefile

])
