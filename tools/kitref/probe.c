/* KIT reference probe: prints one `name<TAB>value` line per pure-function probe. */
#include "kit.h"

#undef main
#include <unistd.h>
const char *hints;

static void probe_u32(const char *name, unsigned v) {
    printf("%s\t%u\n", name, v);
}

static void probe_u64(const char *name, uint64_t v) {
    printf("%s\t%llu\n", name, (unsigned long long)v);
}

static void probe_int(const char *name, int v) {
    printf("%s\t%d\n", name, v);
}

static void probe_bool(const char *name, int v) {
    printf("%s\t%d\n", name, v ? 1 : 0);
}

static void probe_str(const char *name, const char *v) {
    printf("%s\t%s\n", name, strvalid(v));
}

static void probe_float(const char *name, float v) {
    printf("%s\t%.9g\n", name, (double)v);
}

static void probe_hex(const char *s) {
    char buf[32] = {0};
    char name[128] = {0};
    SDL_strlcpy(buf, s, sizeof buf);
    SDL_snprintf(name, sizeof name, "color.hex(%s)", s);
    probe_u32(name, color.hex(buf));
}

static void probe_match(int insensitive, const char *s, const char *pat) {
    char name[256] = {0};
    SDL_snprintf(name, sizeof name, "%s(\"%s\",\"%s\")",
                 insensitive ? "strmatchi" : "strmatch", s, pat);
    probe_int(name, insensitive ? string.matchi(s, pat) : string.match(s, pat));
}

static void probe_count(const char *s, char ch) {
    char name[256] = {0};
    SDL_snprintf(name, sizeof name, "strcnt(\"%s\",'%c')", s, ch);
    probe_int(name, string.count(s, ch));
}

static void probe_hash(const char *s) {
    char name[256] = {0};
    SDL_snprintf(name, sizeof name, "hash(\"%s\")", s);
    probe_u64(name, string.hash(s));
}

static void probe_color_queries(void) {
    probe_hex("#abc");
    probe_hex("#abcd");
    probe_hex("#123456");
    probe_hex("#12345678");
    probe_hex("");
    probe_hex("rgb");
    probe_hex("#12");
    probe_hex("#12345");
    probe_hex("#1234567");
    probe_hex("#ggg");

    const unsigned colors[] = { 0x00000000u, 0x11223344u, 0xFF4D2DD3u, 0xFFFFFFFFu };
    const char *names[] = { "0x00000000", "0x11223344", "0xFF4D2DD3", "0xFFFFFFFF" };
    for (int i = 0; i < 4; ++i) {
        char name[64] = {0};
        SDL_snprintf(name, sizeof name, "color.r(%s)", names[i]);
        probe_u32(name, color.r(colors[i]));
        SDL_snprintf(name, sizeof name, "color.g(%s)", names[i]);
        probe_u32(name, color.g(colors[i]));
        SDL_snprintf(name, sizeof name, "color.b(%s)", names[i]);
        probe_u32(name, color.b(colors[i]));
        SDL_snprintf(name, sizeof name, "color.a(%s)", names[i]);
        probe_u32(name, color.a(colors[i]));
    }
}

static void probe_color_grid(void) {
    const int hs[] = { 0, 43, 86, 170, 255 };
    const int ss[] = { 0, 128, 255 };
    const int vs[] = { 0, 128, 255 };
    for (int hi = 0; hi < 5; ++hi) {
        for (int si = 0; si < 3; ++si) {
            for (int vi = 0; vi < 3; ++vi) {
                int h = hs[hi], s = ss[si], v = vs[vi];
                char name[96] = {0};
                SDL_snprintf(name, sizeof name, "color.hsv(%d,%d,%d)", h, s, v);
                probe_u32(name, color.hsv((float)h, (float)s, (float)v));
                SDL_snprintf(name, sizeof name, "color.hsva(%d,%d,%d,128)", h, s, v);
                probe_u32(name, color.hsva((float)h, (float)s, (float)v, 128.f));
            }
        }
    }

    const int cs[] = { 0, 127, 255 };
    for (int ri = 0; ri < 3; ++ri) {
        for (int gi = 0; gi < 3; ++gi) {
            for (int bi = 0; bi < 3; ++bi) {
                int r = cs[ri], g = cs[gi], b = cs[bi];
                char name[96] = {0};
                SDL_snprintf(name, sizeof name, "color.rgb(%d,%d,%d)", r, g, b);
                probe_u32(name, color.rgb((float)r, (float)g, (float)b));
                SDL_snprintf(name, sizeof name, "color.rgba(%d,%d,%d,128)", r, g, b);
                probe_u32(name, color.rgba((float)r, (float)g, (float)b, 128.f));
            }
        }
    }
    probe_u32("color.rgb(127.5,63.25,255)", color.rgb(127.5f, 63.25f, 255.f));
    probe_u32("color.rgba(127.5,63.25,255,64.5)", color.rgba(127.5f, 63.25f, 255.f, 64.5f));
    probe_u32("color.rgba(255,128,0,0)", color.rgba(255.f, 128.f, 0.f, 0.f));
    probe_u32("color.rgba(255,128,0,255)", color.rgba(255.f, 128.f, 0.f, 255.f));
}

