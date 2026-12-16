import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:universal_ble/universal_ble.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/nannos_config.dart';
import 'protocol.dart';

enum LinkState { none, scanning, connecting, connected, disconnected }

class FoundNannos {
  FoundNannos(this.id, this.name, this.rssi);
  final String id;
  final String name;
  final int rssi;
}

/// Game moments the app reports. The hub turns them into moods on the
/// on-screen buddy and, when paired, on the real Nannos.
enum GameMoment { start, playerTurn, nannosThinking, nannosMoved, playerGreatMove, playerBlunder, playerCaptured, nannosCaptured, check, nannosWins, playerWins, draw }

/// Owns the connection to a physical Nannos (BLE) and the virtual buddy shown in the app.
/// Everything works without a device: the on-screen buddy always reacts.
class DeviceHub extends ChangeNotifier {
  LinkState state = LinkState.none;
  Expression expression = Expression.idle;
  final found = <FoundNannos>[];
  String? _deviceId;
  StreamSubscription? _txSub, _connSub, _scanSub;
  Timer? _holdTimer;

  // Live info from the device
  String? serial;
  String? firmware;
  int? battery;
  bool charging = false;
  String? pairCode;
  String deviceName = 'Nannos';
  NannosConfig looks = NannosConfig.defaults;

  // Settings mirrored to the device
  double brightness = 0.8;
  double volume = 0.6;
  String personality = 'cheeky';
  bool nightMode = true;

  final _events = StreamController<Map<String, dynamic>>.broadcast();
  /// Touch / shake / battery events from the device.
  Stream<Map<String, dynamic>> get events => _events.stream;

