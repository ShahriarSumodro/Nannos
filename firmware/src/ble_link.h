#pragma once
#include <ArduinoJson.h>
#include <functional>

// Nannos BLE protocol v1 — see docs/protocol.md. Must match apps/mobile/lib/services/protocol.dart.
#define NANNOS_SERVICE_UUID "4e4e0001-7a6b-4c3e-9a2b-6e616e6e6f73"
#define NANNOS_RX_UUID "4e4e0002-7a6b-4c3e-9a2b-6e616e6e6f73"
#define NANNOS_TX_UUID "4e4e0003-7a6b-4c3e-9a2b-6e616e6e6f73"

namespace ble {
using Handler = std::function<void(JsonDocument &)>;
void begin(const char *serial, Handler onMessage, std::function<void(bool)> onConnection);
bool connected();
void send(JsonDocument &doc);  // notify the app
void loop();                   // drains the receive queue on the main task
}  // namespace ble
