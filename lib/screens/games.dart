import 'dart:math';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter/services.dart';

import '../art.dart';
import '../logic.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';
import '../year_range.dart';

const roundSize = 20;

/// O tură de 20 de cartonașe, comună celor două moduri.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.store,
    required this.mode,
    required this.domains,
    this.range = YearRange.all,
  });

  final Store store;
  final Mode mode;
  final Set<String> domains;
  final YearRange range;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final _picker = Picker();
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final Map<String, List<Entry>> _cards;

  late String _id;
  int _turn = 0;
  int _done = 0;
  int _good = 0;
  int _shake = 0;
  bool _flipped = false;
  bool _bc = false;
  bool? _result;
  CardProgress? _before;

  bool get _isFlip => widget.mode == Mode.flip;
  Store get _store => widget.store;

  @override
  void initState() {
    super.initState();
    final list = _store.entriesIn(widget.domains, widget.range);
    _cards = _isFlip
        ? _store.yearCards(list)
        : {
            for (final e in list) e.id: [e]
          };
    if (_cards.isNotEmpty) _draw();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _draw() {
    _id = _picker.next(
        _cards.keys.toList(), (id) => _store.progress(widget.mode, id));
    _turn++;
    _flipped = false;
    _result = null;
    _before = null;
    _input.clear();
  }

  void _next() => setState(() {
        _done++;
        if (_done < roundSize) _draw();
      });

  void _restart() => setState(() {
        _done = 0;
        _good = 0;
        _draw();
      });

  void _judge(bool knew) {
    _store.answer(widget.mode, _id, knew);
    if (knew) _good++;
    _next();
  }

  void _check() {
    if (_result != null || _input.text.trim().isEmpty) return;
    final ok = _cards[_id]!.first.year.matches(_input.text, bc: _bc);
    HapticFeedback.mediumImpact();
    setState(() {
      _before = _store.progress(widget.mode, _id);
      _result = ok;
      if (ok) {
        _good++;
      } else {
        _shake++;
      }
    });
    _store.answer(widget.mode, _id, ok);
  }

  /// Pentru o greșeală de tastare sau un răspuns pe care îl consideră bun.
  void _override() {
    _store.answer(widget.mode, _id, true, from: _before);
    setState(() {
      _result = true;
      _good++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _isFlip ? 'Întoarce cartonașul' : 'Scrie anul';
    return Backdrop(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(title)),
      body: Page(
        child: _cards.isEmpty
            ? const Center(
                child: Text('Nu există entry-uri în domeniile și anii aleși.'))
            : _done >= roundSize
                ? _summary()
                : Column(children: [
                    _header(),
                    const SizedBox(height: 8),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 350),
                        transitionBuilder: (child, a) => SlideTransition(
                          position: Tween(
                            begin: const Offset(0.25, 0),
                            end: Offset.zero,
                          ).animate(a),
                          child: FadeTransition(opacity: a, child: child),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(_turn),
                          child: _isFlip ? _flipBody() : _typeBody(),
                        ),
                      ),
                    ),
                  ]),
      ),
    ));
  }

  Widget _header() => Column(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: _done / roundSize),
          duration: const Duration(milliseconds: 400),
          builder: (_, v, __) => LinearProgressIndicator(
              value: v, color: gold, borderRadius: BorderRadius.circular(8)),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${_done + 1}/$roundSize'),
            LevelBar(_store.progress(widget.mode, _id).level),
          ],
        ),
      ]);

  Widget _flipBody() {
    final entries = _cards[_id]!;
    final year = entries.first.year;
    void flip() => setState(() => _flipped = !_flipped);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): flip,
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          if (_flipped) _judge(true);
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          if (_flipped) _judge(false);
        },
      },
      child: Focus(
        autofocus: true,
        child: Column(children: [
          Expanded(
            child: FlipCard(
              showBack: _flipped,
              onTap: flip,
              front: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(year.label,
                    style: serif.copyWith(
                        fontSize: 56, color: const Color(0xFFFFE9B8))),
                const SizedBox(height: 16),
                Text(entries.length == 1
                    ? 'Ce s-a întâmplat?'
                    : 'Ce s-a întâmplat? (${entries.length} evenimente)'),
                const SizedBox(height: 32),
                const Icon(Icons.touch_app_outlined, color: gold),
              ]),
              back: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(year.label,
                    style: serif.copyWith(fontSize: 26, color: gold)),
                const SizedBox(height: 16),
                EventList(entries, store: _store),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _flipped
                ? Row(key: const ValueKey('judge'), children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: badColor,
                            foregroundColor: Colors.white),
                        onPressed: () => _judge(false),
                        icon: const Icon(Icons.close),
                        label: const Text('N-am știut'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: okColor,
                            foregroundColor: Colors.white),
                        onPressed: () => _judge(true),
                        icon: const Icon(Icons.check),
                        label: const Text('Am știut'),
                      ),
                    ),
                  ])
                : SizedBox(
                    key: const ValueKey('flip'),
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: flip, child: const Text('Întoarce')),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _typeBody() {
    final e = _cards[_id]!.first;
    final r = _result;
    return Stack(children: [
      Column(children: [
        Expanded(
          child: Shake(
            count: _shake,
            child: Face(
              tint: r == null ? null : (r ? okColor : badColor),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  r == null ? e.maskedDescription : e.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (r != null) ...[
                  const SizedBox(height: 20),
                  Icon(r ? Icons.check_circle : Icons.cancel,
                      size: 40, color: r ? okColor : badColor),
                  _bigYear(e.year),
                  if (e.day.isNotEmpty) Text(e.day),
                  if (e.details.isNotEmpty)
                    Text(e.details, textAlign: TextAlign.center),
                ],
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (r == null) ...[
          Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.datetime,
                textAlign: TextAlign.center,
                style: serif.copyWith(fontSize: 24),
                decoration: const InputDecoration(
                    hintText: 'Anul', border: OutlineInputBorder()),
                onSubmitted: (_) => _check(),
              ),
            ),
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('î.Hr.'),
              selected: _bc,
              onSelected: (v) {
                setState(() => _bc = v);
                _focus.requestFocus();
              },
            ),
          ]),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child:
                FilledButton(onPressed: _check, child: const Text('Verifică')),
          ),
        ] else ...[
          if (!r)
            TextButton(
                onPressed: _override,
                child: const Text('Consideră răspunsul corect')),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                autofocus: true,
                onPressed: _next,
                child: const Text('Următorul')),
          ),
        ],
      ]),
      if (r == true) const Positioned.fill(child: Confetti()),
    ]);
  }

  Widget _bigYear(YearValue y) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(y.label,
            style: serif.copyWith(
                fontSize: 56, color: Theme.of(context).colorScheme.primary)),
      );

  Widget _summary() {
    final ratio = _good / roundSize;
    return Stack(children: [
      Center(
        child: Appear(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ratio >= 0.8 ? Icons.emoji_events : Icons.menu_book,
                size: 88, color: gold),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _good.toDouble()),
              duration: const Duration(milliseconds: 900),
              builder: (_, v, __) => Text('${v.round()}/$roundSize',
                  style: serif.copyWith(fontSize: 56)),
            ),
            Text(ratio >= 0.8
                ? 'Excelent! Ai stăpânit tura asta.'
                : 'Cele greșite vor reveni mai des.'),
            const SizedBox(height: 28),
            FilledButton(onPressed: _restart, child: const Text('Încă o tură')),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Înapoi')),
          ]),
        ),
      ),
      if (ratio >= 0.8) const Positioned.fill(child: Confetti()),
    ]);
  }
}

