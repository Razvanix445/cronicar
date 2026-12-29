import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'logic.dart';
import 'models.dart';
import 'year_range.dart';

/// O modificare făcută de utilizator. Aceeași formă local și în cloud.
class Rec {
  Rec(this.kind, this.id, this.updatedAt, this.data, {this.deleted = false});

  final String kind; // entry | domain | progress | day | setting
  final String id;
  final int updatedAt;
  final Map<String, dynamic> data;
  final bool deleted;

  String get key => '$kind:$id';

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'id': id,
        'updatedAt': updatedAt,
        'data': data,
        'deleted': deleted,
      };

  static Rec fromJson(Map<String, dynamic> j) => Rec(
        j['kind'] as String,
        j['id'] as String,
        j['updatedAt'] as int,
        Map<String, dynamic>.from(j['data'] as Map),
        deleted: j['deleted'] as bool? ?? false,
      );
}

List<Entry> parseSeed(String text) => [
      for (final line in const LineSplitter().convert(text))
        if (line.trim().isNotEmpty && !line.startsWith('#'))
          _parseLine(line.split('|')),
    ];

Entry _parseLine(List<String> f) => Entry(
      id: 's${f[0]}',
      year: YearValue.parse(f[1]),
      day: f[2],
      domains: f[3].split(','),
      description: f[4],
    );

/// Sursa de adevăr locală: entry-urile de bază + modificările utilizatorului.
class Store extends ChangeNotifier {
  Store(this.seed, {this.file});

  final List<Entry> seed;
  final File? file;
  final Map<String, Rec> records = {};
  String? ownerUid;

  /// Setat de sincronizare ca să trimită în cloud fiecare modificare locală.
  void Function(Rec)? onLocalChange;

  List<Entry>? _entries;
  Future<void> _saving = Future.value();

  Future<void> load() async {
    final f = file;
    if (f == null || !await f.exists()) return;
    try {
      final json = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      ownerUid = json['ownerUid'] as String?;
      for (final r in json['records'] as List) {
        final rec = Rec.fromJson(Map<String, dynamic>.from(r as Map));
        records[rec.key] = rec;
      }
    } catch (e) {
      // Fișier stricat: îl păstrăm deoparte în loc să-l suprascriem.
      await f.copy('${f.path}.stricat');
    }
  }

  Future<void> _save() {
    final f = file;
    if (f == null) return Future.value();
    final body = jsonEncode({
      'ownerUid': ownerUid,
      'records': [for (final r in records.values) r.toJson()],
    });
    return _saving = _saving.then((_) async {
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(body, flush: true);
      await tmp.rename(f.path);
    }).catchError((Object e) {
      debugPrint('Salvare eșuată: $e');
    });
  }

  Future<void> flush() => _saving;

  void _changed() {
    _entries = null;
    notifyListeners();
    _save();
  }

  void put(String kind, String id, Map<String, dynamic> data,
      {bool deleted = false}) {
    final old = records['$kind:$id'];
    var now = DateTime.now().millisecondsSinceEpoch;
    if (old != null && now <= old.updatedAt) now = old.updatedAt + 1;
    final rec = Rec(kind, id, now, data, deleted: deleted);
    records[rec.key] = rec;
    onLocalChange?.call(rec);
    _changed();
  }

  /// Aplică înregistrări venite din cloud; câștigă cea mai nouă.
  void merge(Iterable<Rec> remote) {
    var any = false;
    for (final r in remote) {
      final mine = records[r.key];
      if (mine == null || r.updatedAt > mine.updatedAt) {
        records[r.key] = r;
        any = true;
      }
    }
    if (any) _changed();
  }

  /// Alt cont pe același dispozitiv: nu amestecăm datele.
  void adopt(String uid) {
    if (ownerUid != null && ownerUid != uid) records.clear();
    ownerUid = uid;
    _changed();
  }

  Iterable<Rec> _ofKind(String kind) =>
      records.values.where((r) => r.kind == kind);

