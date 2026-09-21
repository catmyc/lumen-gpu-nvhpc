# 
# License-Identifier: GPL
#
# Copyright (C) 2015 The Yambo Team
#
# Authors (see AUTHORS file for details): AF, DS
#
AC_DEFUN([AC_HAVE_A2Y],[
#
AC_ARG_ENABLE(a2y, AS_HELP_STRING([--enable-a2y],[Activate the a2y converter]),[],[enable_a2y="yes"])
AC_ARG_ENABLE(a2y_gkkp, AS_HELP_STRING([--enable-a2y-gkkp],[Activate the a2y gkkp converter]),[],[enable_a2y_gkkp="no"])

compile_a2y=$enable_a2y
compile_a2y_gkkp=$enable_a2y_gppk

ABI_CPP=""
if test "x$enable_a2y_gkkp" = "xyes" ; then
  ABI_CPP="-D_ELPH -D_ABI_GKKP"
  compile_a2y_gkkp="yes"
fi
#
AC_SUBST(compile_a2y)
AC_SUBST(compile_a2y_gkkp)
AC_SUBST(ABI_CPP)
#
])
