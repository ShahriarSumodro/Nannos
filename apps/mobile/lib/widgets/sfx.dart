import 'dart:math';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every game sound. They are synthesised into tiny WAV files at runtime,
/// so the app ships no audio assets.
enum Sfx { tap, move, capture, check, win, lose, draw, flip, pop, error, tick, shoot, line, box, match, pad0, pad1, pad2, pad3, pad4, pad5 }

class Sound {
  Sound._();
  static const _rate = 22050;
  static final _cache = <Sfx, Uint8List>{};
  static final _players = <AudioPlayer>[];
  static var _next = 0;
  static final muted = ValueNotifier(false);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      muted.value = prefs.getBool('sfx_muted') ?? false;
      await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build());
    } catch (_) {}
  }

  static Future<void> toggle() async {
    muted.value = !muted.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sfx_muted', muted.value);
    if (!muted.value) play(Sfx.pop);
  }

  static void play(Sfx s, {double volume = 0.55}) {
    if (muted.value) return;
    try {
      if (_players.isEmpty) {
        for (var i = 0; i < 5; i++) {
          _players.add(AudioPlayer()..setReleaseMode(ReleaseMode.stop));
        }
      }
      final bytes = _cache.putIfAbsent(s, () => _wav(_notes(s)));
      final p = _players[_next++ % _players.length];
      p.stop().then((_) => p.play(BytesSource(bytes, mimeType: 'audio/wav'), volume: volume)).catchError((_) {});
    } catch (_) {
      // Sound is a nice-to-have; never break a game over it.
    }
  }

  static const _padHz = [330.0, 392.0, 494.0, 587.0, 659.0, 784.0];

  static List<_N> _notes(Sfx s) {
    switch (s) {
      case Sfx.tap:
        return [_N(1400, 1400, 25, _W.sine, .35)];
      case Sfx.move:
        return [_N(260, 140, 70, _W.sine, .9), _N(0, 0, 0, _W.noise, .0)];
      case Sfx.capture:
        return [_N(200, 90, 60, _W.sine, 1), _N(900, 900, 35, _W.noise, .35)];
      case Sfx.check:
        return [_N(880, 880, 80, _W.tri, .6, gap: 40), _N(1175, 1175, 140, _W.tri, .6)];
      case Sfx.win:
        return [_N(523, 523, 90, _W.tri, .6), _N(659, 659, 90, _W.tri, .6), _N(784, 784, 90, _W.tri, .6), _N(1047, 1047, 320, _W.tri, .7)];
      case Sfx.lose:
        return [_N(392, 392, 160, _W.tri, .55), _N(330, 330, 160, _W.tri, .55), _N(262, 220, 380, _W.tri, .55)];
      case Sfx.draw:
        return [_N(659, 659, 120, _W.tri, .5, gap: 50), _N(659, 659, 160, _W.tri, .5)];
      case Sfx.flip:
        return [_N(500, 1300, 70, _W.sine, .5)];
      case Sfx.pop:
        return [_N(380, 950, 60, _W.sine, .6)];
      case Sfx.error:
        return [_N(150, 120, 170, _W.square, .35)];
      case Sfx.tick:
        return [_N(2100, 2100, 14, _W.sine, .4)];
      case Sfx.shoot:
        return [_N(420, 90, 160, _W.square, .35), _N(600, 600, 40, _W.noise, .3)];
      case Sfx.line:
        return [_N(620, 940, 45, _W.sine, .45)];
      case Sfx.box:
        return [_N(660, 660, 70, _W.tri, .6), _N(990, 990, 140, _W.tri, .6)];
      case Sfx.match:
        return [_N(784, 784, 80, _W.tri, .6), _N(1175, 1175, 90, _W.tri, .6), _N(1568, 1568, 200, _W.tri, .5)];
      case Sfx.pad0:
      case Sfx.pad1:
      case Sfx.pad2:
      case Sfx.pad3:
      case Sfx.pad4:
      case Sfx.pad5:
        final f = _padHz[s.index - Sfx.pad0.index];
        return [_N(f, f, 300, _W.tri, .6)];
    }
  }

  static Uint8List _wav(List<_N> notes) {
    final rnd = Random(7);
    final samples = <int>[];
    for (final n in notes) {
      final count = (n.ms * _rate / 1000).round();
      var phase = 0.0;
      for (var i = 0; i < count; i++) {
        final t = i / count;
        final f = n.f0 + (n.f1 - n.f0) * t;
        phase += f / _rate;
        final x = phase % 1.0;
        double v;
        switch (n.wave) {
          case _W.sine:
            v = sin(2 * pi * x);
          case _W.tri:
            v = 1 - 4 * (x - 0.5).abs();
          case _W.square:
            v = x < 0.5 ? 0.6 : -0.6;
          case _W.noise:
            v = rnd.nextDouble() * 2 - 1;
        }
        final attack = min(1.0, i / (_rate * 0.004));
        final env = attack * pow(1 - t, 1.6);
        samples.add((v * env * n.vol * 0.8 * 32767).round().clamp(-32768, 32767));
      }
      samples.addAll(List.filled((n.gap * _rate / 1000).round(), 0));
    }
    final data = ByteData(44 + samples.length * 2);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + samples.length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, _rate, Endian.little);
    data.setUint32(28, _rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(44 + i * 2, samples[i], Endian.little);
    }
    return data.buffer.asUint8List();
  }
}

enum _W { sine, tri, square, noise }

class _N {
  const _N(this.f0, this.f1, this.ms, this.wave, this.vol, {this.gap = 0});
  final double f0, f1;
  final int ms, gap;
  final _W wave;
  final double vol;
}
