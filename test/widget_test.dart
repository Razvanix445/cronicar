import 'dart:io';
import 'dart:math';

import 'package:cartonase_istorie/art.dart';
import 'package:cartonase_istorie/colors.dart';
import 'package:cartonase_istorie/logic.dart';
import 'package:cartonase_istorie/models.dart';
import 'package:cartonase_istorie/notifications.dart';
import 'package:cartonase_istorie/screens/games.dart';
import 'package:cartonase_istorie/screens/home.dart';
import 'package:cartonase_istorie/screens/info.dart';
import 'package:cartonase_istorie/screens/library.dart';
import 'package:cartonase_istorie/store.dart';
import 'package:cartonase_istorie/sync.dart';
import 'package:cartonase_istorie/ui.dart';
import 'package:cartonase_istorie/year_range.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_test/flutter_test.dart';

List<Entry> seed() => parseSeed(File('assets/entries.txt').readAsStringSync());

Future<void> show(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester
      .pumpWidget(MaterialApp(theme: appTheme(Brightness.light), home: home));
  await tester.pumpAndSettle();
}

void main() {
  Drift.enabled = false;

  test('toate entry-urile se citesc, cu id unic și domenii cunoscute', () {
    final list = seed();
    expect(list.length, 248);
    expect(list.map((e) => e.id).toSet().length, list.length);
    final known = builtInDomains.map((d) => d.id).toSet();
    expect(list.every((e) => e.domains.every(known.contains)), isTrue);
  });

  test('verificarea anului', () {
    expect(YearValue.parse('1646').matches('1646', bc: false), isTrue);
    expect(YearValue.parse('1646').matches('1646', bc: true), isFalse);
    expect(YearValue.parse('-76/-74').matches('74', bc: true), isTrue);
    expect(YearValue.parse('685..695').matches('685-695', bc: false), isTrue);
    expect(YearValue.parse('685..695').matches('690', bc: false), isFalse);
    expect(YearValue.parse('~-500').label, '~500 î.Hr.');
  });

  test('anii din descriere care dau răspunsul sunt ascunși', () {
    final e = seed().firstWhere((e) => e.id == 's205');
    expect(e.maskedDescription.contains('1848'), isFalse);
  });

  test('nivelurile urcă cu 1, coboară cu 3 și rămân între 1 și 10', () {
    var p = const CardProgress();
    for (var i = 0; i < 20; i++) {
      p = p.answer(true);
    }
    expect(p.level, 10);
    expect(p.answer(false).level, 7);
    expect(const CardProgress().answer(false).level, 1);
  });

  test('cartonașele de nivel mic apar mult mai des', () {
    final picker = Picker(Random(1));
    final ids = List.generate(40, (i) => '$i');
    var low = 0;
    for (var i = 0; i < 2000; i++) {
      final id = picker.next(
          ids, (id) => CardProgress(level: int.parse(id) < 20 ? 1 : 10));
      if (int.parse(id) < 20) low++;
    }
    expect(low, greaterThan(1400));
  });

  test('datele se salvează, se reîncarcă și câștigă varianta nouă', () async {
    final dir = await Directory.systemTemp.createTemp('cronicar');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/date.json');
    final a = Store(seed(), file: file);
    a.answer(Mode.type, 's1', true);
    a.deleteEntry('s2');
    await a.flush();
    final b = Store(seed(), file: file);
    await b.load();
    expect(b.progress(Mode.type, 's1').level, 2);
    expect(b.entries.length, 247);
    b.merge([Rec('entry', 's2', 1, {}, deleted: false)]);
    expect(b.entries.length, 247, reason: 'o modificare veche se ignoră');
    await b.flush();
  });

  testWidgets('toate ecranele se afișează pe un telefon mic', (tester) async {
    final store = Store(seed());
    final sync = Sync(store);
    final reminders = Reminders(store, () {});
    await show(
        tester, HomeScreen(store: store, sync: sync, reminders: reminders));
    for (final screen in <Widget>[
      DailyScreen(store: store),
      StatsScreen(store: store),
      LibraryScreen(store: store),
      DomainsScreen(store: store),
      EntryEditor(store: store),
      OrderScreen(store: store, domains: const {}),
      SettingsScreen(store: store, sync: sync, reminders: reminders),
    ]) {
      await show(tester, screen);
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType}');
    }
  });

  test('tema aleasă se păstrează', () {
    final store = Store(seed());
    expect(store.theme, 'system');
    store.setTheme('dark');
    expect(store.theme, 'dark');
  });

  testWidgets('bara de jos schimbă paginile', (tester) async {
    final store = Store(seed());
    await show(
        tester,
        HomeScreen(
            store: store,
            sync: Sync(store),
            reminders: Reminders(store, () {})));
    for (final tab in ['Joacă', 'Cronica', 'Progres', 'Setări', 'Acasă']) {
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text(tab)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('culoarea unui panou se alege și se resetează', (tester) async {
    final store = Store(seed());
    await show(
        tester,
        Scaffold(
            body: ListenableBuilder(
                listenable: store,
                builder: (_, __) => SingleChildScrollView(
                    child: ColorSettings(store: store)))));
    await tester.tap(find.text('Scrie anul'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Slider).first, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(Panel.type.of(store), isNot(Panel.type.original));
    expect(Panel.flip.of(store), Panel.flip.original);
    await tester.ensureVisible(find.text('Culoarea originală'));
    await tester.tap(find.text('Culoarea originală'));
    await tester.pumpAndSettle();
    expect(Panel.type.of(store), Panel.type.original);
    expect(tester.takeException(), isNull);
  });

  test('intervalul de ani filtrează întrebările', () {
    final store = Store(seed());
    expect(store.entriesIn({}).length, 248);
    final list = store.entriesIn({'pr'}, const YearRange(1600, 1700));
    expect(list, isNotEmpty);
    expect(
        list.every((e) =>
            e.domains.contains('pr') &&
            e.year.years.any((y) => y >= 1594 && y <= 1700)),
        isTrue);
    // Capete inversate, un singur capăt, ani î.Hr. și intervale suprapuse.
    expect(store.entriesIn({'pr'}, const YearRange(1700, 1600)).length,
        list.length);
    expect(
        const YearRange(-200, -100).contains(YearValue.parse('-168')), isTrue);
    expect(
        const YearRange(null, -100).contains(YearValue.parse('14')), isFalse);
    expect(const YearRange(690, 700).contains(YearValue.parse('685..695')),
        isTrue);
  });

  testWidgets('anii scriși în Joacă ajung în joc', (tester) async {
    final store = Store(seed());
    await show(
        tester,
        HomeScreen(
            store: store,
            sync: Sync(store),
            reminders: Reminders(store, () {})));
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Joacă')));
    await tester.pumpAndSettle();
    final scroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Până la anul'), 200,
        scrollable: scroll);
    await tester.enterText(find.byType(TextField).first, '1969');
    await tester.enterText(find.byType(TextField).last, '1992');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Scrie anul'), 200,
        scrollable: scroll);
    expect(find.text('2 entry-uri în joc'), findsOneWidget);
    await tester.tap(find.text('Scrie anul'));
    await tester.pumpAndSettle();
    final game = tester.widget<GameScreen>(find.byType(GameScreen));
    expect((game.range.from, game.range.to), (1969, 1992));
    expect(tester.takeException(), isNull);
  });

  testWidgets('o tură completă la întoarce cartonașul', (tester) async {
    final store = Store(seed());
    await show(tester,
        GameScreen(store: store, mode: Mode.flip, domains: const {'pr'}));
    for (var i = 0; i < roundSize; i++) {
      await tester.tap(find.text('Întoarce'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Am știut'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Încă o tură'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('răspunsul greșit la scris poate fi acceptat manual',
      (tester) async {
    final store = Store(seed());
    await show(
        tester, GameScreen(store: store, mode: Mode.type, domains: const {}));
    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.text('Verifică'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Consideră răspunsul corect'));
    await tester.pumpAndSettle();
    final progress = store.records.values.where((r) => r.kind == 'progress');
    expect(progress.single.data['level'], 2);
    expect(progress.single.data['wrong'], 0);
    expect(tester.takeException(), isNull);
  });
}
