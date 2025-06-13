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

struct tool_struct tool_init(const char *tool, const char *tool_desc)
{
    tool_struct t;
    t = versions();
    t.editor = editor;
    t.tool = tool;
    t.desc = tool_desc;

    t.bin = malloc(strlen(tool) + 1);
    strcpy(t.bin, t.tool);

    sprintf(t.version_string, "%i.%i.%i Revision %i Hash %s", t.version,
            t.subversion, t.patchlevel, t.revision, t.hash);
    return (t);
};
