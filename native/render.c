/* Draws the command list of lib/spin_top/screen.rb. The only file that calls OpenGL: ES 3, or 4.1 on macOS. */
#include "spin_top.h"

#include <math.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#ifdef __APPLE__
#include <TargetConditionals.h>
#endif
#if defined(__APPLE__) && !TARGET_OS_IPHONE
#define GL_SILENCE_DEPRECATION
#include <OpenGL/gl3.h>
#define GLSL "#version 410 core\n"
#define DESKTOP_GL 1
#elif defined(__APPLE__)
#define GLES_SILENCE_DEPRECATION
#include <OpenGLES/ES3/gl.h>
#define GLSL "#version 300 es\nprecision highp float;\n"
#else
#include <GLES3/gl3.h>
#define GLSL "#version 300 es\nprecision highp float;\n"
#endif

/* The commands, as in screen.rb. */
enum { CLEAR = 1, RECT = 2, SPRITE = 3, CAMERA = 4, MESH = 5, BLEND = 6 };
enum { FLIP_X = 1, FLIP_Y = 2 };
enum { ATLAS = 1024, BATCH = 6 * 2048 };

typedef struct { float x, y, u, v; uint8_t color[4]; } Corner;
typedef struct { float position[3], normal[3]; uint8_t color[4]; } Vertex;
typedef struct { int x, y, w, h; } Sprite;
typedef struct { GLuint array, buffer; int count, next; } Mesh; /* next: the mesh its array would turn into */

static Sprite *sprites;
static int sprite_count;
static Mesh *meshes;
static int mesh_count;

static GLuint atlas, flat_program, flat_array, flat_buffer, solid_program;
static GLint flat_size, solid_view, solid_model, solid_blend;
static int shelf_x = 4, shelf_y, shelf_height = 4;
static Corner batch[BATCH];
static int batched;
static float view[16];

void st_render_attributes(void)
{
#ifdef DESKTOP_GL
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 4);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 1);
#else
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
#endif
    SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
}

static void unpack(uint8_t *color, int64_t rgb)
{
    color[0] = (uint8_t)(rgb >> 16);
    color[1] = (uint8_t)(rgb >> 8);
    color[2] = (uint8_t)rgb;
    color[3] = 255;
}

static GLuint shader(GLenum kind, const char *source)
{
    GLuint made = glCreateShader(kind);
    GLint good = 0;
    glShaderSource(made, 1, &source, NULL);
    glCompileShader(made);
    glGetShaderiv(made, GL_COMPILE_STATUS, &good);
    if (good) return made;

    char log[512];
    glGetShaderInfoLog(made, sizeof log, NULL, log);
    st_fail("shader: %s", log);
    return 0;
}

static GLuint program(const char *vertex, const char *fragment)
{
    GLuint a = shader(GL_VERTEX_SHADER, vertex), b = shader(GL_FRAGMENT_SHADER, fragment);
    if (!a || !b) return 0;

    GLuint made = glCreateProgram();
    GLint good = 0;
    glAttachShader(made, a);
    glAttachShader(made, b);
    glLinkProgram(made);
    glDeleteShader(a);
    glDeleteShader(b);
    glGetProgramiv(made, GL_LINK_STATUS, &good);
    if (!good) st_fail("the shaders do not link");
    return good ? made : 0;
}

static void attribute(GLuint index, int size, GLenum type, int stride, size_t offset)
{
    glEnableVertexAttribArray(index);
    glVertexAttribPointer(index, size, type, type == GL_UNSIGNED_BYTE, stride, (void *)offset);
}

static void open_atlas(void)
{
    /* The corner is white, for rectangles. */
    uint8_t white[4 * 4 * 4];
    memset(white, 255, sizeof white);
    glGenTextures(1, &atlas);
    glBindTexture(GL_TEXTURE_2D, atlas);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, ATLAS, ATLAS, 0, GL_RGBA, GL_UNSIGNED_BYTE, NULL);
    glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, 4, 4, GL_RGBA, GL_UNSIGNED_BYTE, white);
}

