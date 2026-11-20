/*
  License-Identifier: GPL

  Copyright (C) 2019 The Yambo Team

  Authors (see AUTHORS file for details): DS
*/
/*
 Tool drivers
*/
/* YAMBO
 */
#include <wrapper.h>

// Common prototype for all FORTRAN driver entry points
typedef int FortranDriverFn(int *, int *, int *, int *, int *, int *, int *,
                            int *, char *string, char *in_file, char *in_dir,
                            char *out_dir, char *com_dir, char *job,
                            int string_N, int in_file_N, int in_dir_N,
                            int out_dir_N, int com_dir_N, int job_N);

// Declare driver functions
extern FortranDriverFn F90_FUNC(lumen_main);
extern FortranDriverFn F90_FUNC(scf_main);
extern FortranDriverFn F90_FUNC(tdrho_main);
extern FortranDriverFn F90_FUNC(elph_main);
extern FortranDriverFn F90_FUNC(tdberry_main);
extern FortranDriverFn F90_FUNC(floquet_main);
extern FortranDriverFn F90_FUNC(lumen_pp_main);
extern FortranDriverFn F90_FUNC(scf_pp_main);
extern FortranDriverFn F90_FUNC(tdrho_pp_main);
extern FortranDriverFn F90_FUNC(elph_pp_main);
extern FortranDriverFn F90_FUNC(tdberry_pp_main);
extern FortranDriverFn F90_FUNC(floquet_pp_main);
extern FortranDriverFn F90_FUNC(abinit2lumen_main);
extern FortranDriverFn F90_FUNC(pw2lumen_main);
extern FortranDriverFn F90_FUNC(c2y);
extern FortranDriverFn F90_FUNC(e2y);
