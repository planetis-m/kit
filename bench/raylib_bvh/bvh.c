/*
 * Morton BVH collision benchmark, C + raylib port of demos/demo11_bvh.nim.
 *
 * Same boxes, RNG, Morton-code BVH build, collision query, camera,
 * projection and HUD statistics as the Nimony demo.
 */

#define _POSIX_C_SOURCE 200809L

#include "raylib.h"
#include "rlgl.h"
#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

/* ------------------------------------------------------------- */
/* Constants                                                     */

#define BOX_COUNT 10000
#define WORLD_SIZE 100.0f
#define MIN_BOX_SIZE 0.5f
#define MAX_BOX_SIZE 3.0f
#define MAX_SPEED 0.3f

#define WINDOW_W 1280
#define WINDOW_H 720

#define WARMUP_FRAMES 60
#define BENCH_FRAMES 600

/* kit dd's per-frame line capacity: edge submissions stop here. */
#define DD_LINE_CAPACITY 65536
#define EDGES_PER_BOX 12

/* ------------------------------------------------------------- */
/* Monotonic clock                                               */

static int64_t now_ns(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
}

/* ------------------------------------------------------------- */
/* RNG: std/random xoroshiro128+ default generator               */

typedef struct {
    uint64_t a0, a1;
} Rand;

static Rand rng_state;

static uint64_t rotl64(uint64_t x, unsigned k)
{
    return (x << k) | (x >> (64u - k));
}

static uint64_t rand_next(Rand *r)
{
    uint64_t s0 = r->a0;
    uint64_t s1 = r->a1;
    uint64_t result = s0 + s1;
    s1 ^= s0;
    r->a0 = rotl64(s0, 55) ^ s1 ^ (s1 << 14);
    r->a1 = rotl64(s1, 36);
    return result;
}

static void skip_random_numbers(Rand *r)
{
    static const uint64_t helper[2] = {
        0xbeac0467eba5facbULL, 0xd86b048b86aa9922ULL
    };
    uint64_t s0 = 0;
    uint64_t s1 = 0;
    for (int i = 0; i < 2; i++) {
        for (int b = 0; b < 64; b++) {
            if ((helper[i] & (1ULL << b)) != 0ULL) {
                s0 ^= r->a0;
                s1 ^= r->a1;
            }
            (void)rand_next(r);
        }
    }
    r->a0 = s0;
    r->a1 = s1;
}

static Rand init_rand(int64_t seed)
{
    int64_t s = seed != 0 ? seed : 2147483647LL;
    Rand r = { (uint64_t)(s >> 16), (uint64_t)(s & 0xffff) };
    skip_random_numbers(&r);
    (void)rand_next(&r);
    return r;
}

static double rand_float(double max)
{
    uint64_t x = rand_next(&rng_state);
    return ((double)x / (double)(uint64_t)18446744073709551615ULL) * max;
}

static float frand(void)
{
    return (float)rand_float(1.0);
}

/* ------------------------------------------------------------- */
/* Math helpers                                                  */

static float fminf2(float a, float b)
{
    return a < b ? a : b;
}

static float fmaxf2(float a, float b)
{
    return a > b ? a : b;
}

/* ------------------------------------------------------------- */
/* Morton code (30-bit, 10 bits per axis)                        */

static uint32_t expand_bits(uint32_t v)
{
    uint32_t x = v;
    x = (x * 0x00010001u) & 0xFF0000FFu;
    x = (x * 0x00000101u) & 0x0F00F00Fu;
    x = (x * 0x00000011u) & 0xC30C30C3u;
    x = (x * 0x00000005u) & 0x49249249u;
    return x;
}

