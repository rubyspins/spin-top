/* The window, the buttons and the frame loop. */
#include "spin_top.h"

#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#ifdef __ANDROID__
#include <unistd.h>
#endif

#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#endif

enum { RATE = 60, MOST_STEPS = 5, WARM = 5 };

static SDL_Window *window;
static int width, height;
static void (*call)(int, int, int);
static int running, asleep;
static char error[600];

static int keys, pad, stick, swipe, pressed;
static float touch_x, touch_y;
static int touch_moved;

static Uint64 last;
static double owed;

/* For tests: SPIN_TOP_FRAMES ends the program after so many frames, SPIN_TOP_SHOT saves the last one
   as a BMP file, and SPIN_TOP_STATS prints how long the frames took. */
static int frames, frames_wanted;
static double slowest, total;

int st_fail(const char *format, ...)
{
    va_list arguments;
    va_start(arguments, format);
    vsnprintf(error, sizeof error, format, arguments);
    va_end(arguments);
    return 0;
}

const char *st_error(void) { return error; }

static double seconds(Uint64 from, Uint64 to) { return (to - from) / (double)SDL_GetPerformanceFrequency(); }

static int key_button(SDL_Scancode code)
{
    switch (code) {
    case SDL_SCANCODE_UP: case SDL_SCANCODE_W: return ST_UP;
    case SDL_SCANCODE_DOWN: case SDL_SCANCODE_S: return ST_DOWN;
    case SDL_SCANCODE_LEFT: case SDL_SCANCODE_A: return ST_LEFT;
    case SDL_SCANCODE_RIGHT: case SDL_SCANCODE_D: return ST_RIGHT;
    case SDL_SCANCODE_Z: case SDL_SCANCODE_SPACE: return ST_A;
    case SDL_SCANCODE_X: return ST_B;
    case SDL_SCANCODE_RETURN: return ST_START;
    default: return 0;
    }
}

static int pad_button(int button)
{
    switch (button) {
    case SDL_GAMEPAD_BUTTON_DPAD_UP: return ST_UP;
    case SDL_GAMEPAD_BUTTON_DPAD_DOWN: return ST_DOWN;
    case SDL_GAMEPAD_BUTTON_DPAD_LEFT: return ST_LEFT;
    case SDL_GAMEPAD_BUTTON_DPAD_RIGHT: return ST_RIGHT;
    case SDL_GAMEPAD_BUTTON_SOUTH: return ST_A;
    case SDL_GAMEPAD_BUTTON_EAST: return ST_B;
    case SDL_GAMEPAD_BUTTON_START: return ST_START;
    default: return 0;
    }
}

static void press(int *held, int button)
{
    pressed |= button & ~*held;
    *held |= button;
}

static void move_stick(int axis, int value)
{
    int less = axis == SDL_GAMEPAD_AXIS_LEFTX ? ST_LEFT : axis == SDL_GAMEPAD_AXIS_LEFTY ? ST_UP : 0;
    int more = axis == SDL_GAMEPAD_AXIS_LEFTX ? ST_RIGHT : axis == SDL_GAMEPAD_AXIS_LEFTY ? ST_DOWN : 0;
    int now = value < -16000 ? less : value > 16000 ? more : 0;
    stick &= ~(less | more) | now;
    press(&stick, now);
}

/* A swipe holds its direction until the finger turns or leaves. A tap is A and START. */
static void move_finger(float x, float y)
{
    int w, h;
    SDL_GetWindowSize(window, &w, &h);
    float dx = (x - touch_x) * w, dy = (y - touch_y) * h, far = SDL_min(w, h) * 0.05f;
    if (SDL_max(SDL_fabsf(dx), SDL_fabsf(dy)) < far) return;

    int way = SDL_fabsf(dx) > SDL_fabsf(dy) ? (dx < 0 ? ST_LEFT : ST_RIGHT) : (dy < 0 ? ST_UP : ST_DOWN);
    swipe &= way;
    press(&swipe, way);
    touch_x = x;
    touch_y = y;
    touch_moved = 1;
}

static void handle(const SDL_Event *event)
{
#ifdef SPIN_TOP_SDL2
    SDL_Scancode code = event->key.keysym.scancode;
#else
    SDL_Scancode code = event->key.scancode;
#endif
    switch (event->type) {
    case SDL_EVENT_QUIT: running = 0; break;
    case SDL_EVENT_KEY_DOWN:
        if (code == SDL_SCANCODE_ESCAPE) running = 0;
        press(&keys, key_button(code));
        break;
    case SDL_EVENT_KEY_UP: keys &= ~key_button(code); break;
    case SDL_EVENT_GAMEPAD_ADDED: SDL_OpenGamepad(event->gdevice.which); break;
    case SDL_EVENT_GAMEPAD_BUTTON_DOWN: press(&pad, pad_button(event->gbutton.button)); break;
    case SDL_EVENT_GAMEPAD_BUTTON_UP: pad &= ~pad_button(event->gbutton.button); break;
    case SDL_EVENT_GAMEPAD_AXIS_MOTION: move_stick(event->gaxis.axis, event->gaxis.value); break;
    case SDL_EVENT_FINGER_DOWN:
        touch_x = event->tfinger.x;
        touch_y = event->tfinger.y;
        touch_moved = 0;
        break;
    case SDL_EVENT_FINGER_MOTION: move_finger(event->tfinger.x, event->tfinger.y); break;
    case SDL_EVENT_FINGER_UP:
        if (!touch_moved) pressed |= ST_A | ST_START;
        swipe = 0;
        break;
    default: break;
    }
}