  bool get connected => state == LinkState.connected;
  bool get hasPairedBefore => _lastDevice != null;
  String? _lastDevice;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    brightness = p.getDouble('brightness') ?? brightness;
    volume = p.getDouble('volume') ?? volume;
    personality = p.getString('personality') ?? personality;
    nightMode = p.getBool('nightMode') ?? nightMode;
    deviceName = p.getString('deviceName') ?? deviceName;
    final cfg = p.getString('looks');
    if (cfg != null) looks = NannosConfig.fromJson(jsonDecode(cfg));
    _lastDevice = p.getString('lastDevice');
    notifyListeners();
    if (_lastDevice != null && !kIsWeb) {
      // Quietly reconnect to the last Nannos (web needs a user gesture).
      unawaited(connect(_lastDevice!, silent: true));
    }
  }

  // ---------------------------------------------------------------- moods --

  /// Show a mood on the buddy (and the device). [hold] returns to idle afterwards.
  void express(Expression e, {Duration? hold}) {
    _holdTimer?.cancel();
    expression = e;
    notifyListeners();
    _send({'t': 'expr', 'v': e.name, if (hold != null) 'ms': hold.inMilliseconds});
    if (hold != null) {
      _holdTimer = Timer(hold, () {
        expression = Expression.idle;
        notifyListeners();
      });
    }
  }

  /// Translate a game moment into a reaction. Personality changes the flavour.
  void game(String gameId, GameMoment m) {
    final cheeky = personality == 'cheeky';
    _send({'t': 'game', 'g': gameId, 'e': m.name});
    switch (m) {
      case GameMoment.start:
        express(Expression.happy, hold: const Duration(milliseconds: 1500));
      case GameMoment.playerTurn:
        express(Expression.lookDown);
      case GameMoment.nannosThinking:
        express(Expression.thinking);
      case GameMoment.nannosMoved:
        express(cheeky && Random().nextBool() ? Expression.wink : Expression.idle, hold: const Duration(milliseconds: 900));
      case GameMoment.playerGreatMove:
        express(Expression.surprised, hold: const Duration(milliseconds: 1600));
      case GameMoment.playerBlunder:
        express(cheeky ? Expression.smug : Expression.happy, hold: const Duration(milliseconds: 1600));
      case GameMoment.playerCaptured:
        express(Expression.sad, hold: const Duration(milliseconds: 1400));
      case GameMoment.nannosCaptured:
        express(cheeky ? Expression.smug : Expression.happy, hold: const Duration(milliseconds: 1400));
      case GameMoment.check:
        express(Expression.surprised, hold: const Duration(milliseconds: 1200));
      case GameMoment.nannosWins:
        express(cheeky ? Expression.smug : Expression.happy);
      case GameMoment.playerWins:
        express(Expression.sad);
      case GameMoment.draw:
        express(Expression.wink);
    }
  }

  void pomodoro(String phase, {int seconds = 0}) {
    _send({'t': 'pomo', 's': phase, if (seconds > 0) 'sec': seconds});
    switch (phase) {
      case 'start':
      case 'resume':
        express(Expression.lookDown);
      case 'break':
        express(Expression.love, hold: const Duration(seconds: 3));
      case 'stop':
        express(Expression.idle);
    }
  }

  // ------------------------------------------------------------- settings --

  Future<void> setSetting(String key, Object value) async {
    final p = await SharedPreferences.getInstance();
    switch (key) {
      case 'brightness':
        brightness = value as double;
        await p.setDouble(key, brightness);
      case 'volume':
        volume = value as double;
        await p.setDouble(key, volume);
      case 'personality':
        personality = value as String;
        await p.setString(key, personality);
      case 'night':
        nightMode = value as bool;
        await p.setBool('nightMode', nightMode);
    }
    notifyListeners();
    _send({'t': 'set', 'k': key, 'v': value is double ? (value * 100).round() : value});
  }

  Future<void> setLooks(NannosConfig c, {String? name}) async {
    looks = c;
    if (name != null) deviceName = name;
    final p = await SharedPreferences.getInstance();
    await p.setString('looks', jsonEncode(c.toJson()));
    await p.setString('deviceName', deviceName);
    notifyListeners();
    _send({'t': 'cfg', 'eyes': c['eyes'], 'eyeColor': c['eyeColor'], 'name': deviceName});
  }

  // ------------------------------------------------------------------ BLE --

  Future<String?> _ensureReady() async {
    try {
      await UniversalBle.requestPermissions();
    } catch (_) {}
    var st = await UniversalBle.getBluetoothAvailabilityState();
    if (st == AvailabilityState.unsupported) return 'Bluetooth LE is not available here. On iPhone use the app; in a browser use Chrome on Android or desktop.';
    if (st == AvailabilityState.unauthorized) return 'Allow Bluetooth / Nearby devices so the app can find your Nannos.';
    if (st == AvailabilityState.poweredOff) {
      try {
        await UniversalBle.enableBluetooth();
        st = await UniversalBle.getBluetoothAvailabilityState();
      } catch (_) {}
      if (st != AvailabilityState.poweredOn) return 'Turn on Bluetooth to find your Nannos.';
    }
    return null;
  }

  /// Scan for nearby Nannos for ~10 s. Returns an error message or null.
  Future<String?> scan() async {
    final err = await _ensureReady();
    if (err != null) return err;
    found.clear();
    state = LinkState.scanning;
    notifyListeners();
    await _scanSub?.cancel();
    _scanSub = UniversalBle.scanStream.listen((d) {
      final name = d.name ?? '';
      if (!name.startsWith(NannosProtocol.namePrefix)) return;
      found.removeWhere((f) => f.id == d.deviceId);
      found.add(FoundNannos(d.deviceId, name, d.rssi ?? -100));
      found.sort((a, b) => b.rssi.compareTo(a.rssi));
      notifyListeners();
    });
    try {
      await UniversalBle.startScan(scanFilter: ScanFilter(withServices: [NannosProtocol.service]));
      await Future.delayed(const Duration(seconds: kIsWeb ? 1 : 10));
      await UniversalBle.stopScan();
    } catch (e) {
      return 'Scan failed: $e';
    } finally {
      if (state == LinkState.scanning) state = _deviceId == null ? LinkState.none : LinkState.connected;
      notifyListeners();
    }
    return null;
  }

  Future<String?> connect(String deviceId, {bool silent = false}) async {
    if (!silent) {
      final err = await _ensureReady();
      if (err != null) return err;
    }
    try {
      await UniversalBle.stopScan();
    } catch (_) {}
    state = LinkState.connecting;
    notifyListeners();
    try {
      await UniversalBle.connect(deviceId, timeout: const Duration(seconds: 12));
      await UniversalBle.discoverServices(deviceId);
      if (!kIsWeb) {
        try {
          await UniversalBle.requestMtu(deviceId, 185);
        } catch (_) {}
      }
      await UniversalBle.subscribeNotifications(deviceId, NannosProtocol.service, NannosProtocol.tx);
      await _txSub?.cancel();
      _txSub = UniversalBle.characteristicValueStream(deviceId, NannosProtocol.tx).listen(_onMessage);
      await _connSub?.cancel();
      _connSub = UniversalBle.connectionStream(deviceId).listen((up) {
        if (!up && _deviceId == deviceId) {
          state = LinkState.disconnected;
          notifyListeners();
        }
      });
      _deviceId = deviceId;
      _lastDevice = deviceId;
      state = LinkState.connected;
      (await SharedPreferences.getInstance()).setString('lastDevice', deviceId);
      notifyListeners();
      _send({'t': 'hello', 'v': NannosProtocol.version, 'app': 'nannos-app'});
      // Push current settings so the device matches the app.
      _send({'t': 'set', 'k': 'brightness', 'v': (brightness * 100).round()});
      _send({'t': 'set', 'k': 'volume', 'v': (volume * 100).round()});
      _send({'t': 'cfg', 'eyes': looks['eyes'], 'eyeColor': looks['eyeColor'], 'name': deviceName});
      express(Expression.happy, hold: const Duration(seconds: 2));
      return null;
    } catch (e) {
      state = silent ? LinkState.none : LinkState.disconnected;
      notifyListeners();
      try {
        await UniversalBle.disconnect(deviceId);
      } catch (_) {}
      return silent ? null : 'Could not connect to Nannos. Make sure it is on and nearby.';
    }
  }

  /// Reconnect to the last Nannos (used by the 'Reconnect' button).
  Future<String?> reconnect() async {
    final id = (await SharedPreferences.getInstance()).getString('lastDevice');
    if (id == null) return 'No Nannos paired yet.';
    return connect(id);
  }

  Future<void> forget() async {
    final id = _deviceId;
    if (id != null) {
      try {
        await UniversalBle.disconnect(id);
      } catch (_) {}
    }
    _deviceId = null;
    _lastDevice = null;
    serial = null;
    firmware = null;
    battery = null;
    pairCode = null;
    state = LinkState.none;
    (await SharedPreferences.getInstance()).remove('lastDevice');
    notifyListeners();
  }

  void _onMessage(Uint8List bytes) {
    Map<String, dynamic> m;
    try {
      m = (jsonDecode(utf8.decode(bytes)) as Map).cast<String, dynamic>();
    } catch (_) {
      return;
    }
    switch (m['t']) {
      case 'hello':
        serial = m['serial'];
        firmware = m['fw'];
        battery = m['bat'];
        pairCode = m['code']?.toString();
      case 'bat':
        battery = m['v'];
        charging = m['chg'] == true;
      case 'touch':
        // Mirror the device reaction on the on-screen buddy.
        expression = m['g'] == 'pet' ? Expression.love : Expression.happy;
        Timer(const Duration(milliseconds: 1500), () {
          expression = Expression.idle;
          notifyListeners();
        });
      case 'shake':
        expression = Expression.surprised;
    }
    notifyListeners();
    _events.add(m);
  }

  Future<void> _send(Map<String, dynamic> msg) async {
    final id = _deviceId;
    if (id == null || state != LinkState.connected) return;
    try {
      await UniversalBle.write(id, NannosProtocol.service, NannosProtocol.rx, Uint8List.fromList(utf8.encode(jsonEncode(msg))), withoutResponse: true);
    } catch (e) {
      debugPrint('BLE write failed: $e');
    }
  }

  @override
  void dispose() {
    _txSub?.cancel();
    _connSub?.cancel();
    _scanSub?.cancel();
    _events.close();
    super.dispose();
  }
}
