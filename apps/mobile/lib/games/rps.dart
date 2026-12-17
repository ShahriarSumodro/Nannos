import 'dart:math';

/// Rock Paper Scissors with pattern-reading Nannos. Moves: 0 rock, 1 paper, 2 scissors.
class Rps {
  final history = <int>[]; // your throws
  final _rnd = Random();
  // How often each predictor guessed your last throw right (used by Expert).
  final _hits = [0.0, 0.0, 0.0];

  static int beats(int m) => (m + 1) % 3; // the throw that beats m
  /// 1 if a beats b, -1 if b beats a, 0 for a tie.
  static int result(int a, int b) => a == b ? 0 : ((a - b + 3) % 3 == 1 ? 1 : -1);

  int? _frequency() {
    if (history.isEmpty) return null;
    final c = [0, 0, 0];
    for (final m in history) {
      c[m]++;
    }
    final mx = c.reduce(max);
    return c.indexOf(mx);
  }

  int? _markov(int order) {
    if (history.length <= order) return null;
    final key = history.sublist(history.length - order);
    final c = [0, 0, 0];
    for (var i = order; i < history.length; i++) {
      var match = true;
      for (var k = 0; k < order; k++) {
        if (history[i - order + k] != key[k]) match = false;
      }
      if (match) c[history[i]]++;
    }
    final mx = c.reduce(max);
    return mx == 0 ? null : c.indexOf(mx);
  }

  List<int?> _predictions() => [_frequency(), _markov(1), _markov(2)];

  /// Nannos' throw. 0 easy (random), 1 medium (your favourite), 2 hard (what you did after this before), 3 expert (best predictor so far).
  int next(int level) {
    final p = _predictions();
    int? guess;
    switch (level) {
      case 0:
        guess = null;
      case 1:
        guess = _rnd.nextDouble() < 0.6 ? p[0] : null;
      case 2:
        guess = _rnd.nextDouble() < 0.85 ? (p[1] ?? p[0]) : null;
      default:
        var best = -1.0;
        for (var i = 0; i < 3; i++) {
          if (p[i] != null && _hits[i] > best) {
            best = _hits[i];
            guess = p[i];
          }
        }
        if (_rnd.nextDouble() < 0.08) guess = null;
    }
    return guess == null ? _rnd.nextInt(3) : beats(guess);
  }

  void record(int yours) {
    final p = _predictions();
    for (var i = 0; i < 3; i++) {
      _hits[i] = _hits[i] * 0.8 + (p[i] == yours ? 1 : 0);
    }
    history.add(yours);
  }
}
