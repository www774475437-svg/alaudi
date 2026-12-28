import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../services/notify.dart';
import '../services/push.dart';
import 'kit.dart';
import 'parts.dart';
import 'prayer_page.dart';

/// «الإشعارات»: every notification of the app, each turned on or off by itself.
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  static const _icons = {
    'morning': CupertinoIcons.sun_max_fill,
    'evening': CupertinoIcons.sunset_fill,
    'sleep': CupertinoIcons.moon_fill,
    'kahf': CupertinoIcons.book_fill,
    'daily': CupertinoIcons.mic_fill,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الإشعارات')),
        body: ListenableBuilder(
          listenable: Listenable.merge([Notify.I, Push.I]),
          builder: (context, _) {
            final n = Notify.I, p = Push.I;
            void blocked() => toast(context, 'اسمح بالإشعارات من إعدادات الجوال أولًا.', bad: true);
            if (!n.can) return const Nothing(CupertinoIcons.bell, 'الإشعارات تعمل في تطبيق الجوال.');
            return ListView(padding: EdgeInsets.only(bottom: barRoom(context)), children: [
              GroupCard(title: 'من الشيخ والإدارة', children: [
                for (final e in Push.topics.entries)
                  GroupTile(
                    icon: e.key == 'news' ? CupertinoIcons.bell_fill : CupertinoIcons.waveform,
                    title: e.value,
                    trailing: Switch(
                      value: p.on[e.key] == true && p.allowed,
                      onChanged: (v) async {
                        await p.set(e.key, v);
                        if (v && !p.allowed) blocked();
                      },
                    ),
                  ),
              ]),
              GroupCard(title: 'تذكيرات يومية', children: [
                for (final e in Notify.kinds.entries)
                  GroupTile(
                    icon: _icons[e.key]!,
                    title: e.value.$2,
                    subtitle: '${e.value.$6 == DateTime.friday ? 'كل جمعة' : 'كل يوم'} · ${timeText(DateTime(2026, 1, 1, n.at[e.key]?.$1 ?? 0, n.at[e.key]?.$2 ?? 0))} · اضغط لتغيير الوقت',
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: n.at[e.key]!.$1, minute: n.at[e.key]!.$2), helpText: e.value.$2);
                      if (t != null) n.setTime(e.key, t.hour, t.minute);
                    },
                    trailing: Switch(
                      value: n.on[e.key] == true,
                      onChanged: (v) async {
                        if (!await n.set(e.key, v)) blocked();
                      },
                    ),
                  ),
              ]),
              GroupCard(title: 'الصلاة', children: [
                GroupTile(icon: Icons.mosque_rounded, title: 'أوقات الصلاة', subtitle: 'اختر الصلوات التي تُنبَّه لها', onTap: () => push(context, const PrayerPage())),
              ]),
            ]);
          },
        ),
      );
}
