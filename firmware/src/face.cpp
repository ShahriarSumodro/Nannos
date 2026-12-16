#include "face.h"
#include <math.h>

static const char *NAMES[] = {"idle", "happy", "sad", "surprised", "thinking", "smug", "angry", "sleepy", "love", "wink", "lookDown"};

Expr exprFromName(const char *n) {
  for (uint8_t i = 0; i < sizeof(NAMES) / sizeof(*NAMES); i++)
    if (strcmp(n, NAMES[i]) == 0) return (Expr)i;
  return Expr::Idle;
}
const char *exprName(Expr e) { return NAMES[(uint8_t)e]; }

EyeStyle eyeStyleFromName(const char *n) {
  if (!strcmp(n, "pill")) return EyeStyle::Pill;
  if (!strcmp(n, "pixel")) return EyeStyle::Pixel;
  if (!strcmp(n, "sleepy")) return EyeStyle::Sleepy;
  if (!strcmp(n, "star")) return EyeStyle::Star;
  if (!strcmp(n, "heart")) return EyeStyle::Heart;
  return EyeStyle::Round;
}

uint16_t rgb565FromHex(const char *hex) {
  if (*hex == '#') hex++;
  uint32_t v = strtoul(hex, nullptr, 16);
  return ((v >> 8) & 0xF800) | ((v >> 5) & 0x07E0) | ((v >> 3) & 0x001F);
}

uint16_t eyeColorFromName(const char *n) {
  if (!strcmp(n, "amber")) return rgb565FromHex("FFB347");
  if (!strcmp(n, "lime")) return rgb565FromHex("B8FF5C");
  if (!strcmp(n, "pink")) return rgb565FromHex("FF8FD1");
  if (!strcmp(n, "white")) return rgb565FromHex("F5F7FF");
  if (!strcmp(n, "violet")) return rgb565FromHex("B79CFF");
  return rgb565FromHex("5CF2FF");
}

static uint16_t dim(uint16_t c, float k) {
  uint8_t r = ((c >> 11) & 0x1F) * k, g = ((c >> 5) & 0x3F) * k, b = (c & 0x1F) * k;
  return (r << 11) | (g << 5) | b;
}

static void heart(Arduino_GFX *g, int x, int y, int s, uint16_t c) {
  g->fillCircle(x - s * 0.45, y - s * 0.3, s * 0.48, c);
  g->fillCircle(x + s * 0.45, y - s * 0.3, s * 0.48, c);
  g->fillTriangle(x - s * 0.92, y - s * 0.15, x + s * 0.92, y - s * 0.15, x, y + s * 0.85, c);
}

static void star(Arduino_GFX *g, int x, int y, int r, uint16_t c) {
  float px[10], py[10];
  for (int i = 0; i < 10; i++) {
    float a = M_PI / 5 * i - M_PI / 2, rr = (i & 1) ? r * 0.45f : r;
    px[i] = x + cosf(a) * rr;
    py[i] = y + sinf(a) * rr;
  }
  for (int i = 0; i < 10; i++) g->fillTriangle(x, y, px[i], py[i], px[(i + 1) % 10], py[(i + 1) % 10], c);
}

static void arcStroke(Arduino_GFX *g, int x, int y, int r, int thick, float a0, float a1, uint16_t c) {
  // Arduino_GFX fillArc angles are in degrees, 0 = 3 o'clock, clockwise.
  g->fillArc(x, y, r, r - thick, a0, a1, c);
}

