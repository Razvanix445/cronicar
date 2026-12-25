import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'colors.dart';
import 'notifications.dart';
import 'screens/home.dart';
import 'screens/info.dart';
import 'store.dart';
import 'sync.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  final store = Store(
    parseSeed(await rootBundle.loadString('assets/entries.txt')),
    file: File('${dir.path}/date.json'),
  );
  await store.load();
  final sync = Sync(store);
  await sync.init();

  void openDaily() => _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => DailyScreen(store: store)));
  final reminders = Reminders(store, openDaily);

  final home = HomeScreen(store: store, sync: sync, reminders: reminders);
  runApp(ListenableBuilder(
    listenable: store,
    builder: (_, __) => MaterialApp(
      title: 'Cronicar',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigator,
      theme: themeFor(Brightness.light, store),
      darkTheme: themeFor(Brightness.dark, store),
      themeMode: ThemeMode.values.byName(store.theme),
      home: home,
    ),
  ));

  if (await reminders.init()) openDaily();
}
