import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/api.dart';
import '../data/hijri.dart';
import '../services/account.dart';
import '../services/notice.dart';
import '../services/player.dart';
import '../services/prayer.dart';
import '../services/store.dart';
import 'adhkar.dart';
import 'kit.dart';
import 'messages.dart';
import 'parts.dart';
import 'prayer_page.dart';
import 'quran.dart';
import 'reminders.dart';
import 'search.dart';
import 'series_page.dart';
import 'sheikh_page.dart';

/// The first page: his name in one short line, the search, what he was hearing, the last sermon, a door to each
/// kind of what the sheikh gave, then the day's wird and what is new.
class HomeTab extends StatelessWidget {
  final ValueChanged<int> onTab;
  final ScrollController controller;
  const HomeTab({super.key, required this.onTab, required this.controller});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Library.I, Store.I, Notice.I, Prayer.instance]),
        builder: (context, _) {
          final lib = Library.I;
          if (!lib.ready) {
            return Column(children: [const _Head(), Expanded(child: Waiting(failed: lib.failed, onRetry: lib.load))]);
          }
          final recent = Store.I.recent.where((r) => lib.byId[(r['sid'] as num).toInt()] != null).toList();
          final sermon = lib.newest((s) => s.who == 'الخطب', n: 1);
          final lessons = lib.newest((s) => isLessonSection(s.who) || s.who == 'المحاضرات والمواعظ', n: 5);
          final articles = lib.newest((s) => s.who == 'المنشورات', n: 5);
          final notice = Notice.I.text;
          return RefreshIndicator(
            color: toneOf(context),
            edgeOffset: MediaQuery.of(context).padding.top,
            onRefresh: lib.refresh,
            child: ListView(
              controller: controller,
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: EdgeInsets.only(bottom: barRoom(context)),
              children: [
                const _Head(),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: _SearchDoor(onTap: () => push(context, const SearchPage()))),
                if (notice.isNotEmpty && !Notice.I.closed)
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: HintCard(text: notice, icon: CupertinoIcons.bell, onClose: Notice.I.close)),
                if (recent.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SizedBox(
                      height: 104,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: recent.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _Resume(recent[i]),
                      ),
                    ),
                  ),
                if (sermon.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: _Sermon(sermon.first)),
                _Doors(onTab: onTab),
                const SizedBox(height: 12),
                const _Day(),
                SectionHead('أحدث الدروس', onAll: () => onTab(1)),
                RowsCard(indent: 64, children: [for (final l in lessons) LessonRow(l)]),
                SectionHead('مقالات الشيخ', onAll: () => push(context, SheikhPage(lib.byName['المنشورات']!))),
                RowsCard(indent: 64, children: [for (final l in articles) LessonRow(l, showSeries: false)]),
              ],
            ),
          );
        },
      );
}

/// One short line: his sign and name, and the two buttons beside it.
class _Head extends StatelessWidget {
  const _Head();
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 16, 12),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kGold.withValues(alpha: .55), width: 1.4)),
            padding: const EdgeInsets.all(2),
            child: ClipOval(child: Image.asset('assets/images/logo.png', fit: BoxFit.cover)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(child: Text('موفق الفاضلي العودي', style: TextStyle(fontSize: 20.5, fontWeight: FontWeight.w800, height: 1.35, color: toneOf(context)))),
              Text('حفظه الله تعالى', style: TextStyle(fontSize: 13, height: 1.3, color: mutedOf(context))),
            ]),
          ),
          const _ForumDoor(),
          const SizedBox(width: 8),
          GlassCircle(isDark(context) ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill, size: 44, tip: 'المظهر', onTap: () => Store.I.setTheme(isDark(context) ? 1 : 2)),
          const SizedBox(width: 8),
          GlassCircle(CupertinoIcons.bell_fill, size: 44, tip: 'الإشعارات', onTap: () => push(context, const RemindersPage())),
        ]),
      );
}

/// The last sermon, ready to hear.
class _Sermon extends StatelessWidget {
  final Lesson l;
  const _Sermon(this.l);
  @override
  Widget build(BuildContext context) {
    final s = Library.I.byId[l.sid]!;
    return Sheet(
      padding: const EdgeInsets.all(14),
      onTap: () async {
        if (await openOther(context, l)) return;
        await Player.I.open(s, Library.I.itemsIn(s.sid), l);
      },
      child: Row(children: [
        const IconSquare(Icons.mosque_rounded, color: Color(0xFF2E8B63), size: 48),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('آخر خطبة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: toneOf(context))),
            Text(l.label(s.name), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.5)),
          ]),
        ),
        const SizedBox(width: 10),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(shape: BoxShape.circle, color: toneOf(context)),
          child: Icon(l.playable ? CupertinoIcons.play_fill : CupertinoIcons.paperplane_fill, size: 18, color: isDark(context) ? Colors.black : Colors.white),
        ),
      ]),
    );
  }
}

