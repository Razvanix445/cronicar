import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'store.dart';

/// Notificarea zilnică "Anul zilei". Se programează local, pe Android,
/// pentru următoarele 30 de zile, și se reîmprospătează la fiecare deschidere.
class Reminders {
  Reminders(this.store, this.onOpen);

  final Store store;
  final VoidCallback onOpen;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _queue = Future.value();

  static bool get supported => !kIsWeb && Platform.isAndroid;

  /// Întoarce true dacă aplicația a fost pornită din notificare.
  Future<bool> init() async {
    if (!supported) return false;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(
          tz.getLocation(await FlutterTimezone.getLocalTimezone()));
      await _plugin.initialize(
        const InitializationSettings(
            android: AndroidInitializationSettings('ic_notification')),
        onDidReceiveNotificationResponse: (_) => onOpen(),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      await reschedule();
      return launch?.didNotificationLaunchApp ?? false;
    } catch (e) {
      debugPrint('Notificări indisponibile: $e');
      return false;
    }
  }

  Future<void> reschedule() =>
      _queue = _queue.then((_) => _reschedule()).catchError(
          (Object e) => debugPrint('Programarea notificărilor a eșuat: $e'));

  Future<void> _reschedule() async {
    if (!_ready) return;
    await _plugin.cancelAll();
    final settings = store.reminder;
    if (settings['enabled'] != true) return;
    final now = tz.TZDateTime.now(tz.local);
    for (var i = 0; i < 30; i++) {
      final at = tz.TZDateTime(tz.local, now.year, now.month, now.day + i,
          settings['hour'] as int, settings['minute'] as int);
      if (!at.isAfter(now)) continue;
      final entries = store.dailyEntries(at);
      if (entries.isEmpty) return;
      await _plugin.zonedSchedule(
        i,
        'Anul zilei: ${entries.first.year.label}',
        'Îți amintești ce s-a întâmplat? Atinge ca să verifici.',
        at,
        const NotificationDetails(
          android: AndroidNotificationDetails('an_zilei', 'Anul zilei',
              channelDescription: 'Un an de reținut în fiecare zi'),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
