import 'dart:math';

/// Memory Match against Nannos. Cards hold a symbol id; pairs share one.
/// Nannos remembers each card it sees with a chance that depends on the level.
class MemoryMatch {
  MemoryMatch(this.pairs, {Random? rnd}) : cards = ([for (var i = 0; i < pairs; i++) ...[i, i]]..shuffle(rnd ?? Random()));

  final int pairs;
  final List<int> cards;
  late final List<int> owner = List.filled(cards.length, 0); // 0 hidden, 1 you, 2 Nannos
  final Map<int, int> memory = {}; // card index → symbol, as Nannos remembers it

  bool get over => !owner.contains(0);
  int score(int who) => owner.where((o) => o == who).length ~/ 2;

  void see(int i, double recall, Random rnd) {
    if (rnd.nextDouble() < recall) memory[i] = cards[i];
  }

  void claim(int a, int b, int who) {
    owner[a] = who;
    owner[b] = who;
    memory.remove(a);
    memory.remove(b);
  }

  List<int> get hidden => [for (var i = 0; i < cards.length; i++) if (owner[i] == 0) i];

  /// Nannos' first pick: a remembered pair if it knows one, else an unseen card.
  int firstPick(Random rnd) {
    final known = <int, int>{};
    for (final e in memory.entries) {
      if (owner[e.key] != 0) continue;
      final other = known[e.value];
      if (other != null) return other;
      known[e.value] = e.key;
    }
    final unseen = hidden.where((i) => !memory.containsKey(i)).toList();
    final pool = unseen.isNotEmpty ? unseen : hidden;
    return pool[rnd.nextInt(pool.length)];
  }

  /// Second pick after seeing [first]: its remembered partner, else an unseen card.
  int secondPick(int first, Random rnd) {
    for (final e in memory.entries) {
      if (e.key != first && owner[e.key] == 0 && e.value == cards[first]) return e.key;
    }
    final unseen = hidden.where((i) => i != first && !memory.containsKey(i)).toList();
    final pool = unseen.isNotEmpty ? unseen : hidden.where((i) => i != first).toList();
    return pool[rnd.nextInt(pool.length)];
  }
}
