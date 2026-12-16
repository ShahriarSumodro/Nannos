// Nannos firmware — face, moods, touch, shake, Pomodoro and the BLE link to the app.
// Status: written for the Waveshare ESP32-S3-Touch-AMOLED-1.75 prototype, not yet tested on hardware.
#include <Arduino.h>
#include <Arduino_GFX_Library.h>
#include <Preferences.h>
#include "ble_link.h"
#include "config.h"
#include "face.h"
#include "sensors.h"

#ifndef NANNOS_FW_VERSION
#define NANNOS_FW_VERSION "dev"
#endif

static Arduino_DataBus *bus = new Arduino_ESP32QSPI(LCD_CS, LCD_SCLK, LCD_SIO0, LCD_SIO1, LCD_SIO2, LCD_SIO3);
static Arduino_CO5300 *panel = new Arduino_CO5300(bus, LCD_RST, 0 /*rotation*/, LCD_W, LCD_H, LCD_COL_OFFSET, 0, 0, 0);
static Arduino_Canvas *gfx = new Arduino_Canvas(LCD_W, LCD_H, panel);  // full-frame buffer in PSRAM

static Preferences prefs;
static FaceState face;
static char serial[16];
static char pairCode[5];
static String deviceName = "Nannos";

// Mood timing
static uint32_t exprUntil = 0;         // revert to idle after this (0 = hold)
static uint32_t nextBlink = 0, blinkStart = 0;
static uint32_t lastInteraction = 0;
static bool showPairCode = false;
static uint32_t pairCodeUntil = 0;

// Pomodoro
static bool pomoRunning = false;
static uint32_t pomoEnd = 0;

// Settings
static uint8_t volume = 60;
static bool nightMode = true;
static String personality = "cheeky";

static void setExpr(Expr e, uint32_t holdMs = 0) {
  face.expr = e;
  exprUntil = holdMs ? millis() + holdMs : 0;
}

static void sendEvent(const char *type, const char *key = nullptr, const char *val = nullptr) {
  JsonDocument d;
  d["t"] = type;
  if (key) d[key] = val;
  ble::send(d);
}

static void sendHello() {
  JsonDocument d;
  d["t"] = "hello";
  d["v"] = 1;
  d["serial"] = serial;
  d["fw"] = NANNOS_FW_VERSION;
  d["bat"] = 100;  // TODO: read AXP2101 fuel gauge
  d["code"] = pairCode;
  d["name"] = deviceName;
  ble::send(d);
}

// ---- Messages from the app (docs/protocol.md) -------------------------------
static void onMessage(JsonDocument &m) {
  const char *t = m["t"] | "";
  lastInteraction = millis();
  if (!strcmp(t, "hello")) {
    sendHello();
    showPairCode = true;
    pairCodeUntil = millis() + 15000;
  } else if (!strcmp(t, "expr")) {
    setExpr(exprFromName(m["v"] | "idle"), m["ms"] | 0);
    showPairCode = false;
  } else if (!strcmp(t, "look")) {
    face.lookX = m["x"] | 0.0f;
    face.lookY = m["y"] | 0.0f;
  } else if (!strcmp(t, "game")) {
    // The app already sends the matching "expr"; games could add sounds here.
  } else if (!strcmp(t, "pomo")) {
    const char *s = m["s"] | "";
    if (!strcmp(s, "start") || !strcmp(s, "resume")) {
      pomoRunning = true;
      pomoEnd = millis() + (uint32_t)(m["sec"] | 1500) * 1000;
      setExpr(Expr::LookDown);
    } else if (!strcmp(s, "pause") || !strcmp(s, "stop")) {
      pomoRunning = false;
      setExpr(Expr::Idle);
    } else if (!strcmp(s, "break")) {
      pomoRunning = false;
      setExpr(Expr::Love, 3000);
    }
  } else if (!strcmp(t, "set")) {
    const char *k = m["k"] | "";
    if (!strcmp(k, "brightness")) {
      face.brightness = map((int)(m["v"] | 80), 0, 100, 10, 255);
      panel->setBrightness(face.brightness);
      prefs.putUChar("bright", face.brightness);
    } else if (!strcmp(k, "volume")) {
      volume = m["v"] | 60;
      prefs.putUChar("vol", volume);
    } else if (!strcmp(k, "night")) {
      nightMode = m["v"] | true;
      prefs.putBool("night", nightMode);
    } else if (!strcmp(k, "personality")) {
      personality = (const char *)(m["v"] | "cheeky");
      prefs.putString("pers", personality);
    }
  } else if (!strcmp(t, "cfg")) {
    if (m["eyes"].is<const char *>()) {
      face.style = eyeStyleFromName(m["eyes"]);
      prefs.putString("eyes", (const char *)m["eyes"]);
    }
    if (m["eyeColor"].is<const char *>()) {
      face.color = eyeColorFromName(m["eyeColor"]);
      prefs.putString("eyeColor", (const char *)m["eyeColor"]);
    }
    if (m["name"].is<const char *>()) {
      deviceName = (const char *)m["name"];
      prefs.putString("name", deviceName);
    }
  } else if (!strcmp(t, "ping")) {
    sendEvent("pong");
  }
}