  List<Entry> get entries => _entries ??= () {
        final map = {for (final e in seed) e.id: e};
        for (final r in _ofKind('entry')) {
          if (r.deleted) {
            map.remove(r.id);
          } else {
            map[r.id] = Entry.fromData(r.id, r.data);
          }
        }
        return map.values.toList()
          ..sort((a, b) => a.year.start.compareTo(b.year.start));
      }();

  List<Domain> get domains {
    final map = {for (final d in builtInDomains) d.id: d};
    for (final r in _ofKind('domain')) {
      if (r.deleted) {
        map.remove(r.id);
      } else {
        map[r.id] = Domain(r.id, r.data['name'] as String);
      }
    }
    return map.values.toList();
  }

  String domainName(String id) => domains
      .firstWhere((d) => d.id == id, orElse: () => const Domain('', ''))
      .name;

  void saveEntry(Entry e) => put('entry', e.id, e.toData());
  void deleteEntry(String id) => put('entry', id, {}, deleted: true);
  void saveDomain(Domain d) => put('domain', d.id, {'name': d.name});
  void deleteDomain(String id) => put('domain', id, {}, deleted: true);

  String newId() => 'u${DateTime.now().microsecondsSinceEpoch}';

  /// Entry-urile din domeniile alese (set gol = toate) și din intervalul de ani.
  List<Entry> entriesIn(Set<String> domainIds,
          [YearRange range = YearRange.all]) =>
      entries
          .where((e) =>
              (domainIds.isEmpty || e.domains.any(domainIds.contains)) &&
              range.contains(e.year))
          .toList();

  /// Cartonașe de an: anul -> evenimentele din acel an.
  Map<String, List<Entry>> yearCards(List<Entry> list) {
    final map = <String, List<Entry>>{};
    for (final e in list) {
      map.putIfAbsent(e.year.key, () => []).add(e);
    }
    return map;
  }

  CardProgress progress(Mode mode, String cardId) {
    final r = records['progress:${mode.name}_$cardId'];
    return r == null || r.deleted
        ? const CardProgress()
        : CardProgress.fromData(r.data);
  }

  void answer(Mode mode, String cardId, bool ok, {CardProgress? from}) {
    final before = from ?? progress(mode, cardId);
    put('progress', '${mode.name}_$cardId', before.answer(ok).toData());
    if (from == null) _countDay(ok);
  }

  void _countDay(bool ok) {
    final today = dayKey(DateTime.now());
    final d = records['day:$today']?.data;
    put('day', today, {
      'answers': (d?['answers'] as int? ?? 0) + 1,
      'correct': (d?['correct'] as int? ?? 0) + (ok ? 1 : 0),
    });
  }

  Map<String, int> get answersByDay =>
      {for (final r in _ofKind('day')) r.id: r.data['answers'] as int};

  int get streak => streakOf(answersByDay.keys.toSet(), DateTime.now());

  List<Entry> dailyEntries(DateTime date) {
    final cards = yearCards(entries);
    if (cards.isEmpty) return const [];
    return cards.values.elementAt(dailyIndex(date, cards.length));
  }

  /// Culorile alese pentru panouri: nume panou -> valoare ARGB.
  Map<String, int> get panelColors =>
      Map<String, int>.from(records['setting:colors']?.data ?? const {});

  void setPanelColor(String panel, int? value) {
    final map = panelColors;
    if (value == null) {
      map.remove(panel);
    } else {
      map[panel] = value;
    }
    put('setting', 'colors', map);
  }

  void resetPanelColors() => put('setting', 'colors', {});

  // Setări locale de dispozitiv (temă, notificări), tot în același fișier.

  /// 'system', 'light' sau 'dark'.
  String get theme =>
      records['setting:theme']?.data['mode'] as String? ?? 'system';

  void setTheme(String mode) => put('setting', 'theme', {'mode': mode});

  Map<String, dynamic> get reminder =>
      records['setting:reminder']?.data ??
      {'enabled': true, 'hour': 9, 'minute': 0};

  void setReminder(bool enabled, int hour, int minute) => put('setting',
      'reminder', {'enabled': enabled, 'hour': hour, 'minute': minute});
}
