import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/fx.dart';

/// Wins, losses and draws per game and level, plus the last level picked. Stored on the phone.
class GameStats {
  GameStats._();

  static Future<(int, int, int)> get(String game, int level) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('stats_${game}_$level') ?? const ['0', '0', '0'];
    return (int.parse(l[0]), int.parse(l[1]), int.parse(l[2]));
  }

  static Future<void> record(String game, int level, Outcome o) async {
    final p = await SharedPreferences.getInstance();
    final (w, l, d) = await get(game, level);
    await p.setStringList('stats_${game}_$level', [
      '${w + (o == Outcome.win ? 1 : 0)}',
      '${l + (o == Outcome.lose ? 1 : 0)}',
      '${d + (o == Outcome.draw ? 1 : 0)}',
    ]);
  }

  static Future<int> best(String game, int level) async => (await SharedPreferences.getInstance()).getInt('best_${game}_$level') ?? 0;

  static Future<bool> submitBest(String game, int level, int score) async {
    final p = await SharedPreferences.getInstance();
    if (score <= (p.getInt('best_${game}_$level') ?? 0)) return false;
    await p.setInt('best_${game}_$level', score);
    return true;
  }

  static Future<int?> lastLevel(String game) async => (await SharedPreferences.getInstance()).getInt('level_$game');
  static Future<void> setLastLevel(String game, int level) async => (await SharedPreferences.getInstance()).setInt('level_$game', level);
}