static void onConnection(bool up) {
  if (up) {
    setExpr(Expr::Happy, 2000);
  } else {
    showPairCode = false;
    setExpr(Expr::Sad, 1500);
  }
}

void setup() {
  Serial.begin(115200);
  prefs.begin("nannos");
  uint64_t mac = ESP.getEfuseMac();
  snprintf(serial, sizeof(serial), "NNS-%06llX", (mac >> 24) & 0xFFFFFF);
  snprintf(pairCode, sizeof(pairCode), "%04u", (unsigned)(esp_random() % 10000));

  face.brightness = prefs.getUChar("bright", 200);
  face.style = eyeStyleFromName(prefs.getString("eyes", "round").c_str());
  face.color = eyeColorFromName(prefs.getString("eyeColor", "cyan").c_str());
  deviceName = prefs.getString("name", "Nannos");
  volume = prefs.getUChar("vol", 60);
  nightMode = prefs.getBool("night", true);
  personality = prefs.getString("pers", "cheeky");

  if (!gfx->begin()) Serial.println("Display init failed");
  panel->setBrightness(face.brightness);
  sensors::begin();
  ble::begin(serial, onMessage, onConnection);
  setExpr(Expr::Happy, 2500);
  lastInteraction = millis();
  nextBlink = millis() + 2000;
  Serial.printf("Nannos %s ready, serial %s\n", NANNOS_FW_VERSION, serial);
}

void loop() {
  const uint32_t now = millis();
  ble::loop();

  // Touch & motion
  switch (sensors::pollTouch()) {
    case sensors::Touch::Tap:
      setExpr(personality == "calm" ? Expr::Happy : Expr::Wink, 1200);
      sendEvent("touch", "g", "tap");
      lastInteraction = now;
      break;
    case sensors::Touch::Pet:
      setExpr(Expr::Love, 1800);
      sendEvent("touch", "g", "pet");
      lastInteraction = now;
      break;
    case sensors::Touch::Long:
      sendEvent("touch", "g", "long");
      lastInteraction = now;
      break;
    default: break;
  }
  if (sensors::headPetted()) {
    setExpr(Expr::Love, 1500);
    lastInteraction = now;
  }
  if (sensors::pollShake()) {
    setExpr(Expr::Surprised, 1500);
    sendEvent("shake");
    lastInteraction = now;
  }

  // Revert timed moods; get sleepy when ignored for 5 minutes.
  if (exprUntil && now > exprUntil) setExpr(pomoRunning ? Expr::LookDown : Expr::Idle);
  if (!pomoRunning && face.expr == Expr::Idle && now - lastInteraction > 5UL * 60 * 1000) setExpr(Expr::Sleepy);
  if (face.expr == Expr::Sleepy && now - lastInteraction < 1000) setExpr(Expr::Happy, 1200);

  // Pomodoro finished on-device (works even if the phone went away)
  if (pomoRunning && now > pomoEnd) {
    pomoRunning = false;
    setExpr(Expr::Love, 4000);
    sendEvent("pomo", "s", "done");
  }

  // Blink
  if (now > nextBlink && !blinkStart) blinkStart = now;
  if (blinkStart) {
    float p = (now - blinkStart) / 160.0f;
    face.blink = p < 0.5f ? p * 2 : max(0.0f, 2 - p * 2);
    if (p >= 1) {
      face.blink = 0;
      blinkStart = 0;
      nextBlink = now + 2000 + esp_random() % 3500;
    }
  }

  // Render (~30 fps)
  static uint32_t lastFrame = 0;
  if (now - lastFrame >= 33) {
    lastFrame = now;
    drawFace(gfx, face);
    if (showPairCode && now < pairCodeUntil) drawCaption(gfx, pairCode, face.color);
    else if (pomoRunning) {
      uint32_t left = (pomoEnd - now) / 1000;
      char buf[8];
      snprintf(buf, sizeof(buf), "%02lu:%02lu", left / 60, left % 60);
      drawCaption(gfx, buf, face.color);
    }
    gfx->flush();
  }
}
