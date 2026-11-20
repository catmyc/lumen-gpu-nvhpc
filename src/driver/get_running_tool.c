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

extern const char *mytool;
extern const char *mytool_desc;

char *running_tool()
{
    tool_struct tool;
    tool = tool_init(mytool,mytool_desc);
    char *c;
    c = malloc(sizeof(tool.tool) + 1);
    strcpy(c, tool.tool);
    return c;
}
void C_FUNC(get_running_tool, GET_RUNNING_TOOL)(char *code_tool)
{
    char *c = running_tool();
    int len = strlen(c);
    strcpy(code_tool, c);
    code_tool[len] = code_tool[len + 1];
}
