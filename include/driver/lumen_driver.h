/*
  License-Identifier: GPL

  Copyright (C) 2019 The Yambo Team
 
  Authors (see AUTHORS file for details): DS
*/
/* YAMBO  */

#pragma once

#include "kind.h"

int load_environments(char *file_name);

void lumen_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void elph_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void scf_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void tdrho_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void tdberry_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void floquet_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );

typedef void OptionsFn(struct options_struct *options, int *i_opt);

// Declare all option handler functions
extern OptionsFn options_control;
extern OptionsFn options_lumen;
extern OptionsFn options_scf;
extern OptionsFn options_tdrho;
extern OptionsFn options_elph;
extern OptionsFn options_tdberry;
extern OptionsFn options_floquet;
extern OptionsFn options_projects_sc;
extern OptionsFn options_projects_rt;
extern OptionsFn options_projects_ph;
extern OptionsFn options_projects_nl;
extern OptionsFn options_projects_fl;
extern OptionsFn options_interfaces;
extern OptionsFn options_lumen_pp;
extern OptionsFn options_help;