static uint32_t morton3(float x, float y, float z)
{
    float fx = (x + WORLD_SIZE * 0.5f) / WORLD_SIZE;
    float fy = (y + WORLD_SIZE * 0.5f) / WORLD_SIZE;
    float fz = (z + WORLD_SIZE * 0.5f) / WORLD_SIZE;

    fx = fminf2(fmaxf2(fx, 0.0f), 1.0f);
    fy = fminf2(fmaxf2(fy, 0.0f), 1.0f);
    fz = fminf2(fmaxf2(fz, 0.0f), 1.0f);

    uint32_t xi = (uint32_t)(fx * 1023.0f);
    uint32_t yi = (uint32_t)(fy * 1023.0f);
    uint32_t zi = (uint32_t)(fz * 1023.0f);
    if (xi > 1023) xi = 1023;
    if (yi > 1023) yi = 1023;
    if (zi > 1023) zi = 1023;

    return expand_bits(xi) | (expand_bits(yi) << 1) |
        (expand_bits(zi) << 2);
}

/* ------------------------------------------------------------- */
/* AABB                                                          */

typedef struct {
    float minx, miny, minz, maxx, maxy, maxz;
} AABB;

static bool aabb_intersect(AABB a, AABB b)
{
    return a.minx <= b.maxx && a.maxx >= b.minx &&
        a.miny <= b.maxy && a.maxy >= b.miny &&
        a.minz <= b.maxz && a.maxz >= b.minz;
}

static AABB aabb_merge(AABB a, AABB b)
{
    AABB r;
    r.minx = fminf2(a.minx, b.minx);
    r.miny = fminf2(a.miny, b.miny);
    r.minz = fminf2(a.minz, b.minz);
    r.maxx = fmaxf2(a.maxx, b.maxx);
    r.maxy = fmaxf2(a.maxy, b.maxy);
    r.maxz = fmaxf2(a.maxz, b.maxz);
    return r;
}

/* ------------------------------------------------------------- */
/* Box                                                           */

typedef struct {
    float px, py, pz;
    float vx, vy, vz;
    float w, h, d;
    bool colliding;
} Box;

static void box_init(Box *b)
{
    b->w = (MIN_BOX_SIZE + frand() * (MAX_BOX_SIZE - MIN_BOX_SIZE)) * 0.5f;
    b->h = (MIN_BOX_SIZE + frand() * (MAX_BOX_SIZE - MIN_BOX_SIZE)) * 0.5f;
    b->d = (MIN_BOX_SIZE + frand() * (MAX_BOX_SIZE - MIN_BOX_SIZE)) * 0.5f;

    b->px = (frand() - 0.5f) * WORLD_SIZE;
    b->py = (frand() - 0.5f) * WORLD_SIZE;
    b->pz = (frand() - 0.5f) * WORLD_SIZE;

    b->vx = (frand() - 0.5f) * MAX_SPEED * 2.0f;
    b->vy = (frand() - 0.5f) * MAX_SPEED * 2.0f;
    b->vz = (frand() - 0.5f) * MAX_SPEED * 2.0f;

    b->colliding = false;
}

static AABB box_aabb(const Box *b)
{
    AABB r;
    r.minx = b->px - b->w;
    r.maxx = b->px + b->w;
    r.miny = b->py - b->h;
    r.maxy = b->py + b->h;
    r.minz = b->pz - b->d;
    r.maxz = b->pz + b->d;
    return r;
}

static void box_update(Box *b)
{
    b->px += b->vx;
    b->py += b->vy;
    b->pz += b->vz;

    float lim = WORLD_SIZE * 0.5f - b->w;
    if (b->px > lim) {
        b->vx = -fabsf(b->vx);
        b->px = lim;
    }
    if (b->px < -lim) {
        b->vx = fabsf(b->vx);
        b->px = -lim;
    }
    lim = WORLD_SIZE * 0.5f - b->h;
    if (b->py > lim) {
        b->vy = -fabsf(b->vy);
        b->py = lim;
    }
    if (b->py < -lim) {
        b->vy = fabsf(b->vy);
        b->py = -lim;
    }
    lim = WORLD_SIZE * 0.5f - b->d;
    if (b->pz > lim) {
        b->vz = -fabsf(b->vz);
        b->pz = lim;
    }
    if (b->pz < -lim) {
        b->vz = fabsf(b->vz);
        b->pz = -lim;
    }

    b->colliding = false;
}

