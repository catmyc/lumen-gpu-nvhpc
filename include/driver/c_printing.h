// include/driver/c_printing.h
#ifndef C_PRINTING_H
#define C_PRINTING_H

int guess_winsize(void);
int C_FUNC(win_size, WIN_SIZE)(int *win_width);
int C_FUNC(c_fprintf, C_FPRINTF)(char *lfmt, char *msg, char *rfmt, char *sfmt);

#endif