static void probe_constants(void) {
    probe_u32("KIT_BLACK", KIT_BLACK);
    probe_u32("KIT_GRAY1", KIT_GRAY1);
    probe_u32("KIT_GRAY2", KIT_GRAY2);
    probe_u32("KIT_WHITE", KIT_WHITE);
    probe_u32("KIT_NAVY", KIT_NAVY);
    probe_u32("KIT_PURPLE", KIT_PURPLE);
    probe_u32("KIT_TEAL", KIT_TEAL);
    probe_u32("KIT_BROWN", KIT_BROWN);
    probe_u32("KIT_BLUE", KIT_BLUE);
    probe_u32("KIT_RED", KIT_RED);
    probe_u32("KIT_GREEN", KIT_GREEN);
    probe_u32("KIT_ORANGE", KIT_ORANGE);
    probe_u32("KIT_CYAN", KIT_CYAN);
    probe_u32("KIT_PINK", KIT_PINK);
    probe_u32("KIT_AQUA", KIT_AQUA);
    probe_u32("KIT_YELLOW", KIT_YELLOW);
}

static void probe_strings(void) {
    struct { const char *s, *pat; } cases[] = {
        { "", "*" }, { "", "" }, { "", "?" },
        { "abc", "abc" }, { "abc", "a?c" }, { "a.c", "a?c" },
        { "abc", "a*c" }, { "abc", "*" }, { "abc", "*b*" },
        { "abc", "a**c" }, { "abc", "ab" }, { "ab", "abc" },
        { "abc", "a?d" }, { "abc", "a*d" }, { "abc", "abc*" },
        { "abc", "*abc" }, { "AbC", "abc" }, { "AbC", "a?c" },
        { "a.c", "a.c" }, { "aXc", "a.c" }, { "abc", "A*C" },
        { "abc", "a.c" },
    };
    for (unsigned i = 0; i < sizeof cases / sizeof cases[0]; ++i) {
        probe_match(0, cases[i].s, cases[i].pat);
        probe_match(1, cases[i].s, cases[i].pat);
    }

    probe_count("banana", 'a');
    probe_count("", 'a');
    probe_count("a,b,,c", ',');
    probe_count("aaaa", 'a');

    probe_hash("");
    probe_hash("a");
    probe_hash("hello");
    probe_hash("KIT");
    probe_hash("#rgb");
}

static void probe_endian(void) {
    probe_bool("endian.big", endian.big());
    probe_bool("endian.little", endian.little());
    probe_u32("endian.swap16(0x1234)", endian.swap16(0x1234u));
    probe_u32("endian.swap32(0x12345678)", endian.swap32(0x12345678u));
    probe_u64("endian.swap64(0x0102030405060708)", endian.swap64(0x0102030405060708ull));
    probe_float("endian.swapf(1)", endian.swapf(1.0f));
    probe_float("endian.swapf(0)", endian.swapf(0.0f));
    probe_float("endian.swapf(-2.5)", endian.swapf(-2.5f));
}

