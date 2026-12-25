import 'dart:math';

const maxLevel = 10;
const wrongPenalty = 3;

enum Mode { flip, type }

class CardProgress {
  const CardProgress({
    this.level = 1,
    this.correct = 0,
    this.wrong = 0,
    this.lastWrong = false,
  });

  final int level;
  final int correct;
  final int wrong;
  final bool lastWrong;

  bool get seen => correct + wrong > 0;

  CardProgress answer(bool ok) => CardProgress(
        level: ok ? min(maxLevel, level + 1) : max(1, level - wrongPenalty),
        correct: correct + (ok ? 1 : 0),
        wrong: wrong + (ok ? 0 : 1),
        lastWrong: !ok,
      );

  Map<String, dynamic> toData() => {
        'level': level,
        'correct': correct,
        'wrong': wrong,
        'lastWrong': lastWrong,
      };

  static CardProgress fromData(Map<String, dynamic> d) => CardProgress(
        level: d['level'] as int,
        correct: d['correct'] as int,
        wrong: d['wrong'] as int,
        lastWrong: d['lastWrong'] as bool? ?? false,
      );
}

/// Cât de des apare un cartonaș: nivelul 1 de ~20 de ori mai des ca nivelul 10,
/// iar cele greșite ultima dată de două ori mai des decât cele noi.
double weightOf(CardProgress p) =>
    pow(1.4, maxLevel - p.level).toDouble() * (p.lastWrong ? 2 : 1);

/// Alege la întâmplare, ponderat, evitând cartonașele arătate recent.
class Picker {
  Picker([Random? random]) : _random = random ?? Random();

  final Random _random;
  final List<String> _recent = [];

  String next(List<String> ids, CardProgress Function(String) progressOf) {
    assert(ids.isNotEmpty);
    final keep = min(8, ids.length ~/ 2);
    while (_recent.length > keep) {
      _recent.removeAt(0);
    }
    var pool = ids.where((id) => !_recent.contains(id)).toList();
    if (pool.isEmpty) pool = ids;
    final weights = [for (final id in pool) weightOf(progressOf(id))];
    var roll = _random.nextDouble() * weights.fold(0.0, (a, b) => a + b);
    var chosen = pool.last;
    for (var i = 0; i < pool.length; i++) {
      roll -= weights[i];
      if (roll <= 0) {
        chosen = pool[i];
        break;
      }
    }
    _recent.add(chosen);
    return chosen;
  }
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Același "an al zilei" pe toate dispozitivele, fără server.
int dailyIndex(DateTime date, int count) {
  final days =
      DateTime.utc(date.year, date.month, date.day).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
  return (days * 7919) % count;
}

/// Zile consecutive cu activitate, până azi (sau ieri, dacă azi încă n-a jucat).
int streakOf(Set<String> activeDays, DateTime today) {
  var d = DateTime(today.year, today.month, today.day);
  if (!activeDays.contains(dayKey(d))) {
    d = DateTime(d.year, d.month, d.day - 1);
  }
  var n = 0;
  while (activeDays.contains(dayKey(d))) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}
