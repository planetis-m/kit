/* No-op definitions for SDL3_ttf 3.3 APIs missing from the installed 3.2.2
 * library. They satisfy the reference link only; the probe never calls them. */
#include "compat.h"

bool TTF_SetFontCharSpacing(TTF_Font *font, int spacing) {
    (void)font;
    (void)spacing;
    return false;
}

int TTF_GetFontCharSpacing(TTF_Font *font) {
    (void)font;
    return 0;
}
