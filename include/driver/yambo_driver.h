/*
  License-Identifier: GPL

  Copyright (C) 2019 The Yambo Team
 
  Authors (see AUTHORS file for details): DS
*/
/* YAMBO  */

#pragma once

#include "kind.h"

int load_environments(char *file_name);

void yambo_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void yambo_ph_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void yambo_sc_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void yambo_rt_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void yambo_nl_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void yambo_fl_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );

typedef void OptionsFn(struct options_struct *options, int *i_opt);

// Declare all option handler functions
extern OptionsFn options_control;
extern OptionsFn options_yambo;
extern OptionsFn options_yambo_sc;
extern OptionsFn options_yambo_rt;
extern OptionsFn options_yambo_ph;
extern OptionsFn options_yambo_nl;
extern OptionsFn options_yambo_fl;
extern OptionsFn options_projects_sc;
extern OptionsFn options_projects_rt;
extern OptionsFn options_projects_ph;
extern OptionsFn options_projects_nl;
extern OptionsFn options_projects_fl;
extern OptionsFn options_interfaces;
extern OptionsFn options_ypp;
extern OptionsFn options_help;