/* ------------------------------------------------------------- */
/* BVH (flat array, 2*N-1 nodes for N leaves)                    */

typedef struct {
    AABB aabb;
    int left, right;
    int box_id;
} BVHNode;

typedef struct {
    int id;
    uint32_t code;
} SortItem;

static int cmp_sort_item(SortItem a, SortItem b)
{
    if (a.code < b.code) return -1;
    if (a.code > b.code) return 1;
    return 0;
}

/* Same stable iterative mergesort as std/algorithm.sort in Nimony. */
static void merge_alt(SortItem *a, SortItem *b, int lo, int m, int hi)
{
    if (cmp_sort_item(a[m], a[m + 1]) <= 0) return;

    int j = lo;
    int bb = 0;
    while (j <= m) {
        SortItem tmp = b[bb];
        b[bb] = a[j];
        a[j] = tmp;
        bb++;
        j++;
    }
    int i = 0;
    int k = lo;
    while (k < j && j <= hi) {
        if (cmp_sort_item(b[i], a[j]) <= 0) {
            SortItem tmp = a[k];
            a[k] = b[i];
            b[i] = tmp;
            i++;
        } else {
            SortItem tmp = a[k];
            a[k] = a[j];
            a[j] = tmp;
            j++;
        }
        k++;
    }
    while (k < j) {
        SortItem tmp = a[k];
        a[k] = b[i];
        b[i] = tmp;
        k++;
        i++;
    }
}

static void sort_items(SortItem *a, int n)
{
    if (n < 2) return;
    SortItem *b = (SortItem *)malloc((size_t)(n / 2) * sizeof(SortItem));
    if (b == NULL) return;

    int s = 1;
    while (s < n) {
        int m = n - 1 - s;
        while (m >= 0) {
            int lo = m - s + 1;
            if (lo < 0) lo = 0;
            int hi = m + s;
            merge_alt(a, b, lo, m, hi);
            m -= s * 2;
        }
        s *= 2;
    }
    free(b);
}

static int bvh_build_rec(BVHNode *pool, int *next, const SortItem *list,
    int begin, int end, const Box *boxes)
{
    int idx = (*next)++;
    if (begin == end) {
        int bid = list[begin].id;
        pool[idx].aabb = box_aabb(&boxes[bid]);
        pool[idx].left = -1;
        pool[idx].right = -1;
        pool[idx].box_id = bid;
        return idx;
    } else {
        int mid = (begin + end) / 2;
        int l = bvh_build_rec(pool, next, list, begin, mid, boxes);
        int r = bvh_build_rec(pool, next, list, mid + 1, end, boxes);

        pool[idx].aabb = aabb_merge(pool[l].aabb, pool[r].aabb);
        pool[idx].left = l;
        pool[idx].right = r;
        pool[idx].box_id = -1;
        return idx;
    }
}

static int bvh_build(BVHNode *pool, SortItem *scratch,
    const Box *boxes, int n)
{
    for (int i = 0; i < n; i++) {
        scratch[i].id = i;
        scratch[i].code = morton3(boxes[i].px, boxes[i].py, boxes[i].pz);
    }
    sort_items(scratch, n);
    int next = 0;
    return bvh_build_rec(pool, &next, scratch, 0, n - 1, boxes);
}

/* ------------------------------------------------------------- */
/* Collision traversal                                           */

static long long g_check_count = 0;

static void find_collisions(int query_id, AABB query_aabb, int node_idx,
    const BVHNode *pool, const Box *boxes, bool *colliding_flags)
{
    const BVHNode *node = &pool[node_idx];

    if (aabb_intersect(query_aabb, node->aabb)) {
        if (node->left == -1) {
            g_check_count++;
            if (node->box_id != query_id) {
                AABB other = box_aabb(&boxes[node->box_id]);
                if (aabb_intersect(query_aabb, other)) {
                    colliding_flags[query_id] = true;
                    colliding_flags[node->box_id] = true;
                }
            }
        } else {
            find_collisions(query_id, query_aabb, node->left, pool, boxes,
                colliding_flags);
            find_collisions(query_id, query_aabb, node->right, pool, boxes,
                colliding_flags);
        }
    }
}

