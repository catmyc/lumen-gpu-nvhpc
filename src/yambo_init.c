/*
  License-Identifier: GPL

  Copyright (C) 2020 The Yambo Team

  Authors (see AUTHORS file for details): AM

*/

#include <driver.h>
#include <kind.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <wrapper.h>
#include <editor.h>

const char *tool = "yambo";
const char *tool_desc = "A shiny pot of fun and happiness [C.D.Hogan]";

struct tool_struct tool_init()
{
    tool_struct t;
    t = versions();
    t.editor = editor;
    t.tool = tool;
    t.desc = tool_desc;
    /*
      Projects
    */
    char *pj = NULL;

        pj = "";
        t.bin = malloc(strlen(tool) + 1);
        strcpy(t.bin, t.tool);
        t.pj = pj;
    sprintf(t.version_string, "%i.%i.%i Revision %i Hash %s", t.version,
            t.subversion, t.patchlevel, t.revision, t.hash);
    return (t);
};