int st_render_open(void)
{
    flat_program = program(
        GLSL "layout(location = 0) in vec2 place; layout(location = 1) in vec2 pixel; layout(location = 2) in vec4 color;"
             "uniform vec2 size; out vec2 at; out vec4 tint;"
             "void main() { gl_Position = vec4(place.x / size.x * 2.0 - 1.0, 1.0 - place.y / size.y * 2.0, 0.0, 1.0);"
             "  at = pixel / 1024.0; tint = color; }",
        GLSL "in vec2 at; in vec4 tint; uniform sampler2D atlas; out vec4 shown;"
             "void main() { shown = texture(atlas, at) * tint; if (shown.a < 0.5) discard; }");
    solid_program = program(
        GLSL "layout(location = 0) in vec3 place; layout(location = 1) in vec3 normal; layout(location = 2) in vec4 color;"
             "layout(location = 3) in vec3 next_place; layout(location = 4) in vec3 next_normal;"
             "uniform mat4 view; uniform mat4 model; uniform float blend; out vec4 lit;"
             "void main() { gl_Position = view * model * vec4(mix(place, next_place, blend), 1.0);"
             "  float light = max(dot(normalize(mat3(model) * mix(normal, next_normal, blend)), normalize(vec3(0.4, 0.8, 0.6))), 0.0);"
             "  lit = vec4(color.rgb * (0.4 + 0.6 * light), 1.0); }",
        GLSL "in vec4 lit; out vec4 shown; void main() { shown = lit; }");
    if (!flat_program || !solid_program) return 0;

    flat_size = glGetUniformLocation(flat_program, "size");
    solid_view = glGetUniformLocation(solid_program, "view");
    solid_model = glGetUniformLocation(solid_program, "model");
    solid_blend = glGetUniformLocation(solid_program, "blend");
    open_atlas();

    glGenVertexArrays(1, &flat_array);
    glBindVertexArray(flat_array);
    glGenBuffers(1, &flat_buffer);
    glBindBuffer(GL_ARRAY_BUFFER, flat_buffer);
    attribute(0, 2, GL_FLOAT, sizeof(Corner), offsetof(Corner, x));
    attribute(1, 2, GL_FLOAT, sizeof(Corner), offsetof(Corner, u));
    attribute(2, 4, GL_UNSIGNED_BYTE, sizeof(Corner), offsetof(Corner, color));
    return 1;
}

int st_sprite(int id, int width, int height, const int64_t *pixels)
{
    if (shelf_x + width > ATLAS) {
        shelf_y += shelf_height;
        shelf_x = shelf_height = 0;
    }
    if (width > ATLAS || shelf_y + height > ATLAS) return st_fail("the sprites do not fit in %d by %d pixels", ATLAS, ATLAS);

    uint8_t *bytes = malloc((size_t)width * height * 4);
    Sprite *grown = realloc(sprites, (id + 1) * sizeof *sprites);
    if (grown) sprites = grown;
    if (!bytes || !grown) {
        free(bytes);
        return st_fail("no memory for a sprite");
    }

    for (int i = 0; i < width * height; i++) {
        unpack(bytes + i * 4, pixels[i] < 0 ? 0 : pixels[i]);
        if (pixels[i] < 0) bytes[i * 4 + 3] = 0;
    }
    glBindTexture(GL_TEXTURE_2D, atlas);
    glTexSubImage2D(GL_TEXTURE_2D, 0, shelf_x, shelf_y, width, height, GL_RGBA, GL_UNSIGNED_BYTE, bytes);
    free(bytes);

    sprites[id] = (Sprite){shelf_x, shelf_y, width, height};
    sprite_count = id + 1;
    shelf_x += width;
    if (height > shelf_height) shelf_height = height;
    return 1;
}