/* A phone stops an app that draws in the background, so this has to be known at once. */
#ifdef SPIN_TOP_SDL2
static int watch(void *unused, SDL_Event *event)
#else
static bool watch(void *unused, SDL_Event *event)
#endif
{
    (void)unused;
    if (event->type == SDL_EVENT_WILL_ENTER_BACKGROUND) asleep = 1;
    if (event->type == SDL_EVENT_DID_ENTER_FOREGROUND) asleep = 0;
    return 1;
}

/* How many steps the game owes since the last frame. A 60 Hz screen that is a little early or late gets one. */
static int steps_due(void)
{
    Uint64 now = SDL_GetPerformanceCounter();
    double passed = seconds(last, now) * RATE;
    last = now;
    owed += passed > 0.8 && passed < 1.2 ? 1 : passed;
    int steps = (int)(owed + 0.001);
    owed -= steps;
    if (steps <= MOST_STEPS) return steps;

    owed = 0;
    return MOST_STEPS;
}

static void finish(void)
{
    const char *shot = getenv("SPIN_TOP_SHOT");
    int w, h;
    SDL_GetWindowSizeInPixels(window, &w, &h);
    if (shot && !st_render_save(shot, w, h)) fprintf(stderr, "spin-top: %s was not saved\n", shot);
    if (getenv("SPIN_TOP_STATS"))
        fprintf(stderr, "spin-top: %d frames, %.2f ms on average, %.2f ms at most\n", frames, total * 1000 / SDL_max(frames - WARM, 1), slowest * 1000);
    running = 0;
}

static void frame(void)
{
    SDL_Event event;
    while (SDL_PollEvent(&event)) handle(&event);
    if (asleep) {
        SDL_Delay(50);
        last = SDL_GetPerformanceCounter();
        return;
    }

    int steps = steps_due(), now = pressed;
    if (steps) pressed = 0;
    Uint64 before = SDL_GetPerformanceCounter();
    call(steps, keys | pad | stick | swipe, now);
    double took = seconds(before, SDL_GetPerformanceCounter());
    st_audio_mix();
    frames++;
    /* The first frames make textures and shaders. */
    if (frames > WARM) {
        total += took;
        slowest = SDL_max(slowest, took);
    }
    if (frames == frames_wanted) finish();
    SDL_GL_SwapWindow(window);
}

void st_draw(const int64_t *list, int size)
{
    int w, h;
    SDL_GetWindowSizeInPixels(window, &w, &h);
    st_render(list, size, width, height, w, h);
}

static SDL_Window *open_window(const char *title)
{
    SDL_WindowFlags flags = SDL_WINDOW_OPENGL | SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIGH_PIXEL_DENSITY;
#ifdef SDL_WINDOW_FILL_DOCUMENT
    flags |= SDL_WINDOW_FILL_DOCUMENT; /* only the web has it */
#endif
#if defined(SDL_PLATFORM_IOS) || defined(SDL_PLATFORM_ANDROID)
    flags |= SDL_WINDOW_FULLSCREEN; /* hides the clock and the battery */
#endif
#ifdef SPIN_TOP_SDL2
    return SDL_CreateWindow(title, SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, width * 3, height * 3, flags);
#else
    int scale = 3;
    SDL_Rect room;
    if (SDL_GetDisplayUsableBounds(SDL_GetPrimaryDisplay(), &room))
        scale = SDL_max(1, SDL_min(room.w / width, (room.h - 40) / height));
    return SDL_CreateWindow(title, width * scale, height * scale, flags);
#endif
}

int st_open(const char *title, int game_width, int game_height)
{
    const char *wanted = getenv("SPIN_TOP_FRAMES");
    frames_wanted = wanted ? atoi(wanted) : 0;
    width = game_width;
    height = game_height;

    SDL_SetHint(SDL_HINT_MOUSE_TOUCH_EVENTS, "1");
#ifdef SPIN_TOP_SDL2
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_GAMEPAD) < 0) return st_fail("%s", SDL_GetError());
#else
    if (!SDL_Init(SDL_INIT_VIDEO) ) return st_fail("%s", SDL_GetError());
    SDL_InitSubSystem(SDL_INIT_GAMEPAD); /* a game can do without these two */
    SDL_InitSubSystem(SDL_INIT_AUDIO);
#endif
    SDL_AddEventWatch(watch, NULL);
    st_render_attributes();
    window = open_window(title);
    if (!window || !SDL_GL_CreateContext(window)) return st_fail("%s", SDL_GetError());

    SDL_GL_SetSwapInterval(1);
    st_audio_open();
    return st_render_open();
}

#ifdef __EMSCRIPTEN__
static void page_frame(void)
{
    frame();
    if (!running) emscripten_cancel_main_loop();
}
#endif

void st_run(void (*ruby)(int, int, int))
{
    call = ruby;
    running = 1;
    last = SDL_GetPerformanceCounter();
#ifdef __EMSCRIPTEN__
    emscripten_set_main_loop(page_frame, 0, 0);
#else
    while (running) frame();
    SDL_Quit();
#ifdef SDL_PLATFORM_ANDROID
    /* Android keeps the process, and would start the next game with what is left of this one. Its own threads
       still draw, and abort when exit takes their things away. */
    _exit(0);
#endif
#endif
}
