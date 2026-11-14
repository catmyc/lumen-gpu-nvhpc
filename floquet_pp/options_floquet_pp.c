/*
  License-Identifier: GPL

  Copyright (C) 2020 The Yambo Team

  Authors (see AUTHORS file for details): AM

*/
#include <kind.h>
#include <stdio.h>
#include <string.h>

void options_floquet_pp(struct options_struct *options, int *i_opt)
{
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc = "Electronic properties";
    strcpy(options[*i_opt].long_desc[0],
           "(b)ands");
    options[*i_opt].long_opt = "electron";
    options[*i_opt].short_opt = 's';
    options[*i_opt].bin = "floquet_pp.x";
    options[*i_opt].yambo_string = "electrons";
    options[*i_opt].section = "Plots";
    options[*i_opt].char_var = 1;
    /*
      Floquet
    */
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc="Floquet bands interpolation";
    options[*i_opt].long_opt="flbands";
    options[*i_opt].short_opt='f';
    options[*i_opt].bin="floquet_pp.x"; 
    options[*i_opt].yambo_string="floquet";
    options[*i_opt].section="Real-Time";
};
