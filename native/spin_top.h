/* What the files here share. The st_ functions Ruby calls are in lib/spin_top/native_host.rb too. */
#ifndef SPIN_TOP_H
#define SPIN_TOP_H

#include <stdint.h>

#ifdef SPIN_TOP_SDL2
#include "sdl2_compat.h"
#else
#include <SDL3/SDL.h>
#endif

/* The buttons, as in lib/spin_top/input.rb. */
enum { ST_UP = 1, ST_DOWN = 2, ST_LEFT = 4, ST_RIGHT = 8, ST_A = 16, ST_B = 32, ST_START = 64 };

/* Remembers what went wrong for st_error, and answers 0. */
int st_fail(const char *format, ...);

/* render.c */
void st_render_attributes(void);
int st_render_open(void);
void st_render(const int64_t *list, int size, int width, int height, int window_width, int window_height);
int st_render_save(const char *path, int width, int height);

/* audio.c */
void st_audio_open(void);
void st_audio_mix(void);

#endif
