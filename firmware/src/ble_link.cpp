#include "ble_link.h"
#include <NimBLEDevice.h>
#include <freertos/queue.h>

namespace ble {
static NimBLECharacteristic *tx = nullptr;
static Handler handler;
static std::function<void(bool)> connHandler;
static volatile bool isConnected = false;
static volatile int connEvent = -1;  // -1 none, 0 down, 1 up
static QueueHandle_t rxQueue;
struct Msg { char data[512]; };

class ServerCb : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer *s, NimBLEConnInfo &info) override {
    isConnected = true;
    connEvent = 1;
    s->updateConnParams(info.getConnHandle(), 12, 24, 0, 400);
  }
  void onDisconnect(NimBLEServer *, NimBLEConnInfo &, int) override {
    isConnected = false;
    connEvent = 0;
    NimBLEDevice::startAdvertising();
  }
};

class RxCb : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic *c, NimBLEConnInfo &) override {
    // Runs on the BLE task: copy and hand over to the main loop.
    Msg m;
    std::string v = c->getValue();
    size_t n = std::min(v.size(), sizeof(m.data) - 1);
    memcpy(m.data, v.data(), n);
    m.data[n] = 0;
    xQueueSend(rxQueue, &m, 0);
  }
};

void begin(const char *serial, Handler onMessage, std::function<void(bool)> onConnection) {
  handler = onMessage;
  connHandler = onConnection;
  rxQueue = xQueueCreate(16, sizeof(Msg));
  char name[24];
  snprintf(name, sizeof(name), "Nannos-%s", serial + strlen(serial) - 4);
  NimBLEDevice::init(name);
  NimBLEDevice::setMTU(185);
  NimBLEServer *server = NimBLEDevice::createServer();
  server->setCallbacks(new ServerCb());
  NimBLEService *svc = server->createService(NANNOS_SERVICE_UUID);
  NimBLECharacteristic *rx = svc->createCharacteristic(NANNOS_RX_UUID, NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  rx->setCallbacks(new RxCb());
  tx = svc->createCharacteristic(NANNOS_TX_UUID, NIMBLE_PROPERTY::NOTIFY | NIMBLE_PROPERTY::READ);
  svc->start();
  NimBLEAdvertising *adv = NimBLEDevice::getAdvertising();
  adv->setName(name);
  adv->addServiceUUID(NANNOS_SERVICE_UUID);
  adv->enableScanResponse(true);
  adv->start();
}

bool connected() { return isConnected; }

void send(JsonDocument &doc) {
  if (!tx || !isConnected) return;
  char buf[256];
  size_t n = serializeJson(doc, buf, sizeof(buf));
  tx->setValue((uint8_t *)buf, n);
  tx->notify();
}

void loop() {
  if (connEvent >= 0) {
    int e = connEvent;
    connEvent = -1;
    if (connHandler) connHandler(e == 1);
  }
  Msg m;
  while (xQueueReceive(rxQueue, &m, 0) == pdTRUE) {
    JsonDocument doc;
    if (deserializeJson(doc, m.data) == DeserializationError::Ok && handler) handler(doc);
  }
}
}  // namespace ble
