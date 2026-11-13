/*
  License-Identifier: GPL

  Copyright (C) 2020 The Yambo Team

  Authors (see AUTHORS file for details): AM

*/
#include <kind.h>
#include <stdio.h>
#include <string.h>


void options_yambo_fl(struct options_struct *options, int *i_opt)
{
    char *desc;
    int i_desc = 0;

    desc = "Initializations";
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc = "Initialization";
    options[*i_opt].short_opt = 'i';
    options[*i_opt].long_opt = "setup";
    options[*i_opt].bin = "floquet.x";
    options[*i_opt].yambo_string = "setup";
    options[*i_opt].section = desc;
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc = "Coulomb potential";
    options[*i_opt].long_opt = "coulomb";
    options[*i_opt].short_opt = 'r';
    options[*i_opt].bin = "floquet.x";
    options[*i_opt].yambo_string = "rim_cut";
    options[*i_opt].section = desc;
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc = "Screened coulomb potential";
    options[*i_opt].long_opt = "rw";
    options[*i_opt].short_opt = 'w';
    options[*i_opt].bin = "floquet.x";
    options[*i_opt].yambo_string = "rim_w";
    options[*i_opt].section = desc;
};


void options_projects_fl(struct options_struct *options, int *i_opt)
{
    char *desc;
    int i_desc = 0;
    desc = "Hamiltonians & Potentials";
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc = "Self-Consistent Potential";
    strcpy(options[*i_opt].long_desc[0], "Hartree => <string>=h");
    strcpy(options[*i_opt].long_desc[1], "Fock    => <string>=f");
    strcpy(options[*i_opt].long_desc[2], "Coh     => <string>=coh");
    strcpy(options[*i_opt].long_desc[3], "Sex     => <string>=sex");
    strcpy(options[*i_opt].long_desc[4], "exx     => <string>=exx");
    strcpy(options[*i_opt].long_desc[5], "exxc    => <string>=exxc");
    strcpy(options[*i_opt].long_desc[6], "srpa    => <string>=srpa");
    strcpy(options[*i_opt].long_desc[7], "default => <string>=d");
    strcpy(options[*i_opt].long_desc[8], "IP      => <string>=ip");
    strcpy(options[*i_opt].long_desc[9], "LDA_X   => <string>=ldax");
    strcpy(options[*i_opt].long_desc[10], "PZ      => <string>=pz");
    strcpy(options[*i_opt].long_desc[11], "GS      => <string>=gs");
    strcpy(options[*i_opt].long_desc[12],
           "CVONLY  => <string>=cvonly (compute only cv collisions)");
    strcpy(options[*i_opt].long_desc[13], " ");
    strcpy(options[*i_opt].long_desc[14],
           "Potentials can be combined. Example: use hf for Hartree-Fock");
    options[*i_opt].long_opt = "potential";
    options[*i_opt].short_opt = 'v';
    options[*i_opt].bin = "floquet.x";
    options[*i_opt].yambo_string = "potential";
    options[*i_opt].char_var = 1;
    options[*i_opt].section = desc;
    *i_opt = *i_opt + 1;
    options[*i_opt].short_desc="Floquet approach to Non-linear spectroscopy";
    options[*i_opt].long_opt="fl";
    options[*i_opt].short_opt='f';
    options[*i_opt].bin="floquet.x";
    options[*i_opt].yambo_string="floptics";
    options[*i_opt].section=desc;
};
