/*
  License-Identifier: GPL
 
  Copyright (C) 2019 The Yambo Team
 
  Authors (see AUTHORS file for details): DS
*/
/* YPP */

#pragma once

#include "kind.h"

int load_environments(char *file_name);

void ypp_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void ypp_ph_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void ypp_sc_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void ypp_rt_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void ypp_nl_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );
void ypp_fl_launcher(int argc, char *argv[],int np, int pid, struct yambo_seed_struct y,int *use_editor , int *use_mpi );

typedef void OptionsFn(struct options_struct *options, int *i_opt);

// Declare all option handler functions
extern OptionsFn options_control;
extern OptionsFn options_ypp;
extern OptionsFn options_ypp_sc;
extern OptionsFn options_ypp_rt;
extern OptionsFn options_ypp_ph;
extern OptionsFn options_ypp_nl;
extern OptionsFn options_ypp_fl;
