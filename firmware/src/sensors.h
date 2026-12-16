#pragma once
#include <Arduino.h>

namespace sensors {
enum class Touch : uint8_t { None, Tap, Long, Pet };
void begin();
Touch pollTouch();        // face (touch screen) gestures
bool headPetted();        // optional capacitive pad on the head
bool pollShake();         // true once per shake
}  // namespace sensors
