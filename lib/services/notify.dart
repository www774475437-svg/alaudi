import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The reminders the phone makes by itself, with no network: the adhkar of the morning and evening, sleep,
/// Friday's Kahf, a daily benefit, and the call to each prayer.
class Notify extends ChangeNotifier {
  Notify._();
  static final Notify I = Notify._();
  final _p = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool get can => !kIsWeb;

  /// What opens when a reminder is touched (set by the shell): adhkar, quran, home, prayer.
  void Function(String where)? onOpen;
  String? _pending;

  /// key → (id, title, words, hour, minute, weekday or 0 for every day, where it leads)
  static const kinds = <String, (int, String, String, int, int, int, String)>{
    'morning': (11, 'أذكار الصباح', 'ابدأ يومك بذكر الله', 6, 0, 0, 'adhkar'),
    'evening': (12, 'أذكار المساء', 'اختم نهارك بذكر الله', 17, 0, 0, 'adhkar'),
    'sleep': (13, 'أذكار النوم', 'أذكار النوم قبل أن تنام', 22, 0, 0, 'adhkar'),
    'kahf': (14, 'سورة الكهف', 'اليوم الجمعة، فلا تنس سورة الكهف والصلاة على النبي ﷺ', 9, 0, DateTime.friday, 'quran'),
    'daily': (15, 'درس اليوم', 'خصّص وقتًا اليوم لدرس من دروس الشيخ', 20, 0, 0, 'home'),
  };
  final Map<String, bool> on = {};
  final Map<String, (int, int)> at = {};

  Future<void> start() async {
    if (!can) return;
    final p = await SharedPreferences.getInstance();
    for (final k in kinds.entries) {
      on[k.key] = p.getBool('rem_${k.key}') ?? false;
      final m = p.getInt('remAt_${k.key}') ?? (k.value.$4 * 60 + k.value.$5);
      at[k.key] = (m ~/ 60, m % 60);
    }
    try {
      tzdata.initializeTimeZones();
      await _p.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
        onDidReceiveNotificationResponse: (r) => _open(r.payload ?? ''),
      );
      _ready = true;
      final first = await _p.getNotificationAppLaunchDetails();
      if (first?.didNotificationLaunchApp ?? false) _open(first!.notificationResponse?.payload ?? '');
      for (final k in kinds.keys) {
        if (on[k] == true) await _set(k); // renewed at each opening, so a change of the clock is followed
      }
    } catch (_) {}
    notifyListeners();
  }

  void _open(String where) => onOpen == null ? _pending = where : onOpen!(where);
  void attach(void Function(String) f) {
    onOpen = f;
    final w = _pending;
    _pending = null;
    if (w != null) f(w);
  }

  /// The phone's leave to show notifications: asked only when he turns one on.
  Future<bool> ask({bool quiet = false}) async {
    if (!_ready) return false;
    try {
      final ios = _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        if ((await ios.checkPermissions())?.isEnabled ?? false) return true;
        return quiet ? false : await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      }
      final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (quiet) return await a?.areNotificationsEnabled() ?? true;
      return await a?.requestNotificationsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  static const _look = NotificationDetails(
    android: AndroidNotificationDetails('reminders', 'التذكيرات', channelDescription: 'الأذكار وسورة الكهف ودرس اليوم', importance: Importance.high, priority: Priority.high),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
  );
  static const _call = NotificationDetails(
    android: AndroidNotificationDetails('prayer', 'أوقات الصلاة', channelDescription: 'تنبيه عند دخول وقت الصلاة', importance: Importance.high, priority: Priority.high),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
  );

  Future<void> _set(String k) async {
    final v = kinds[k]!;
    await _p.cancel(v.$1);
    if (on[k] != true) return;
    final (h, m) = at[k]!;
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, h, m);
    while (!next.isAfter(now) || (v.$6 != 0 && next.weekday != v.$6)) {
      next = DateTime(next.year, next.month, next.day + 1, h, m);
    }
    await _p.zonedSchedule(v.$1, v.$2, v.$3, tz.TZDateTime.from(next, tz.UTC), _look,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: v.$6 == 0 ? DateTimeComponents.time : DateTimeComponents.dayOfWeekAndTime,
        payload: v.$7);
  }

  /// Turns a reminder on or off; false when the phone does not allow notifications.
  Future<bool> set(String k, bool v) async {
    if (v && !await ask()) return false;
    on[k] = v;
    notifyListeners();
    (await SharedPreferences.getInstance()).setBool('rem_$k', v);
    try {
      await _set(k);
    } catch (_) {}
    return true;
  }

  Future<void> setTime(String k, int h, int m) async {
    at[k] = (h, m);
    notifyListeners();
    (await SharedPreferences.getInstance()).setInt('remAt_$k', h * 60 + m);
    try {
      await _set(k);
    } catch (_) {}
  }

  /// The one-off calls numbered from [from]: the old ones are taken away and these put in their place.
  Future<void> replace(int from, int max, List<(DateTime, String, String)> items, {bool prayer = false}) async {
    if (!_ready) return;
    try {
      for (var i = 0; i < max; i++) {
        await _p.cancel(from + i);
      }
      if (items.isEmpty || !await ask(quiet: true)) return;
      final now = DateTime.now();
      var i = 0;
      for (final it in items) {
        if (i >= max || !it.$1.isAfter(now)) continue;
        await _p.zonedSchedule(from + i++, it.$2, it.$3, tz.TZDateTime.from(it.$1, tz.UTC), prayer ? _call : _look,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, payload: prayer ? 'prayer' : 'home');
      }
    } catch (_) {}
  }
}