/* ------------------------------------------------------------- */
/* Camera projection matching kit's dd default state              */

static Matrix kit_projection(float fovYDeg, float aspect, float nearZ,
    float farZ)
{
    /* ddcore.perspective uses a double tan() then stores float32 values. */
    float angle = fovYDeg * (3.14159265f / 180.0f) * 0.5f;
    float f = (float)(1.0 / tan((double)angle));
    Matrix m;
    memset(&m, 0, sizeof(m));
    m.m0 = f / aspect;
    m.m5 = f;
    m.m10 = (farZ + nearZ) / (nearZ - farZ);
    m.m11 = -1.0f;
    m.m14 = (2.0f * farZ * nearZ) / (nearZ - farZ);
    return m;
}

/* ------------------------------------------------------------- */
/* Benchmark statistics                                          */

static double bench_build[BENCH_FRAMES];
static double bench_check[BENCH_FRAMES];
static double bench_render[BENCH_FRAMES];
static double bench_frame[BENCH_FRAMES];

static double mean_of(const double *s, int n)
{
    double total = 0.0;
    for (int i = 0; i < n; i++) total += s[i];
    return total / (double)n;
}

static int cmp_double(const void *pa, const void *pb)
{
    double a = *(const double *)pa;
    double b = *(const double *)pb;
    if (a < b) return -1;
    if (a > b) return 1;
    return 0;
}

static double median_of(double *s, int n)
{
    qsort(s, (size_t)n, sizeof(double), cmp_double);
    if ((n % 2) != 0) return s[n / 2];
    return (s[n / 2 - 1] + s[n / 2]) * 0.5;
}

static void print_bench(void)
{
    double buildAvg = mean_of(bench_build, BENCH_FRAMES);
    double checkAvg = mean_of(bench_check, BENCH_FRAMES);
    double renderAvg = mean_of(bench_render, BENCH_FRAMES);
    double frameAvg = mean_of(bench_frame, BENCH_FRAMES);
    double buildMed = median_of(bench_build, BENCH_FRAMES);
    double checkMed = median_of(bench_check, BENCH_FRAMES);
    double renderMed = median_of(bench_render, BENCH_FRAMES);
    double frameMed = median_of(bench_frame, BENCH_FRAMES);

    printf("bench frames=%d warmup=%d\n", BENCH_FRAMES, WARMUP_FRAMES);
    printf("build_ms avg=%.4f median=%.4f\n", buildAvg, buildMed);
    printf("check_ms avg=%.4f median=%.4f\n", checkAvg, checkMed);
    printf("render_ms avg=%.4f median=%.4f\n", renderAvg, renderMed);
    printf("frame_ms avg=%.4f median=%.4f\n", frameAvg, frameMed);
}

/* ------------------------------------------------------------- */
/* Main                                                          */

