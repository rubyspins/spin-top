/* Plays the tones of lib/spin_top/sound.rb. */
#include "spin_top.h"

enum { RATE = 44100, VOICES = 12, AHEAD = RATE / 15 };
enum { SQUARE, TRIANGLE, NOISE };

typedef struct { int wave, wait, left, length; float from, to, volume, phase, noise; } Voice;

static Voice voices[VOICES];
static uint32_t seed = 1;

/* SDL is given sound a little ahead, once a frame. */
#ifdef SPIN_TOP_SDL2
static SDL_AudioDeviceID device;

void st_audio_open(void)
{
    SDL_AudioSpec spec = {.freq = RATE, .format = AUDIO_F32SYS, .channels = 1, .samples = 1024};
    device = SDL_OpenAudioDevice(NULL, 0, &spec, NULL, 0);
    if (device) SDL_PauseAudioDevice(device, 0);
}
static int is_open(void) { return device != 0; }
static int queued(void) { return SDL_GetQueuedAudioSize(device) / sizeof(float); }
static void send(const float *samples, int count) { SDL_QueueAudio(device, samples, count * sizeof(float)); }
#else
static SDL_AudioStream *stream;

void st_audio_open(void)
{
    SDL_AudioSpec spec = {SDL_AUDIO_F32, 1, RATE};
    stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, NULL, NULL);
    if (stream) SDL_ResumeAudioStreamDevice(stream);
}
static int is_open(void) { return stream != NULL; }
static int queued(void) { return SDL_GetAudioStreamQueued(stream) / sizeof(float); }
static void send(const float *samples, int count) { SDL_PutAudioStreamData(stream, samples, count * sizeof(float)); }
#endif

void st_sound(int wave, int from, int to, int ms, int volume, int delay)
{
    Voice *free_voice = &voices[0];
    for (int i = 0; i < VOICES; i++) {
        if (!voices[i].left) {
            free_voice = &voices[i];
            break;
        }
        if (voices[i].wait + voices[i].left < free_voice->wait + free_voice->left) free_voice = &voices[i];
    }
    int length = (int)((int64_t)ms * RATE / 1000);
    *free_voice = (Voice){.wave = wave, .wait = (int)((int64_t)delay * RATE / 1000), .left = length, .length = length,
                          .from = from, .to = to, .volume = volume / 100.0f};
}

static float sample(Voice *voice)
{
    if (!voice->left) return 0;
    if (voice->wait) {
        voice->wait--;
        return 0;
    }

    float done = 1 - voice->left / (float)voice->length;
    voice->phase += (voice->from + (voice->to - voice->from) * done) / RATE;
    if (voice->phase >= 1) {
        voice->phase -= (int)voice->phase;
        seed = seed * 1103515245 + 12345;
        voice->noise = ((seed >> 16) & 0xFFFF) / 32768.0f - 1;
    }
    /* A short way in and out, so that it does not click. */
    int edge = SDL_min(voice->length - voice->left, voice->left);
    float loud = voice->volume * SDL_min(edge / 100.0f, 1.0f);
    voice->left--;
    switch (voice->wave) {
    case SQUARE: return loud * (voice->phase < 0.5f ? 0.6f : -0.6f);
    case TRIANGLE: return loud * (voice->phase < 0.5f ? 4 * voice->phase - 1 : 3 - 4 * voice->phase);
    default: return loud * voice->noise;
    }
}

void st_audio_mix(void)
{
    static float samples[AHEAD];
    int count = is_open() ? AHEAD - queued() : 0;
    if (count <= 0) return;

    for (int i = 0; i < count; i++) {
        float sum = 0;
        for (int v = 0; v < VOICES; v++) sum += sample(&voices[v]);
        samples[i] = SDL_max(-1.0f, SDL_min(1.0f, sum));
    }
    send(samples, count);
}
