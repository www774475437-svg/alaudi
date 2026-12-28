import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../data/hijri.dart';
import '../services/prayer.dart';
import 'kit.dart';
import 'parts.dart';

const prayerIcons = [CupertinoIcons.sunrise_fill, CupertinoIcons.sun_dust_fill, CupertinoIcons.sun_max_fill, CupertinoIcons.sun_min_fill, CupertinoIcons.sunset_fill, CupertinoIcons.moon_stars_fill];
String timeText(DateTime t) => '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'ص' : 'م'}';
String leftText(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  final a = h == 0 ? '' : (h == 1 ? 'ساعة' : (h == 2 ? 'ساعتين' : '$h ${h <= 10 ? 'ساعات' : 'ساعة'}'));
  final b = m == 0 ? (h == 0 ? 'أقل من دقيقة' : '') : (m == 1 ? 'دقيقة' : (m == 2 ? 'دقيقتين' : '$m ${m <= 10 ? 'دقائق' : 'دقيقة'}'));
  return 'بعد ${[a, b].where((x) => x.isNotEmpty).join(' و')}';
}

/// Asks for the city, the first time or when he wants another.
Future<void> chooseCity(BuildContext context) async {
  final q = TextEditingController();
  final c = await showModalBottomSheet<(String, double, double)>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      final list = [for (final c in Prayer.cities) if (q.text.trim().isEmpty || c.$1.contains(q.text.trim())) c];
      return SizedBox(
        height: MediaQuery.of(ctx).size.height * .8,
        child: Column(children: [
          const SizedBox(height: 18),
          const Text('اختر مدينتك', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          Padding(padding: const EdgeInsets.all(16), child: SearchPill(controller: q, hint: 'ابحث باسم المدينة', autofocus: false, onChanged: (_) => set(() {}))),
          Expanded(
            child: ListView(padding: const EdgeInsets.only(bottom: 30), children: [
              RowsCard(indent: 16, children: [
                for (final c in list)
                  InkWell(
                    onTap: () => Navigator.pop(ctx, c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(children: [
                        Expanded(child: Text(c.$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                        if (c.$1 == Prayer.instance.place) Icon(CupertinoIcons.checkmark_alt, color: toneOf(ctx)),
                      ]),
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
      );
    }),
  );
  if (c != null) await Prayer.instance.setCity(c);
}

/// «أوقات الصلاة والقبلة» for the city he chose.
class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});
  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 20), (_) => mounted ? setState(() {}) : null);

  @override
  void initState() {
    super.initState();
    _t.isActive;
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('أوقات الصلاة')),
        body: ListenableBuilder(
          listenable: Prayer.instance,
          builder: (context, _) {
            final p = Prayer.instance, now = DateTime.now(), tone = toneOf(context);
            if (!p.hasPlace) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(36),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const ToneSquare(Icons.mosque_rounded, size: 84),
                    const SizedBox(height: 18),
                    const Text('اختر مدينتك لتظهر أوقات الصلاة', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.6)),
                    const SizedBox(height: 6),
                    Text('تُحسب الأوقات في جوالك بلا إنترنت، ولا يُطلب موقعك.', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.7, color: mutedOf(context))),
                    const SizedBox(height: 22),
                    SoftButton(label: 'اختيار المدينة', icon: CupertinoIcons.location_solid, onTap: () => chooseCity(context)),
                  ]),
                ),
              );
            }
            final times = p.timesOf(now)!, next = p.next()!;
            return ListView(padding: EdgeInsets.only(top: 6, bottom: barRoom(context)), children: [
              Sheet(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Text('${Hijri.from(now)}', style: TextStyle(fontSize: 13.5, color: mutedOf(context))),
                  const SizedBox(height: 8),
                  Text('الصلاة القادمة: ${Prayer.names[next.$1]}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(timeText(next.$2), style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, height: 1.5, color: tone)),
                  Text(leftText(next.$2.difference(now)), style: TextStyle(fontSize: 14, color: mutedOf(context))),
                  const SizedBox(height: 14),
                  TopPill(icon: CupertinoIcons.location_solid, label: p.place, onTap: () => chooseCity(context)),
                ]),
              ),
              const SizedBox(height: 14),
              RowsCard(indent: 62, children: [
                for (var i = 0; i < 6; i++)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
                    child: Row(children: [
                      ToneSquare(prayerIcons[i], size: 36),
                      const SizedBox(width: 12),
                      Expanded(child: Text(Prayer.names[i], style: TextStyle(fontSize: 16.5, fontWeight: i == next.$1 ? FontWeight.w800 : FontWeight.w600, color: i == next.$1 ? tone : null))),
                      Text(timeText(times[i]), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: i == next.$1 ? tone : null)),
                      if (i == 1 || kIsWeb)
                        const SizedBox(width: 48, height: 44)
                      else
                        IconButton(
                          tooltip: 'تنبيه',
                          icon: Icon(p.alerts.contains(i) ? CupertinoIcons.bell_fill : CupertinoIcons.bell, size: 21, color: p.alerts.contains(i) ? tone : mutedOf(context)),
                          onPressed: () async {
                            final v = !p.alerts.contains(i);
                            final ok = await p.setAlert(i, v);
                            if (!context.mounted) return;
                            toast(context, ok ? (v ? 'ستُنبَّه عند صلاة ${Prayer.names[i]}' : 'أُوقف التنبيه') : 'اسمح بالإشعارات من إعدادات الجوال أولًا.', bad: !ok);
                          },
                        ),
                    ]),
                  ),
              ]),
              const SectionHead('القبلة'),
              Sheet(
                child: Row(children: [
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: Stack(alignment: Alignment.center, children: [
                      Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: mutedOf(context).withValues(alpha: .35), width: 1.5))),
                      Align(alignment: Alignment.topCenter, child: Text('ش', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: mutedOf(context)))),
                      Transform.rotate(angle: p.qibla! * math.pi / 180, child: Icon(CupertinoIcons.arrow_up, size: 44, color: tone)),
                    ]),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Text('القبلة على ${p.qibla!.round()} درجة من الشمال باتجاه عقارب الساعة.', style: const TextStyle(fontSize: 15, height: 1.8, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
              GroupCard(title: 'طريقة الحساب', children: [
                for (final e in Prayer.methods.entries)
                  InkWell(
                    onTap: () => p.setMethod(e.key),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(children: [
                        Expanded(child: Text(e.value.$1, style: const TextStyle(fontSize: 15.8, fontWeight: FontWeight.w600))),
                        if (p.method == e.key) Icon(CupertinoIcons.checkmark_alt, size: 20, color: tone),
                      ]),
                    ),
                  ),
              ]),
            ]);
          },
        ),
      );
}