static void eye(Arduino_GFX *g, const FaceState &f, int x, int y, int s, int side) {
  const uint16_t c = f.color;
  const float open = 1 - f.blink;
  const int thick = s * 0.28;
  Expr e = f.expr;

  if (e == Expr::Happy || (e == Expr::Wink && side == 1)) {
    arcStroke(g, x, y + s * 0.25, s * 0.6, thick, 207, 333, c);
    return;
  }
  if (e == Expr::Love) {
    heart(g, x, y + s * 0.1, s * 1.05, c);
    return;
  }
  if (e == Expr::Sleepy || (f.style == EyeStyle::Sleepy && e == Expr::Idle && open < 0.95f)) {
    arcStroke(g, x, y - s * 0.3, s * 0.6, thick, 30, 150, c);
    return;
  }

  int w = s, h = s * 1.25f;
  if (e == Expr::Surprised) { w *= 1.2f; h *= 1.25f; }
  h = max(3, (int)(h * open));

  switch (f.style) {
    case EyeStyle::Pill: g->fillRoundRect(x - w * 0.42, y - h * 0.55, w * 0.84, h * 1.1, w * 0.42, c); break;
    case EyeStyle::Pixel: {
      int p = s * 0.28, rows = max(1, (int)roundf(4 * open));
      for (int i = 0; i < 3; i++)
        for (int j = 0; j < rows; j++) g->fillRect(x - p * 1.5 + i * p + 1, y - rows * p / 2 + j * p + 1, p - 2, p - 2, c);
      break;
    }
    case EyeStyle::Star:
      if (open > 0.5f) star(g, x, y, s * 0.75, c); else g->fillEllipse(x, y, w / 2, h / 2, c);
      break;
    case EyeStyle::Heart:
      if (open > 0.5f) heart(g, x, y + s * 0.15, s * 0.95, c); else g->fillEllipse(x, y, w / 2, h / 2, c);
      break;
    default: g->fillEllipse(x, y, w / 2, h / 2, c);
  }

  // Lids for angry / sad / smug: paint black over part of the eye.
  if (e == Expr::Angry || e == Expr::Sad) {
    int tilt = (e == Expr::Angry ? 1 : -1) * side * s * 0.55;
    g->fillTriangle(x - w, y - h - 2 + tilt, x + w, y - h - 2 - tilt, x - w, y - h * 0.2 + tilt, BLACK);
    g->fillTriangle(x + w, y - h - 2 - tilt, x + w, y - h * 0.2 - tilt, x - w, y - h * 0.2 + tilt, BLACK);
  }
  if (e == Expr::Smug) g->fillRect(x - w, y - h, w * 2, h * 0.9, BLACK);

  if (open > 0.6f && (f.style == EyeStyle::Round || f.style == EyeStyle::Pill) && e != Expr::Smug)
    g->fillCircle(x - s * 0.18, y - s * 0.25, s * 0.13, WHITE);
}

void drawFace(Arduino_GFX *g, const FaceState &f) {
  const int size = 466, c = size / 2;
  g->fillScreen(BLACK);
  float lx = f.lookX, ly = f.lookY;
  if (f.expr == Expr::Thinking) { lx = 0.55f; ly = -0.55f; }
  if (f.expr == Expr::LookDown) ly = 0.75f;
  const int s = size * 0.11, gap = size * 0.19;
  const int ex = c + lx * size * 0.09, ey = c - size * 0.02 + ly * size * 0.09;

  // Soft glow behind the eyes.
  uint16_t glow = dim(f.color, 0.18f);
  g->fillEllipse(ex - gap, ey, s * 0.8, s * 0.95, glow);
  g->fillEllipse(ex + gap, ey, s * 0.8, s * 0.95, glow);

  eye(g, f, ex - gap, ey, s, -1);
  eye(g, f, ex + gap, ey, s, 1);

  const int my = ey + size * 0.2, t = max(4, (int)(s * 0.18));
  switch (f.expr) {
    case Expr::Happy: case Expr::Love: case Expr::Wink:
      arcStroke(g, ex, my - s * 0.35, s * 0.5, t, 27, 153, f.color);
      g->fillEllipse(ex - gap - s * 0.3, ey + s * 1.1, s * 0.45, s * 0.22, rgb565FromHex("5A2633"));
      g->fillEllipse(ex + gap + s * 0.3, ey + s * 1.1, s * 0.45, s * 0.22, rgb565FromHex("5A2633"));
      break;
    case Expr::Sad: arcStroke(g, ex, my + s * 0.3, s * 0.4, t, 216, 324, f.color); break;
    case Expr::Surprised: g->fillEllipse(ex, my, s * 0.22, s * 0.3, f.color); g->fillEllipse(ex, my, s * 0.12, s * 0.18, BLACK); break;
    case Expr::Smug: g->fillArc(ex + s * 0.1, my - s * 0.4, s * 0.45, s * 0.45 - t, 40, 120, f.color); break;
    case Expr::Angry: g->fillRect(ex - s * 0.35, my, s * 0.7, t, f.color); break;
    case Expr::Thinking:
      for (int i = 0; i < 3; i++) g->fillCircle(ex + size * 0.22 + i * s * 0.45, ey - size * 0.22 - i * s * 0.35, s * (0.1 + i * 0.05), f.color);
      break;
    case Expr::Sleepy:
      g->setTextColor(f.color);
      g->setTextSize(5);
      g->setCursor(ex + size * 0.22, ey - size * 0.3);
      g->print("z");
      break;
    default: break;
  }
}

void drawCaption(Arduino_GFX *g, const char *text, uint16_t color) {
  g->setTextColor(color);
  g->setTextSize(6);
  int16_t x1, y1;
  uint16_t w, h;
  g->getTextBounds(text, 0, 0, &x1, &y1, &w, &h);
  g->setCursor((466 - w) / 2, 466 * 0.72);
  g->print(text);
}
