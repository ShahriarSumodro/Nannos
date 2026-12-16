#include "sensors.h"
#include <Wire.h>
#include "config.h"

// NOTE: Register-level drivers below are written from the datasheets and have NOT been
// verified on hardware yet. If touch or shake do not respond, check addresses/registers.

namespace sensors {
static bool imuOk = false, touchOk = false;
static uint32_t touchStart = 0, lastShake = 0;
static bool wasDown = false;
static float lastMag = 1.0f;

static void wr(uint8_t addr, uint8_t reg, uint8_t val) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  Wire.write(val);
  Wire.endTransmission();
}

static bool rd(uint8_t addr, uint8_t reg, uint8_t *buf, size_t n) {
  Wire.beginTransmission(addr);
  Wire.write(reg);
  if (Wire.endTransmission(false) != 0) return false;
  return Wire.requestFrom(addr, (uint8_t)n) == n && Wire.readBytes(buf, n) == n;
}

void begin() {
  Wire.begin(I2C_SDA, I2C_SCL, 400000);
  // QMI8658: enable accelerometer, ±4g, 250 Hz.
  uint8_t who = 0;
  if (rd(IMU_ADDR, 0x00, &who, 1) && who == 0x05) {
    wr(IMU_ADDR, 0x02, 0x60);  // CTRL1: address auto-increment, little endian
    wr(IMU_ADDR, 0x03, 0x15);  // CTRL2: accel ±4g, ODR 250 Hz
    wr(IMU_ADDR, 0x08, 0x01);  // CTRL7: accel enable
    imuOk = true;
  }
  // CST9217 touch: reset pulse.
  pinMode(TOUCH_RST, OUTPUT);
  digitalWrite(TOUCH_RST, LOW);
  delay(10);
  digitalWrite(TOUCH_RST, HIGH);
  delay(50);
  pinMode(TOUCH_INT, INPUT_PULLUP);
  Wire.beginTransmission(TOUCH_ADDR);
  touchOk = Wire.endTransmission() == 0;
}

static bool touchDown() {
  if (!touchOk) return false;
  // CST9xx: 16-bit register 0xD000 holds the first touch report; byte 6 = finger count.
  Wire.beginTransmission(TOUCH_ADDR);
  Wire.write(0xD0);
  Wire.write(0x00);
  if (Wire.endTransmission(false) != 0) return false;
  uint8_t b[7] = {0};
  if (Wire.requestFrom((uint8_t)TOUCH_ADDR, (uint8_t)7) != 7) return false;
  Wire.readBytes(b, 7);
  return (b[0] & 0x0F) == 0x06 || (b[5] & 0x7F) > 0;
}

Touch pollTouch() {
  bool down = touchDown();
  uint32_t now = millis();
  Touch out = Touch::None;
  if (down && !wasDown) touchStart = now;
  if (!down && wasDown) {
    uint32_t held = now - touchStart;
    out = held > 1500 ? Touch::Long : (held > 500 ? Touch::Pet : Touch::Tap);
  }
  wasDown = down;
  return out;
}

bool headPetted() {
#if HEAD_TOUCH_PIN >= 0
  static uint32_t base = 0;
  uint32_t v = touchRead(HEAD_TOUCH_PIN);
  if (!base) base = v;
  return v > base * 1.15f;
#else
  return false;
#endif
}

bool pollShake() {
  if (!imuOk) return false;
  uint8_t b[6];
  if (!rd(IMU_ADDR, 0x35, b, 6)) return false;
  auto v = [&](int i) { return (int16_t)(b[i] | (b[i + 1] << 8)) / 8192.0f; };  // ±4g => 8192 LSB/g
  float mag = sqrtf(v(0) * v(0) + v(2) * v(2) + v(4) * v(4));
  float jerk = fabsf(mag - lastMag);
  lastMag = mag;
  if (jerk > 1.2f && millis() - lastShake > 1500) {
    lastShake = millis();
    return true;
  }
  return false;
}
}  // namespace sensors