/// A square for each kind of what is in the app.
class _Doors extends StatelessWidget {
  final ValueChanged<int> onTab;
  const _Doors({required this.onTab});
  @override
  Widget build(BuildContext context) {
    void sec(String n) {
      final s = Library.I.byName[n];
      if (s != null) push(context, SheikhPage(s));
    }

    final items = <(String, IconData, VoidCallback)>[
      ('الدروس', CupertinoIcons.mic_fill, () => onTab(1)),
      ('الخطب', Icons.mosque_rounded, () => sec('الخطب')),
      ('المحاضرات', CupertinoIcons.person_2_fill, () => sec('المحاضرات والمواعظ')),
      ('التلاوات', CupertinoIcons.waveform, () => sec('التلاوات')),
      ('المقالات', CupertinoIcons.doc_text_fill, () => sec('المنشورات')),
      ('المقتطفات', CupertinoIcons.play_rectangle_fill, () => sec('المقتطفات')),
      ('المؤلفات', CupertinoIcons.folder_fill, () => sec('المؤلفات')),
      ('الفتاوى', CupertinoIcons.chat_bubble_2_fill, () => push(context, SeriesPage(Library.I.byId[53]!))),
      ('اسأل الشيخ', CupertinoIcons.question_circle_fill, () => onTab(2)),
      ('المصحف', CupertinoIcons.book_fill, () => push(context, const QuranPage())),
      ('الأذكار', CupertinoIcons.sun_max_fill, () => push(context, const AdhkarPage())),
      ('الصلاة', CupertinoIcons.clock_fill, () => push(context, const PrayerPage())),
    ];
    return Sheet(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
      child: Column(children: [
        for (var r = 0; r < 3; r++)
          Row(children: [
            for (final it in items.skip(r * 4).take(4))
              Expanded(
                child: Pulse(
                  low: .92,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      it.$3();
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(children: [
                        ToneSquare(it.$2, size: 54),
                        const SizedBox(height: 7),
                        Text(it.$1, maxLines: 1, style: const TextStyle(fontSize: 13.4, fontWeight: FontWeight.w700, height: 1.3)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
      ]),
    );
  }
}

/// The day: the next prayer, and the adhkar whose time it is.
class _Day extends StatelessWidget {
  const _Day();
  @override
  Widget build(BuildContext context) {
    final p = Prayer.instance, next = p.next(), now = DateTime.now(), h = Hijri.from(now);
    final evening = now.hour >= 15 || now.hour < 3;
    Widget card(String over, String title, String sub, IconData icon, Color c, Widget page) => Expanded(
          child: Sheet(
            margin: EdgeInsets.zero,
            onTap: () => push(context, page),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(over, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: mutedOf(context)))),
                IconSquare(icon, color: c, size: 32),
              ]),
              const SizedBox(height: 10),
              FittedBox(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.4))),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.8, color: mutedOf(context))),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        card('أوقات الصلاة', next == null ? 'حدّد مدينتك' : '${Prayer.names[next.$1]} ${timeText(next.$2)}', '${h.day} ${Hijri.months[(h.month - 1).clamp(0, 11)]}', Icons.mosque_rounded, const Color(0xFF2E8B63), const PrayerPage()),
        const SizedBox(width: 12),
        card('الأذكار', evening ? 'أذكار المساء' : 'أذكار الصباح', 'من حصن المسلم', evening ? CupertinoIcons.moon_fill : CupertinoIcons.sun_max_fill, evening ? const Color(0xFF5856D6) : const Color(0xFFFF9500), const AdhkarPage()),
      ]),
    );
  }
}

/// Looks like the search capsule; a touch opens the search page.
class _SearchDoor extends StatelessWidget {
  final VoidCallback onTap;
  const _SearchDoor({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Pulse(
      low: 0.98,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: dark ? null : const [BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 4))],
          ),
          padding: const EdgeInsetsDirectional.only(start: 14, end: 14),
          child: Row(children: [
            Icon(CupertinoIcons.search, size: 20, color: mutedOf(context)),
            const SizedBox(width: 8),
            Text('ابحث في الدروس والخطب والمقالات', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: mutedOf(context))),
          ]),
        ),
      ),
    );
  }
}

class _Resume extends StatelessWidget {
  final Map<String, dynamic> r;
  const _Resume(this.r);
  @override
  Widget build(BuildContext context) {
    final s = Library.I.byId[(r['sid'] as num).toInt()]!;
    final pos = (r['pos'] as num?)?.toInt() ?? 0;
    return ListenableBuilder(
      listenable: Player.I,
      builder: (context, _) {
        final on = Player.I.series?.sid == s.sid && Player.I.active;
        return Pulse(
          low: 0.97,
          child: SizedBox(
            width: 290,
            child: Material(
              color: isDark(context) ? const Color(0xFF1C1C1E) : Colors.white,
              borderRadius: BorderRadius.circular(26),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  if (on) {
                    Player.I.toggle();
                  } else {
                    resumeRecent(context, r);
                  }
                },
                onLongPress: () => push(context, SeriesPage(s)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    SeriesMark(s, size: 56),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.8, fontWeight: FontWeight.w700, height: 1.5)),
                        const SizedBox(height: 3),
                        Text(s.who, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: toneOf(context))),
                        const SizedBox(height: 3),
                        Text(on ? 'يُشغَّل الآن' : (pos > 20 ? 'وقفت عند ${clock(pos)}' : 'ابدأ الاستماع'), style: TextStyle(fontSize: 12, color: mutedOf(context))),
                      ]),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: toneOf(context).withValues(alpha: 0.12)),
                      child: Icon(on && Player.I.playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill, size: 19, color: toneOf(context)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The forum's button at the top of the first page: red while the forum is open for writing.
class _ForumDoor extends StatelessWidget {
  const _ForumDoor();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Notice.I, Account.I]),
        builder: (context, _) {
          final open = Notice.I.forumOpen;
          if (!open && !Account.I.isDev) return const SizedBox.shrink();
          return Stack(clipBehavior: Clip.none, children: [
            GlassCircle(CupertinoIcons.chat_bubble_2_fill, size: 46, color: open ? kRed : mutedOf(context), tip: 'المنتدى', onTap: () => pushOver(context, const ForumPage())),
            if (open)
              PositionedDirectional(
                top: 1,
                end: 1,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(color: kRed, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)),
                ),
              ),
          ]);
        },
      );
}
