/// Anul unui eveniment. Anii î.Hr. sunt negativi.
class YearValue {
  const YearValue(this.years, {this.isRange = false, this.approx = false});

  /// Unul sau doi ani: un an simplu, "a/b" (oricare) sau "a..b" (interval).
  final List<int> years;
  final bool isRange;
  final bool approx;

  int get start => years.first;

  static YearValue parse(String raw) {
    var s = raw.trim();
    final approx = s.startsWith('~');
    if (approx) s = s.substring(1);
    final isRange = s.contains('..');
    final parts = s.split(isRange ? '..' : '/').map((p) => int.parse(p.trim()));
    return YearValue(parts.toList(), isRange: isRange, approx: approx);
  }

  String get raw => '${approx ? '~' : ''}${years.join(isRange ? '..' : '/')}';

  /// Cheia cartonașului de an: evenimentele din același an se adună împreună.
  String get key => years.join(isRange ? '..' : '_');

  String get label {
    final bc = start < 0;
    final body = years.map((y) => y.abs()).join(isRange ? '–' : '/');
    return '${approx ? '~' : ''}$body${bc ? ' î.Hr.' : ''}';
  }

  /// Verifică răspunsul tastat (numere fără semn) și era aleasă.
  bool matches(String input, {required bool bc}) {
    if (bc != (start < 0)) return false;
    final typed = RegExp(r'\d+')
        .allMatches(input)
        .map((m) => int.parse(m.group(0)!))
        .toList();
    final mine = years.map((y) => y.abs()).toList();
    if (typed.length == 1) return mine.contains(typed.first);
    if (typed.length != mine.length) return false;
    return typed.toSet().containsAll(mine);
  }
}

class Entry {
  const Entry({
    required this.id,
    required this.year,
    required this.description,
    required this.domains,
    this.day = '',
    this.details = '',
  });

  final String id;
  final YearValue year;
  final String day;
  final String description;
  final String details;
  final List<String> domains;

  /// Descrierea fără anii care ar da de gol răspunsul.
  String get maskedDescription =>
      description.replaceAllMapped(RegExp(r'\d{3,4}'), (m) {
        final n = int.parse(m.group(0)!);
        final gives = year.years.any((y) => (y.abs() - n).abs() <= 10);
        return gives ? '····' : m.group(0)!;
      });

  Map<String, dynamic> toData() => {
        'year': year.raw,
        'day': day,
        'description': description,
        'details': details,
        'domains': domains,
      };

  static Entry fromData(String id, Map<String, dynamic> d) => Entry(
        id: id,
        year: YearValue.parse(d['year'] as String),
        day: d['day'] as String? ?? '',
        description: d['description'] as String,
        details: d['details'] as String? ?? '',
        domains: List<String>.from(d['domains'] as List? ?? const []),
      );
}

class Domain {
  const Domain(this.id, this.name);
  final String id;
  final String name;
}

const builtInDomains = [
  Domain('pr', 'Pravile'),
  Domain('an', 'Antichitate'),
  Domain('rd', 'Roma și Dacia'),
  Domain('bz', 'Bizanț'),
  Domain('tr', 'Țările Române'),
  Domain('fr', 'Fanarioți și reforme'),
  Domain('mo', 'România modernă'),
  Domain('co', 'Constituții și drepturi'),
  Domain('rz', 'Războaie și tratate'),
  Domain('cu', 'Cultură și personalități'),
];
