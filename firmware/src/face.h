#pragma once
#include <Arduino_GFX_Library.h>

// Same mood names as the app and website (services/protocol.dart, nannos-face.ts).
enum class Expr : uint8_t { Idle, Happy, Sad, Surprised, Thinking, Smug, Angry, Sleepy, Love, Wink, LookDown };
Expr exprFromName(const char *name);
const char *exprName(Expr e);

enum class EyeStyle : uint8_t { Round, Pill, Pixel, Sleepy, Star, Heart };
EyeStyle eyeStyleFromName(const char *name);

struct FaceState {
  Expr expr = Expr::Idle;
  EyeStyle style = EyeStyle::Round;
  uint16_t color = 0x5F9F;  // RGB565 of #5CF2FF
  float lookX = 0, lookY = 0;  // -1..1
  float blink = 0;             // 0 open .. 1 closed
  uint8_t brightness = 200;    // 0..255
};

uint16_t rgb565FromHex(const char *hex);
uint16_t eyeColorFromName(const char *name);

// Draws the full face into the canvas (466x466). Caller flushes.
void drawFace(Arduino_GFX *g, const FaceState &f);
// Big digits for pairing codes / pomodoro timer, drawn under the eyes.
void drawCaption(Arduino_GFX *g, const char *text, uint16_t color);
