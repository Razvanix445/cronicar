import 'package:flutter/material.dart' hide Page;

import '../art.dart';
import '../colors.dart';
import '../logic.dart';
import '../models.dart';
import '../notifications.dart';
import '../store.dart';
import '../sync.dart';
import '../ui.dart';
import '../year_range.dart';
import 'games.dart';
import 'info.dart';
import 'library.dart';

const dailyGoal = 20;

/// Cadrul aplicației: cinci pagini și bara de jos.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.sync,
    required this.reminders,
  });

  final Store store;
  final Sync sync;
  final Reminders reminders;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  Set<String> _domains = {};
  final _years = YearRangeInput();

  Store get _store => widget.store;

  @override
  void dispose() {
    _years.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Backdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(key: ValueKey(_tab), child: _page()),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Acasă'),
              NavigationDestination(
                  icon: Icon(Icons.style_outlined),
                  selectedIcon: Icon(Icons.style),
                  label: 'Joacă'),
              NavigationDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book),
                  label: 'Cronica'),
              NavigationDestination(
                  icon: Icon(Icons.emoji_events_outlined),
                  selectedIcon: Icon(Icons.emoji_events),
                  label: 'Progres'),
              NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Setări'),
            ],
          ),
        ),
      );

  Widget _page() => switch (_tab) {
        1 => _play(),
        2 => LibraryScreen(store: _store),
        3 => StatsScreen(store: _store),
        4 => SettingsScreen(
            store: _store, sync: widget.sync, reminders: widget.reminders),
        _ => _home(),
      };

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  void _start(int game, Set<String> domains, YearRange range) =>
      _open(switch (game) {
        0 => GameScreen(
            store: _store, mode: Mode.flip, domains: domains, range: range),
        1 => GameScreen(
            store: _store, mode: Mode.type, domains: domains, range: range),
        _ => OrderScreen(store: _store, domains: domains, range: range),
      });

  // ---------------- Acasă ----------------

  Widget _home() => ListenableBuilder(
        listenable: _store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _hero(),
            _narrow(Column(children: [
              Appear(index: 1, child: _goal()),
              const SizedBox(height: 20),
              Appear(
                index: 2,
                child: _mode(
                    0, 'Întoarce cartonașul', 'Vezi anul, spui povestea', {},
                    height: 128),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Appear(
                      index: 3,
                      child: _mode(1, 'Scrie anul', 'Din memorie', {})),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Appear(
                      index: 4,
                      child: _mode(2, 'Cronologia', 'Pune în ordine', {})),
                ),
              ]),
            ])),
            const SizedBox(height: 24),
            _narrow(_heading('Călătorește prin epoci')),
            const SizedBox(height: 12),
            _narrow(Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 14,
              children: [
                for (final d in _store.domains)
                  if (_store.entriesIn({d.id}).isNotEmpty) _medallion(d),
              ],
            )),
          ],
        ),
      );

  Widget _narrow(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: child),
        ),
      );

  Widget _heading(String text) => Align(
        alignment: Alignment.centerLeft,
        child: Text(text, style: serif.copyWith(fontSize: 20)),
      );

  Widget _hero() {
    final daily = _store.dailyEntries(DateTime.now());
    final streak = _store.streak;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: 290 + top,
      child: Stack(children: [
        const Positioned.fill(
          bottom: 40,
          child: ClipRRect(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
            child: Scene(),
          ),
        ),
        Positioned(
          top: top + 8,
          left: 18,
          right: 8,
          child: Row(children: [
            Expanded(
              child: Text('Cronicar',
                  style: serif.copyWith(fontSize: 30, color: Colors.white)),
            ),
            _pill(Icons.local_fire_department, '$streak',
                streak > 0 ? Colors.deepOrange : Colors.grey),
            IconButton(
              tooltip: dark ? 'Temă luminoasă' : 'Temă întunecată',
              color: Colors.white,
              icon: Icon(
                  dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
              onPressed: () => _store.setTheme(dark ? 'light' : 'dark'),
            ),
          ]),
        ),
        if (daily.isNotEmpty)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Appear(
                child: Material(
                  color: Panel.card.of(_store),
                  elevation: 8,
                  shape: const StadiumBorder(
                      side: BorderSide(color: gold, width: 2.5)),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _open(DailyScreen(store: _store)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 8, 24, 10),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('ANUL ZILEI',
                              style: TextStyle(
                                  color: gold, fontSize: 11, letterSpacing: 3)),
                          Text(daily.first.year.label,
                              style: serif.copyWith(
                                  fontSize: 34, color: Colors.white)),
                        ]),
                        const SizedBox(width: 12),
                        const Icon(Icons.arrow_forward, color: gold),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _pill(IconData icon, String text, Color color) => Tooltip(
        message: 'Zile la rând',
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 2),
            Text(text,
                style: serif.copyWith(fontSize: 16, color: Colors.black87)),
          ]),
        ),
      );

  Widget _goal() {
    final done = _store.answersByDay[dayKey(DateTime.now())] ?? 0;
    final full = done >= dailyGoal;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(children: [
        Icon(full ? Icons.verified : Icons.flag_circle,
            color: full ? okColor : gold, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(full
                ? 'Ținta de azi e atinsă!'
                : 'Ținta de azi: $done din $dailyGoal'),
            const SizedBox(height: 6),
            TweenAnimationBuilder<double>(
              tween: Tween(end: (done / dailyGoal).clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 12,
                color: full ? okColor : gold,
                backgroundColor: gold.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Bloc colorat de joc, cu un simbol mare decupat în colț.
  Widget _mode(int game, String title, String subtitle, Set<String> domains,
      {double height = 140, bool useYears = false}) {
    const icons = [Icons.style, Icons.draw, Icons.hourglass_bottom];
    const panels = [Panel.flip, Panel.type, Panel.order];
    final icon = icons[game];
    final a = panels[game].of(_store);
    final b = Color.lerp(a, Colors.black, 0.3)!;
    return Material(
      elevation: 5,
      shadowColor: b,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [a, b]),
        ),
        child: InkWell(
          onTap: () =>
              _start(game, domains, useYears ? _years.range : YearRange.all),
          // Înălțime minimă: cu text mărit, blocul crește în loc să taie.
          child: ConstrainedBox(
            constraints:
                BoxConstraints(minHeight: height, minWidth: double.infinity),
            child: Stack(alignment: Alignment.bottomLeft, children: [
              Positioned(
                right: -14,
                bottom: -18,
                child: Transform.rotate(
                  angle: -0.25,
                  child: Icon(icon,
                      size: height * 0.85,
                      color: Colors.white.withOpacity(0.22)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: serif.copyWith(
                              fontSize: 21, color: Colors.white)),
                      Text(subtitle,
                          style: const TextStyle(color: Colors.white)),
                    ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  double _mastery(String domain) {
    final list = _store.entriesIn({domain});
    var sum = 0;
    for (final e in list) {
      sum += _store.progress(Mode.type, e.id).level - 1;
      sum += _store.progress(Mode.flip, e.year.key).level - 1;
    }
    return sum / (list.length * 2 * (maxLevel - 1));
  }

  Widget _medallion(Domain d) {
    final color = domainColor(d.id);
    return SizedBox(
      width: 104,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _sheet(d),
        child: Column(children: [
          Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 76,
              height: 76,
              child: CircularProgressIndicator(
                value: _mastery(d.id),
                strokeWidth: 5,
                color: gold,
                backgroundColor: color.withOpacity(0.25),
              ),
            ),
            CircleAvatar(
              radius: 31,
              backgroundColor: color,
              child: Icon(domainIcon(d.id), color: Colors.white, size: 30),
            ),
          ]),
          const SizedBox(height: 6),
          Text(d.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium),
        ]),
      ),
    );
  }

  void _sheet(Domain d) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (c) => SafeArea(
          child: SingleChildScrollView(
            // Loc pentru tastatură când scrie anii.
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
            child: ListenableBuilder(
              listenable: _years,
              builder: (_, __) =>
                  Column(mainAxisSize: MainAxisSize.min, children: [
                Text(d.name,
                    style:
                        serif.copyWith(fontSize: 22, color: domainColor(d.id))),
                Text('${_store.entriesIn({
                      d.id
                    }, _years.range).length} entry-uri în joc'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: YearRangeFields(_years),
                ),
                for (final (i, icon, label) in const [
                  (0, Icons.style, 'Întoarce cartonașul'),
                  (1, Icons.draw, 'Scrie anul'),
                  (2, Icons.hourglass_bottom, 'Cronologia'),
                ])
                  ListTile(
                    leading: Icon(icon, color: domainColor(d.id)),
                    title: Text(label),
                    onTap: () {
                      Navigator.pop(c);
                      _start(i, {d.id}, _years.range);
                    },
                  ),
              ]),
            ),
          ),
        ),
      );

  // ---------------- Joacă ----------------

  Widget _play() => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Joacă')),
        body: Page(
          child: ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              // Un domeniu șters nu mai rămâne selectat.
              final ids = _store.domains.map((d) => d.id).toSet();
              final chosen = _domains.intersection(ids);
              return ListView(children: [
                _heading('Din ce domenii?'),
                const SizedBox(height: 10),
                DomainFilter(
                  domains: _store.domains,
                  selected: chosen,
                  onChanged: (v) => setState(() => _domains = v),
                ),
                const SizedBox(height: 20),
                _heading('Între ce ani?'),
                const Text('Lasă gol ca să iei toți anii.'),
                const SizedBox(height: 10),
                YearRangeFields(_years),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: _years,
                  builder: (_, __) => Text(
                      '${_store.entriesIn(chosen, _years.range).length} entry-uri în joc',
                      style: serif.copyWith(fontSize: 18)),
                ),
                const SizedBox(height: 12),
                _mode(0, 'Întoarce cartonașul', 'Vezi anul, spui povestea',
                    chosen,
                    useYears: true),
                const SizedBox(height: 14),
                _mode(1, 'Scrie anul', 'Vezi evenimentul, tastezi anul', chosen,
                    useYears: true),
                const SizedBox(height: 14),
                _mode(2, 'Cronologia', 'Pune 5 evenimente în ordine', chosen,
                    useYears: true),
              ]);
            },
          ),
        ),
      );
}