int main(void)
{
    rng_state = init_rand(0x69B4C98CLL);

    SetTraceLogLevel(LOG_ERROR);
    InitWindow(WINDOW_W, WINDOW_H, "Morton BVH (raylib)");
    if (!IsWindowReady()) {
        fprintf(stderr, "InitWindow failed\n");
        return 1;
    }
    SetTargetFPS(0);

    Box *boxes = (Box *)malloc((size_t)BOX_COUNT * sizeof(Box));
    int bvh_pool_size = 2 * BOX_COUNT;
    BVHNode *bvh_pool = (BVHNode *)malloc((size_t)bvh_pool_size * sizeof(BVHNode));
    SortItem *scratch = (SortItem *)malloc((size_t)BOX_COUNT * sizeof(SortItem));
    bool *colliding_flags = (bool *)malloc((size_t)BOX_COUNT * sizeof(bool));
    if (boxes == NULL || bvh_pool == NULL || scratch == NULL ||
        colliding_flags == NULL) {
        fprintf(stderr, "out of memory\n");
        return 1;
    }

    for (int i = 0; i < BOX_COUNT; i++) box_init(&boxes[i]);
    memset(colliding_flags, 0, (size_t)BOX_COUNT * sizeof(bool));

    Camera3D camera = { 0 };
    camera.position = (Vector3){ 5.0f, 4.0f, 5.0f };
    camera.target = (Vector3){ 0.0f, 0.0f, 0.0f };
    camera.up = (Vector3){ 0.0f, 1.0f, 0.0f };
    camera.fovy = 60.0f;
    camera.projection = CAMERA_PERSPECTIVE;

    Matrix proj = kit_projection(60.0f, 1.0f, 0.1f, 1000.0f);

    int fps = 0;
    int64_t fps_tick = now_ns() / 1000000LL;
    int64_t fps_frames = 0;
    int collision_count = 0;
    double build_ms = 0.0;
    double check_ms = 0.0;
    double render_ms = 0.0;
    long long bvh_checks = 0;

    int max_edges = BOX_COUNT * EDGES_PER_BOX;
    int draw_edges = DD_LINE_CAPACITY < max_edges
        ? DD_LINE_CAPACITY : max_edges;
    int draw_full_boxes = draw_edges / EDGES_PER_BOX;
    int draw_partial_edges = draw_edges % EDGES_PER_BOX;
    int draw_partial_boxes = draw_partial_edges > 0 ? 1 : 0;
    int draw_boxes = draw_full_boxes + draw_partial_boxes;

    int total_frames = WARMUP_FRAMES + BENCH_FRAMES;
    for (int frame = 1; frame <= total_frames; frame++) {
        int64_t frame_start = now_ns();

        if (frame == 1) {
            printf("frame 1 window: %dx%d\n", GetScreenWidth(), GetScreenHeight());
            printf("frame 1 output: %dx%d highdpi=%d\n",
                GetRenderWidth(), GetRenderHeight(),
                IsWindowState(FLAG_WINDOW_HIGHDPI) ? 1 : 0);
            printf("frame 1 projection: fovy=%.1f aspect=%.1f near=%.1f far=%.1f\n",
                camera.fovy, 1.0f, 0.1f, 1000.0f);
            printf("frame 1 camera: pos=(%.1f,%.1f,%.1f) target=(%.1f,%.1f,%.1f) up=(%.1f,%.1f,%.1f)\n",
                camera.position.x, camera.position.y, camera.position.z,
                camera.target.x, camera.target.y, camera.target.z,
                camera.up.x, camera.up.y, camera.up.z);
            fflush(stdout);
        }

        /* ---- Update boxes ---- */
        for (int i = 0; i < BOX_COUNT; i++) box_update(&boxes[i]);
        for (int i = 0; i < BOX_COUNT; i++) colliding_flags[i] = false;

        /* ---- Build BVH ---- */
        int64_t t0 = now_ns();
        int root = bvh_build(bvh_pool, scratch, boxes, BOX_COUNT);
        int64_t t1 = now_ns();
        build_ms = (double)(t1 - t0) * 1e-6;

        /* ---- Collision detection ---- */
        g_check_count = 0;
        int64_t t2 = now_ns();
        for (int i = 0; i < BOX_COUNT; i++) {
            find_collisions(i, box_aabb(&boxes[i]), root, bvh_pool, boxes,
                colliding_flags);
        }
        int64_t t3 = now_ns();
        check_ms = (double)(t3 - t2) * 1e-6;
        bvh_checks = g_check_count;

        collision_count = 0;
        for (int i = 0; i < BOX_COUNT; i++) {
            boxes[i].colliding = colliding_flags[i];
            if (colliding_flags[i]) collision_count++;
        }

        if (frame == 1) {
            printf("frame 1 collisions: %d\n", collision_count);
            printf("frame 1 draw: boxes=%d (full=%d partial=%d) edges=%d\n",
                draw_boxes, draw_full_boxes, draw_partial_boxes, draw_edges);
            fflush(stdout);
        }

        /* ---- FPS ---- */
        fps_frames++;
        int64_t now_ms = now_ns() / 1000000LL;
        int64_t elapsed_ms = now_ms - fps_tick;
        if (elapsed_ms >= 1000) {
            fps = (int)((fps_frames * 1000) / elapsed_ms);
            fps_frames = 0;
            fps_tick = now_ms;
        }

        /* ---- Render ---- */
        int64_t render_start = now_ns();
        BeginDrawing();
        ClearBackground((Color){ 15, 15, 20, 255 });

        BeginMode3D(camera);
        rlSetMatrixProjection(proj);
        for (int i = 0; i < draw_full_boxes; i++) {
            const Box *b = &boxes[i];
            Color c = b->colliding
                ? (Color){ 140, 15, 0, 255 }
                : (Color){ 16, 180, 20, 255 };
            DrawCubeWires((Vector3){ b->px, b->py, b->pz },
                b->w * 2.0f, b->h * 2.0f, b->d * 2.0f, c);
        }
        if (draw_partial_edges > 0) {
            /* ddcore.aabb's first four edges (bottom face, y = miny),
               matching the lines kept before DD_LINE_CAPACITY is hit. */
            const Box *b = &boxes[draw_full_boxes];
            Color c = b->colliding
                ? (Color){ 140, 15, 0, 255 }
                : (Color){ 16, 180, 20, 255 };
            float mnx = b->px - b->w, mxx = b->px + b->w;
            float mny = b->py - b->h;
            float mnz = b->pz - b->d, mxz = b->pz + b->d;
            Vector3 p000 = { mnx, mny, mnz };
            Vector3 p100 = { mxx, mny, mnz };
            Vector3 p101 = { mxx, mny, mxz };
            Vector3 p001 = { mnx, mny, mxz };
            DrawLine3D(p000, p100, c);
            if (draw_partial_edges > 1) DrawLine3D(p100, p101, c);
            if (draw_partial_edges > 2) DrawLine3D(p101, p001, c);
            if (draw_partial_edges > 3) DrawLine3D(p001, p000, c);
        }
        EndMode3D();

        /* ---- HUD ---- */
        DrawRectangle(2, 2, 190, 145, BLACK);
        int hy = 10;
        char buf[128];
        DrawText("Morton BVH (release)", 8, hy, 10,
            (Color){ 230, 230, 255, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "Boxes      : %d", BOX_COUNT);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "Collisions : %d", collision_count);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "BVH build  : %.2f ms", build_ms);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "Col check  : %.2f ms", check_ms);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "Render : %.2f ms", render_ms);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "BVH checks : %lld", bvh_checks);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        snprintf(buf, sizeof(buf), "FPS        : %d", fps);
        DrawText(buf, 8, hy, 10, (Color){ 179, 230, 179, 255 });
        hy += 16;

        if (frame == 1) {
            char cwd[4096];
            if (getcwd(cwd, sizeof(cwd)) != NULL) {
                char shot[4096];
                snprintf(shot, sizeof(shot),
                    "%s/nimcache/a7-raylib/raylib_frame1.png", cwd);
                TakeScreenshot(shot);
            }
        }

        EndDrawing();
        int64_t frame_end = now_ns();
        render_ms = (double)(frame_end - render_start) * 1e-6;
        double frame_ms = (double)(frame_end - frame_start) * 1e-6;

        if (frame > WARMUP_FRAMES) {
            int idx = frame - WARMUP_FRAMES - 1;
            bench_build[idx] = build_ms;
            bench_check[idx] = check_ms;
            bench_render[idx] = render_ms;
            bench_frame[idx] = frame_ms;
        }
    }

    print_bench();

    CloseWindow();
    free(colliding_flags);
    free(scratch);
    free(bvh_pool);
    free(boxes);
    return 0;
}