static void probe_ease(void) {
    const char *names[] = {
        "zero", "one", "linear",
        "out.sine", "out.quad", "out.cubic", "out.quart", "out.quint",
        "out.expo", "out.circ", "out.back", "out.elastic", "out.bounce",
        "in.sine", "in.quad", "in.cubic", "in.quart", "in.quint",
        "in.expo", "in.circ", "in.back", "in.elastic", "in.bounce",
        "inout.sine", "inout.quad", "inout.cubic", "inout.quart", "inout.quint",
        "inout.expo", "inout.circ", "inout.back", "inout.elastic", "inout.bounce",
        "inout.perlin",
    };
    for (unsigned i = 0; i < sizeof names / sizeof names[0]; ++i) {
        for (int tenth = 0; tenth <= 10; ++tenth) {
            float t = (float)tenth / 10.0f;
            char line[128] = {0};
            SDL_snprintf(line, sizeof line, "ease.ping(%s,%d)", names[i], tenth);
            probe_float(line, ease.ping(t, names[i]));
        }
    }
}

static void probe_json(void) {
    const char *doc =
        "{\"abc\": 42.5, \"integer\": 256, \"hello\": \"world\", \"nullv\": null, "
        "\"children\": {\"a\": 1, \"b\": 2, \"c\": 3}, "
        "\"array\": [1, 2, -3, 4, 5]}";
    probe_bool("json.push", json.push(doc));
    probe_bool("json.node(/children/a)", json.node("/children/a") != NULL);
    probe_int("json.integer(/integer)", json.integer("/integer"));
    probe_float("json.floating(/abc)", (float)json.floating("/abc"));
    probe_float("json.floating(/integer)", (float)json.floating("/integer"));
    probe_str("json.str(/hello)", json.string("/hello"));
    probe_str("json.str(/nullv)", json.string("/nullv"));
    probe_int("json.count(/children)", json.count("/children"));
    probe_int("json.count(/array)", json.count("/array"));
    probe_int("json.integer(/array[2])", json.integer("/array[2]"));
    probe_int("json.integer(/children.b)", json.integer("/children.b"));
    probe_int("json.integer(/children[c])", json.integer("/children[c]"));
    probe_int("json.integer(/missing)", json.integer("/missing"));
    probe_bool("json.node(/missing)", json.node("/missing") != NULL);
    probe_bool("json.pop", json.pop());
    probe_bool("json.pop_empty", json.pop());
}

static void probe_xml(void) {
    const char *doc =
        "<person created=\"2006-11-11T19:23\" modified=\"2006-12-31T23:59\">"
        "<firstName>Robert</firstName>"
        "<lastName>Smith</lastName>"
        "<address type=\"home\">"
        "<street>12345 Sixth Ave</street>"
        "<city>Anytown</city>"
        "<state>CA</state>"
        "<postalCode>98765-4321</postalCode>"
        "</address>"
        "<answer>42</answer><ratio>3.5</ratio>"
        "</person>";
    probe_bool("xml.push", xml.push(doc) != 0);
    probe_str("xml.str(/person/firstName/$)", xml.string("/person/firstName/$"));
    probe_str("xml.str(/person/address/@type)", xml.string("/person/address/@type"));
    probe_str("xml.str(/person/address/city/$)", xml.string("/person/address/city/$"));
    probe_u32("xml.count(/person)", xml.count("/person"));
    probe_int("xml.integer(/person/answer/$)", xml.integer("/person/answer/$"));
    probe_float("xml.floating(/person/ratio/$)", (float)xml.floating("/person/ratio/$"));
    probe_str("xml.str(/person/missing/$)", xml.string("/person/missing/$"));
    xml.pop();
}

static void probe_args(void) {
    probe_u32("os.argc", os.argc());
    probe_str("os.argv(1)", os.argv(1));
    probe_str("os.arg(--flag)", os.arg("--flag"));
    probe_str("os.arg(--missing)", os.arg("--missing"));
    probe_str("os.arg(--key=default)", os.arg("--key=default"));
    probe_str("os.arg(--key)", os.arg("--key"));
    probe_str("os.arg(--test=yes)", os.arg("--test=yes"));
    probe_str("os.arg(--plain=fallback)", os.arg("--plain=fallback"));
    probe_str("os.arg(--empty=fallback)", os.arg("--empty=fallback"));
    probe_str("os.arg(--empty)", os.arg("--empty"));
}

int main(int argc, char **argv) {
    (void)argc;
    (void)argv;
    probe_color_queries();
    probe_color_grid();
    probe_constants();
    probe_strings();
    probe_endian();
    probe_ease();
    probe_json();
    probe_xml();
    probe_args();
    /* KIT registers an atexit ANSI reset; skip it so output is only probe lines. */
    fflush(stdout);
    _exit(0);
}
