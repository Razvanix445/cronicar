import 'package:flutter/material.dart' hide Page;

import '../art.dart';
import '../colors.dart';
import '../logic.dart';
import '../notifications.dart';
import '../store.dart';
import '../sync.dart';
import '../ui.dart';

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key, required this.store});
  final Store store;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    final entries = widget.store.dailyEntries(DateTime.now());
    return Backdrop(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Anul zilei')),
      body: Page(
        child: entries.isEmpty
            ? const Center(child: Text('Biblioteca e goală.'))
            : Appear(
                child: FlipCard(
                  showBack: _flipped,
                  onTap: () => setState(() => _flipped = !_flipped),
                  front: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.wb_sunny_outlined, size: 48, color: gold),
                    const SizedBox(height: 16),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(entries.first.year.label,
                          style: serif.copyWith(
                              fontSize: 64, color: const Color(0xFFFFE9B8))),
                    ),
                    const SizedBox(height: 16),
                    const Text('Atinge ca să afli ce s-a întâmplat'),
                  ]),
                  back: EventList(entries, store: widget.store),
                ),
              ),
      ),
    ));
  }
}

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.store});
  final Store store;

  double _mastery(Iterable<String> ids, Mode mode) {
    var sum = 0.0;
    var n = 0;
    for (final id in ids) {
      sum += (store.progress(mode, id).level - 1) / (maxLevel - 1);
      n++;
    }
    return n == 0 ? 0 : sum / n;
  }

  @override
  Widget build(BuildContext context) {
    final byDay = store.answersByDay;
    final now = DateTime.now();
    final days = [
      for (var i = 13; i >= 0; i--) DateTime(now.year, now.month, now.day - i)
    ];
    final peak = days.fold(1, (m, d) {
      final v = byDay[dayKey(d)] ?? 0;
      return v > m ? v : m;
    });
    final hard = store.entries
        .where((e) => store.progress(Mode.type, e.id).wrong > 0)
        .toList()
      ..sort((a, b) => store
          .progress(Mode.type, b.id)
          .wrong
          .compareTo(store.progress(Mode.type, a.id).wrong));
    final title = Theme.of(context).textTheme.titleMedium;

    return Backdrop(
        child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Progresul meu')),
      body: Page(
        child: ListView(children: [
          _total(context),
          const SizedBox(height: 20),
          Text('Răspunsuri în ultimele 14 zile', style: title),
          const SizedBox(height: 8),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Tooltip(
                      message:
                          '${d.day}.${d.month}: ${byDay[dayKey(d)] ?? 0} răspunsuri',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                                begin: 0, end: (byDay[dayKey(d)] ?? 0) / peak),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutBack,
                            builder: (_, v, __) => Container(
                              height: 4 + 80 * v,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                  color: gold,
                                  borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                          Text('${d.day}',
                              style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Stăpânire pe domenii', style: title),
          for (final d in store.domains)
            if (store.entriesIn({d.id}).isNotEmpty)
              _domainCard(context, d.name, d.id),
          if (hard.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Cele mai grele la „Scrie anul”', style: title),
            for (final e in hard.take(10))
              Card(
                child: ListTile(
                  title: Text('${e.year.label} · ${e.description}'),
                  trailing: Text('${store.progress(Mode.type, e.id).wrong}×',
                      style: const TextStyle(color: badColor)),
                ),
              ),
          ],
        ]),
      ),
    ));
  }

  Widget _total(BuildContext context) {
    final all = store.entries;
    final value = (_mastery(store.yearCards(all).keys, Mode.flip) +
            _mastery(all.map((e) => e.id), Mode.type)) /
        2;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => Stack(alignment: Alignment.center, children: [
            SizedBox(
              width: 160,
              height: 160,
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: 16,
                color: gold,
                backgroundColor: burgundy.withOpacity(0.2),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${(v * 100).round()}%',
                  style: serif.copyWith(fontSize: 38)),
              const Text('stăpânit'),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _domainCard(BuildContext context, String name, String id) {
    final list = store.entriesIn({id});
    final color = domainColor(id);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(children: [
        CircleAvatar(
            backgroundColor: color,
            child: Icon(domainIcon(id), color: Colors.white)),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: serif.copyWith(fontSize: 16)),
            _bar('Întoarce', _mastery(store.yearCards(list).keys, Mode.flip),
                color),
            _bar('Scrie', _mastery(list.map((e) => e.id), Mode.type), color),
          ]),
        ),
      ]),
    );
  }

  Widget _bar(String label, double value, Color color) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          SizedBox(width: 70, child: Text(label)),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: color,
                backgroundColor: color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          SizedBox(
              width: 46,
              child:
                  Text('${(value * 100).round()}%', textAlign: TextAlign.end)),
        ]),
      );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.sync,
    required this.reminders,
  });

  final Store store;
  final Sync sync;
  final Reminders reminders;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _mail = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _mail.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action, [String? done]) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = error ?? done;
    });
  }

  Future<void> _setReminder(bool enabled, int hour, int minute) async {
    widget.store.setReminder(enabled, hour, minute);
    await widget.reminders.reschedule();
  }

  @override
  Widget build(BuildContext context) => Backdrop(
          child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Setări')),
        body: Page(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.store, widget.sync]),
            builder: (context, _) {
              final r = widget.store.reminder;
              final time =
                  TimeOfDay(hour: r['hour'] as int, minute: r['minute'] as int);
              final enabled = r['enabled'] == true;
              return ListView(children: [
                ..._account(),
                const Divider(height: 32),
                const Text('Temă'),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'system', label: Text('Sistem')),
                    ButtonSegment(value: 'light', label: Text('Luminoasă')),
                    ButtonSegment(value: 'dark', label: Text('Întunecată')),
                  ],
                  selected: {widget.store.theme},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => widget.store.setTheme(s.first),
                ),
                const Divider(height: 32),
                ColorSettings(store: widget.store),
                const Divider(height: 32),
                if (Reminders.supported) ...[
                  SwitchListTile(
                    title: const Text('Anul zilei, ca notificare'),
                    value: enabled,
                    onChanged: (v) => _setReminder(v, time.hour, time.minute),
                  ),
                  ListTile(
                    enabled: enabled,
                    title: const Text('Ora'),
                    trailing: Text(time.format(context)),
                    onTap: () async {
                      final picked = await showTimePicker(
                          context: context, initialTime: time);
                      if (picked != null) {
                        await _setReminder(true, picked.hour, picked.minute);
                      }
                    },
                  ),
                ] else
                  const Text('Notificarea zilnică apare doar pe telefon.'),
              ]);
            },
          ),
        ),
      ));

  List<Widget> _account() {
    final sync = widget.sync;
    if (!sync.available) {
      return const [
        Text('Sincronizarea nu e configurată încă. '
            'Datele se păstrează pe acest dispozitiv.'),
      ];
    }
    if (sync.email != null) {
      return [
        ListTile(
          leading: const Icon(Icons.cloud_done_outlined, color: okColor),
          title: Text(sync.email!),
          subtitle: Text(sync.error ?? 'Sincronizare activă'),
        ),
        OutlinedButton(
            onPressed: sync.signOut, child: const Text('Deconectare')),
      ];
    }
    final mail = _mail.text.trim;
    return [
      TextField(
        controller: _mail,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(
            labelText: 'Email', border: OutlineInputBorder()),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _password,
        obscureText: true,
        decoration: const InputDecoration(
            labelText: 'Parolă', border: OutlineInputBorder()),
      ),
      if (_message != null)
        Padding(padding: const EdgeInsets.all(8), child: Text(_message!)),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: _busy
            ? null
            : () => _run(() => sync.signIn(mail(), _password.text)),
        child: const Text('Intră în cont'),
      ),
      TextButton(
        onPressed: _busy
            ? null
            : () =>
                _run(() => sync.signIn(mail(), _password.text, create: true)),
        child: const Text('Creează cont nou'),
      ),
      TextButton(
        onPressed: _busy
            ? null
            : () => _run(() => sync.resetPassword(mail()),
                'Ți-am trimis un email de resetare.'),
        child: const Text('Am uitat parola'),
      ),
    ];
  }
}