static void face(Vertex *corner)
{
    float a[3], b[3], n[3];
    for (int i = 0; i < 3; i++) {
        a[i] = corner[1].position[i] - corner[0].position[i];
        b[i] = corner[2].position[i] - corner[0].position[i];
    }
    n[0] = a[1] * b[2] - a[2] * b[1];
    n[1] = a[2] * b[0] - a[0] * b[2];
    n[2] = a[0] * b[1] - a[1] * b[0];
    float length = sqrtf(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
    for (int c = 0; c < 3; c++)
        for (int i = 0; i < 3; i++) corner[c].normal[i] = length > 0 ? n[i] / length : 0;
}

/* The bound array blends into the mesh of the bound buffer. */
static void blend_attributes(void)
{
    attribute(3, 3, GL_FLOAT, sizeof(Vertex), offsetof(Vertex, position));
    attribute(4, 3, GL_FLOAT, sizeof(Vertex), offsetof(Vertex, normal));
}

int st_mesh(int id, const int64_t *vertices, int count)
{
    Vertex *made = malloc((count + 1) * sizeof *made);
    Mesh *grown = realloc(meshes, (id + 1) * sizeof *meshes);
    if (grown) meshes = grown;
    if (!made || !grown) {
        free(made);
        return st_fail("no memory for a mesh");
    }

    for (int i = 0; i < count; i++) {
        for (int axis = 0; axis < 3; axis++) made[i].position[axis] = vertices[i * 4 + axis] / 1000.0f;
        unpack(made[i].color, vertices[i * 4 + 3]);
    }
    for (int i = 0; i + 2 < count; i += 3) face(made + i);

    Mesh mesh = {0, 0, count, id};
    glGenVertexArrays(1, &mesh.array);
    glBindVertexArray(mesh.array);
    glGenBuffers(1, &mesh.buffer);
    glBindBuffer(GL_ARRAY_BUFFER, mesh.buffer);
    glBufferData(GL_ARRAY_BUFFER, count * sizeof *made, made, GL_STATIC_DRAW);
    attribute(0, 3, GL_FLOAT, sizeof(Vertex), offsetof(Vertex, position));
    attribute(1, 3, GL_FLOAT, sizeof(Vertex), offsetof(Vertex, normal));
    attribute(2, 4, GL_UNSIGNED_BYTE, sizeof(Vertex), offsetof(Vertex, color));
    blend_attributes();
    free(made);
    meshes[id] = mesh;
    mesh_count = id + 1;
    return 1;
}

static void flush(void)
{
    if (!batched) return;

    glDisable(GL_DEPTH_TEST);
    glDisable(GL_CULL_FACE);
    glUseProgram(flat_program);
    glBindTexture(GL_TEXTURE_2D, atlas);
    glBindVertexArray(flat_array);
    glBindBuffer(GL_ARRAY_BUFFER, flat_buffer);
    glBufferData(GL_ARRAY_BUFFER, batched * sizeof *batch, batch, GL_STREAM_DRAW);
    glDrawArrays(GL_TRIANGLES, 0, batched);
    batched = 0;
}

static void corner(float x, float y, float u, float v, int64_t color)
{
    Corner *made = &batch[batched++];
    made->x = x;
    made->y = y;
    made->u = u;
    made->v = v;
    unpack(made->color, color);
}

static void flat(float x, float y, float w, float h, float u0, float v0, float u1, float v1, int64_t color)
{
    if (batched + 6 > BATCH) flush();
    corner(x, y, u0, v0, color);
    corner(x, y + h, u0, v1, color);
    corner(x + w, y + h, u1, v1, color);
    corner(x, y, u0, v0, color);
    corner(x + w, y + h, u1, v1, color);
    corner(x + w, y, u1, v0, color);
}

static void draw_sprite(const int64_t *c)
{
    if (c[0] < 0 || c[0] >= sprite_count) return;

    Sprite s = sprites[c[0]];
    float u0 = s.x, v0 = s.y, u1 = s.x + s.w, v1 = s.y + s.h, swap;
    if (c[3] & FLIP_X) swap = u0, u0 = u1, u1 = swap;
    if (c[3] & FLIP_Y) swap = v0, v0 = v1, v1 = swap;
    flat(c[1], c[2], s.w * c[5], s.h * c[5], u0, v0, u1, v1, c[4]);
}

/* Matrices are in columns, as OpenGL has them. */
static void multiply(float *out, const float *a, const float *b)
{
    for (int column = 0; column < 4; column++)
        for (int row = 0; row < 4; row++) {
            float sum = 0;
            for (int i = 0; i < 4; i++) sum += a[i * 4 + row] * b[column * 4 + i];
            out[column * 4 + row] = sum;
        }
}

static void unit(float *v)
{
    float length = sqrtf(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
    for (int i = 0; i < 3; i++) v[i] = length > 0 ? v[i] / length : 0;
}

static void cross(float *out, const float *a, const float *b)
{
    out[0] = a[1] * b[2] - a[2] * b[1];
    out[1] = a[2] * b[0] - a[0] * b[2];
    out[2] = a[0] * b[1] - a[1] * b[0];
}

static void look(const int64_t *c, float aspect)
{
    float eye[3], ahead[3], side[3], up[3] = {0, 1, 0}, above[3];
    for (int i = 0; i < 3; i++) {
        eye[i] = c[i] / 1000.0f;
        ahead[i] = c[i + 3] / 1000.0f - eye[i];
    }
    unit(ahead);
    if (fabsf(ahead[1]) > 0.999f) up[1] = 0, up[2] = -1; /* straight up or down */
    cross(side, ahead, up);
    unit(side);
    cross(above, side, ahead);

    float to[16] = {side[0], above[0], -ahead[0], 0, side[1], above[1], -ahead[1], 0, side[2], above[2], -ahead[2], 0, 0, 0, 0, 1};
    for (int i = 0; i < 3; i++) {
        to[12] -= side[i] * eye[i];
        to[13] -= above[i] * eye[i];
        to[14] += ahead[i] * eye[i];
    }
    float f = 1 / tanf(c[6] * 3.14159265f / 360), near = 0.1f, far = 1000;
    float lens[16] = {f / aspect, 0, 0, 0, 0, f, 0, 0, 0, 0, (far + near) / (near - far), -1, 0, 0, 2 * far * near / (near - far), 0};
    multiply(view, lens, to);
    glClear(GL_DEPTH_BUFFER_BIT);
}

static void draw_mesh(int64_t id, int64_t next, float blend, const int64_t *c)
{
    if (id < 0 || id >= mesh_count || next < 0 || next >= mesh_count) return;

    float x = c[3] / 1000.0f, y = c[4] / 1000.0f, z = c[5] / 1000.0f, s = c[6] / 1000.0f;
    float cx = cosf(x), sx = sinf(x), cy = cosf(y), sy = sinf(y), cz = cosf(z), sz = sinf(z);
    float model[16] = {
        s * cz * cy, s * sz * cy, s * -sy, 0,
        s * (cz * sy * sx - sz * cx), s * (sz * sy * sx + cz * cx), s * cy * sx, 0,
        s * (cz * sy * cx + sz * sx), s * (sz * sy * cx - cz * sx), s * cy * cx, 0,
        c[0] / 1000.0f, c[1] / 1000.0f, c[2] / 1000.0f, 1};

    flush();
    glEnable(GL_DEPTH_TEST);
    glEnable(GL_CULL_FACE);
    glUseProgram(solid_program);
    glUniformMatrix4fv(solid_view, 1, GL_FALSE, view);
    glUniformMatrix4fv(solid_model, 1, GL_FALSE, model);
    glUniform1f(solid_blend, blend);
    Mesh *mesh = &meshes[id];
    glBindVertexArray(mesh->array);
    if (blend > 0 && mesh->next != next) {
        glBindBuffer(GL_ARRAY_BUFFER, meshes[next].buffer);
        blend_attributes();
        mesh->next = (int)next;
    }
    glDrawArrays(GL_TRIANGLES, 0, blend > 0 ? SDL_min(mesh->count, meshes[next].count) : mesh->count);
}

static void clear(int64_t color)
{
    uint8_t c[4];
    batched = 0; /* it would be covered */
    unpack(c, color);
    glClearColor(c[0] / 255.0f, c[1] / 255.0f, c[2] / 255.0f, 1);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
}

/* The picture keeps its shape in the middle of the window, in whole pixels when there is room. */
static void fit(int width, int height, int window_width, int window_height)
{
    float scale = SDL_min(window_width / (float)width, window_height / (float)height);
    if (scale >= 2) scale = floorf(scale);
    int w = (int)(width * scale), h = (int)(height * scale), x = (window_width - w) / 2, y = (window_height - h) / 2;
    glDisable(GL_SCISSOR_TEST);
    clear(0);
    glEnable(GL_SCISSOR_TEST);
    glScissor(x, y, w, h);
    glViewport(x, y, w, h);
}

void st_render(const int64_t *list, int size, int width, int height, int window_width, int window_height)
{
    fit(width, height, window_width, window_height);
    glUseProgram(flat_program);
    glUniform2f(flat_size, width, height);

    for (int at = 0; at < size;) {
        const int64_t *c = list + at + 1;
        switch (list[at]) {
        case CLEAR: clear(c[0]); at += 2; break;
        case RECT: flat(c[0], c[1], c[2], c[3], 1, 1, 2, 2, c[4]); at += 6; break;
        case SPRITE: draw_sprite(c); at += 7; break;
        case CAMERA: flush(); look(c, width / (float)height); at += 8; break;
        case MESH: draw_mesh(c[0], c[0], 0, c + 1); at += 9; break;
        case BLEND: draw_mesh(c[0], c[1], c[2] / 1000.0f, c + 3); at += 11; break;
        default: at = size; /* not a list from screen.rb */
        }
    }
    flush();
}

int st_render_save(const char *path, int width, int height)
{
    uint32_t *pixels = malloc((size_t)width * height * 4), *flipped = malloc((size_t)width * height * 4);
    int saved = 0;
    if (pixels && flipped) {
        glReadPixels(0, 0, width, height, GL_RGBA, GL_UNSIGNED_BYTE, pixels);
        for (int y = 0; y < height; y++) memcpy(flipped + y * width, pixels + (height - 1 - y) * width, (size_t)width * 4);
        SDL_Surface *surface = SDL_CreateSurfaceFrom(width, height, SDL_PIXELFORMAT_RGBA32, flipped, width * 4);
        if (surface) {
#ifdef SPIN_TOP_SDL2
            saved = SDL_SaveBMP(surface, path) == 0;
#else
            saved = SDL_SaveBMP(surface, path);
#endif
            SDL_DestroySurface(surface);
        }
    }
    free(pixels);
    free(flipped);
    return saved;
}