/// Aranjează 5 evenimente în ordine cronologică.
class OrderScreen extends StatefulWidget {
  const OrderScreen(
      {super.key,
      required this.store,
      required this.domains,
      this.range = YearRange.all});
  final Store store;
  final Set<String> domains;
  final YearRange range;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  List<Entry> _items = [];
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    final pool = [...widget.store.entriesIn(widget.domains, widget.range)]
      ..shuffle(Random());
    final years = <int>{};
    _items = [
      for (final e in pool)
        if (years.length < 5 && years.add(e.year.start)) e
    ];
    _checked = false;
  }

  List<Entry> get _sorted =>
      [..._items]..sort((a, b) => a.year.start.compareTo(b.year.start));

  @override
  Widget build(BuildContext context) {
    final sorted = _sorted;
    final allRight = List.generate(_items.length, (i) => i)
        .every((i) => _items[i] == sorted[i]);
    return Backdrop(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Cronologia')),
      body: Page(
        child: _items.length < 2
            ? const Center(
                child: Text(
                    'E nevoie de măcar 2 ani diferiți: lărgește alegerea.'))
            : Stack(children: [
                Column(children: [
                  const Text('Trage-le în ordine: cel mai vechi sus.'),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ReorderableListView(
                      buildDefaultDragHandles: false,
                      onReorder: (from, to) {
                        if (_checked) return;
                        setState(() {
                          if (to > from) to--;
                          _items.insert(to, _items.removeAt(from));
                        });
                      },
                      children: [
                        for (var i = 0; i < _items.length; i++)
                          ReorderableDragStartListener(
                            key: ValueKey(_items[i].id),
                            index: i,
                            enabled: !_checked,
                            child: _tile(_items[i],
                                _checked ? _items[i] == sorted[i] : null),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => setState(() {
                        if (!_checked) {
                          _checked = true;
                        } else {
                          _deal();
                        }
                      }),
                      child: Text(_checked ? 'Altă rundă' : 'Verifică'),
                    ),
                  ),
                ]),
                if (_checked && allRight)
                  const Positioned.fill(child: Confetti()),
              ]),
      ),
    ));
  }

  Widget _tile(Entry e, bool? ok) => Card(
        child: ListTile(
          leading: Icon(
            ok == null
                ? Icons.drag_indicator
                : (ok ? Icons.check_circle : Icons.cancel),
            color: ok == null ? gold : (ok ? okColor : badColor),
          ),
          title: Text(_checked ? e.description : e.maskedDescription),
          subtitle: _checked
              ? Text(e.year.label,
                  style: serif.copyWith(fontSize: 18, color: gold))
              : null,
        ),
      );
}
