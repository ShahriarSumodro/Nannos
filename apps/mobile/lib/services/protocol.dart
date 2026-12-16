/// Nannos BLE protocol v1. Full spec: docs/protocol.md. Firmware: firmware/src/ble_link.cpp.
///
/// One GATT service with two characteristics:
///  * RX  (write / write-without-response): app -> Nannos, one JSON object per write.
///  * TX  (notify): Nannos -> app, one JSON object per notification.
class NannosProtocol {
  static const service = '4e4e0001-7a6b-4c3e-9a2b-6e616e6e6f73';
  static const rx = '4e4e0002-7a6b-4c3e-9a2b-6e616e6e6f73';
  static const tx = '4e4e0003-7a6b-4c3e-9a2b-6e616e6e6f73';
  static const namePrefix = 'Nannos';
  static const version = 1;
}

/// The moods Nannos can show. Same names on the website, in the app and in the firmware.
enum Expression { idle, happy, sad, surprised, thinking, smug, angry, sleepy, love, wink, lookDown }

Expression expressionFrom(String s) =>
    Expression.values.firstWhere((e) => e.name == s, orElse: () => Expression.idle);
