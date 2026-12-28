import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/api.dart';
import '../services/downloads.dart';
import '../services/player.dart';
import '../services/store.dart';
import 'kit.dart';
import 'series_page.dart';
import 'sheikh_page.dart';

Future<void> openLink(BuildContext c, String url) async {
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && c.mounted) toast(c, 'تعذّر فتح الرابط.', bad: true);
  } catch (_) {
    if (c.mounted) toast(c, 'تعذّر فتح الرابط.', bad: true);
  }
}

void push(BuildContext c, Widget page) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => page));

/// Over everything, the main bar too: for pages that write (a conversation, the forum).
void pushOver(BuildContext c, Widget page) => Navigator.of(c, rootNavigator: true).push(MaterialPageRoute(builder: (_) => page));

/// The heading of a group on a main page, with an optional «الكل» beside it.
class SectionHead extends StatelessWidget {
  final String title;
  final VoidCallback? onAll;
  final int count;
  const SectionHead(this.title, {super.key, this.onAll, this.count = 0});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 14, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.3))),
          if (onAll != null)
            TextButton(
              onPressed: onAll,
              style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 10)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(count > 0 ? 'الكل $count' : 'الكل'),
                const SizedBox(width: 2),
                Icon(CupertinoIcons.chevron_left, size: 14, color: toneOf(context)),
              ]),
            ),
        ]),
      );
}

/// A white rounded card, the same on every page.
class Sheet extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final VoidCallback? onTap;
  const Sheet({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin = const EdgeInsets.symmetric(horizontal: 16), this.onTap});
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final body = Material(
      color: dark ? const Color(0xFF1C1C1E) : Colors.white,
      borderRadius: BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap!();
              },
              child: Padding(padding: padding, child: child)),
    );
    return Padding(padding: margin, child: onTap == null ? body : Pulse(low: 0.98, child: body));
  }
}

/// The square that stands for a series: the sign of its section in the app's tone.
class SeriesMark extends StatelessWidget {
  final Series s;
  final double size;
  const SeriesMark(this.s, {super.key, this.size = 52});
  @override
  Widget build(BuildContext context) => SectionMark(s.who, size: size);
}

/// One series in a list.
class SeriesTile extends StatelessWidget {
  final Series s;
  final bool showSheikh;
  const SeriesTile(this.s, {super.key, this.showSheikh = true});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          push(context, SeriesPage(s));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(children: [
            SeriesMark(s, size: 46),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.45)),
                const SizedBox(height: 3),
                Text(
                    [if (showSheikh && s.who.isNotEmpty) s.who, itemsOf(s.n, s.who), if (s.length > 0) span(s.length)].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.8, color: mutedOf(context), height: 1.4)),
              ]),
            ),
            const SizedBox(width: 8),
            Icon(CupertinoIcons.chevron_left, size: 16, color: mutedOf(context).withValues(alpha: .6)),
          ]),
        ),
      );
}

/// One lesson, sermon or article wherever it shows outside its own series: a touch plays or opens it.
class LessonRow extends StatelessWidget {
  final Lesson l;
  final bool showSeries;
  const LessonRow(this.l, {super.key, this.showSeries = true});
  @override
  Widget build(BuildContext context) {
    final s = Library.I.byId[l.sid];
    if (s == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: Listenable.merge([Player.I, Store.I]),
      builder: (context, _) {
        final on = Player.I.current?.src == l.src;
        return InkWell(
          onTap: () async {
            HapticFeedback.selectionClick();
            if (on) return Player.I.toggle();
            if (await openOther(context, l)) return;
            await Player.I.open(s, Library.I.itemsIn(s.sid), l);
          },
          onLongPress: () => push(context, SeriesPage(s)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(children: [
              LessonDot(kind: l.kind, playable: l.playable, on: on, heard: Store.I.heard.contains(l.src)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.label(s.name), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15.3, fontWeight: FontWeight.w700, height: 1.5, color: on ? toneOf(context) : null)),
                  Text([if (showSeries) s.name, if (l.length.isNotEmpty) l.length].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.6, color: mutedOf(context))),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}

/// A list of rows inside one white card, with thin lines between them.
class RowsCard extends StatelessWidget {
  final List<Widget> children;
  final double indent;
  const RowsCard({super.key, required this.children, this.indent = 77});
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: dark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Padding(padding: EdgeInsetsDirectional.only(start: indent, end: 16), child: Container(height: 0.6, color: dark ? Colors.white12 : const Color(0x1F3C3C43))),
            children[i],
          ],
        ]),
      ),
    );
  }
}

/// One sheikh in a list.
class SheikhTile extends StatelessWidget {
  final Sheikh s;
  const SheikhTile(this.s, {super.key});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          push(context, SheikhPage(s));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(children: [
            SectionMark(s.short),
            const SizedBox(width: 13),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, height: 1.45)),
                const SizedBox(height: 3),
                Text('${seriesOf(s.series.length)} · ${itemsOf(s.lessons, s.name)}', style: TextStyle(fontSize: 12.8, color: mutedOf(context))),
              ]),
            ),
            Icon(CupertinoIcons.chevron_left, size: 17, color: mutedOf(context)),
          ]),
        ),
      );
}

/// Shown in the middle of a page while its list comes, or when it could not come.
class Waiting extends StatelessWidget {
  final bool failed;
  final VoidCallback? onRetry;
  final String? words;
  const Waiting({super.key, this.failed = false, this.onRetry, this.words});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: failed
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(CupertinoIcons.wifi_slash, size: 44, color: mutedOf(context)),
                  const SizedBox(height: 14),
                  Text(words ?? 'تأكد من اتصال الشبكة', textAlign: TextAlign.center, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: mutedOf(context))),
                  if (onRetry != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(width: 170, child: SoftButton(label: 'أعد المحاولة', soft: true, height: 46, onTap: onRetry)),
                  ],
                ])
              : SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: toneOf(context))),
        ),
      );
}

/// A quiet page for a list that has nothing in it yet.
class Nothing extends StatelessWidget {
  final IconData icon;
  final String words;
  const Nothing(this.icon, this.words, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 46, color: mutedOf(context).withValues(alpha: 0.7)),
            const SizedBox(height: 14),
            Text(words, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.7, fontWeight: FontWeight.w500, color: mutedOf(context))),
          ]),
        ),
      );
}

/// The small moving bars beside the lesson that is playing.
class Bars extends StatefulWidget {
  final bool moving;
  final Color color;
  const Bars({super.key, required this.moving, required this.color});
  @override
  State<Bars> createState() => _BarsState();
}

class _BarsState extends State<Bars> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  @override
  void initState() {
    super.initState();
    if (widget.moving) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Bars o) {
    super.didUpdateWidget(o);
    if (widget.moving && !_c.isAnimating) _c.repeat(reverse: true);
    if (!widget.moving && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          final hs = [0.35 + 0.65 * t, 1 - 0.6 * t, 0.5 + 0.5 * (1 - (t - 0.5).abs() * 2)];
          return SizedBox(
            width: 18,
            height: 18,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final h in hs) Container(width: 4, height: 18 * h, decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(2))),
            ]),
          );
        },
      );
}

/// Opens the series the listener stopped in, at the lesson and second he stopped at.
Future<void> resumeRecent(BuildContext c, Map<String, dynamic> r) async {
  final s = Library.I.byId[(r['sid'] as num).toInt()];
  if (s == null) return;
  try {
    final all = await Library.I.lessonsOfSeries(s.sid);
    final src = (r['src'] as num).toInt();
    final l = all.firstWhere((x) => x.src == src, orElse: () => all.firstWhere((x) => x.playable, orElse: () => all.first));
    if (!l.playable) {
      if (c.mounted) push(c, SeriesPage(s));
      return;
    }
    await Player.I.open(s, all, l);
  } catch (_) {
    if (c.mounted) toast(c, 'تأكد من اتصال الشبكة', bad: true);
  }
}


String lessonName(Series s, Lesson l) => isLessonSection(s.who) || l.title.isEmpty ? '${s.name}: ${l.label(s.name)}' : l.title;

void shareLesson(Series s, Lesson l) => Share.share('${lessonName(s, l)}\n$kSheikh\n${l.telegram}');

/// The round sign before a lesson, the same shape everywhere: it plays, it is heard, it is kept on the
/// phone, or it is not in the app yet.
class LessonDot extends StatelessWidget {
  final bool playable, heard, on, kept;
  final double? coming; // a download on its way
  final String kind;
  const LessonDot({super.key, required this.playable, this.heard = false, this.on = false, this.kept = false, this.coming, this.kind = 'a'});
  @override
  Widget build(BuildContext context) {
    final tone = toneOf(context);
    final other = kind == 't' || kind == 'f';
    final c = !other && heard ? kGreen : tone;
    return SizedBox(
      width: 38,
      height: 38,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: isDark(context) ? 0.2 : 0.11)),
          child: Center(
            child: on
                ? Bars(moving: Player.I.playing, color: tone)
                : Icon(
                    kind == 't'
                        ? CupertinoIcons.doc_text
                        : (kind == 'f' ? CupertinoIcons.book : (heard ? CupertinoIcons.checkmark_alt : (playable ? CupertinoIcons.play_fill : CupertinoIcons.paperplane))),
                    size: other ? 18 : (heard ? 19 : (playable ? 15 : 17)),
                    color: c),
          ),
        ),
        if (coming != null)
          SizedBox(width: 38, height: 38, child: CircularProgressIndicator(value: coming! < 0 ? null : coming, strokeWidth: 2.6, color: tone, strokeCap: StrokeCap.round)),
        if (kept && coming == null)
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(color: kGreen, shape: BoxShape.circle, border: Border.all(color: isDark(context) ? const Color(0xFF1C1C1E) : Colors.white, width: 1.6)),
              child: const Icon(CupertinoIcons.arrow_down, size: 9, color: Colors.white),
            ),
          ),
      ]),
    );
  }
}

/// Keeps the lesson on the phone, and says how it went.
Future<void> downloadLesson(BuildContext c, Series s, Lesson l) async {
  if (Downloads.I.has(l.src)) {
    toast(c, 'الدرس منزَّل في جوالك');
    return;
  }
  toast(c, 'بدأ التنزيل');
  final e = await Downloads.I.fetch(l, s);
  if (!c.mounted) return;
  if (e == null) {
    toast(c, 'نُزِّل الدرس، وتجده في «التنزيلات»');
  } else if (e.isNotEmpty) {
    toast(c, e, bad: true);
  }
}

/// Chooses a list for the lesson: «للاستماع لاحقًا», one of his own, or a new one.
Future<void> chooseList(BuildContext c, Offset at, Series s, Lesson l) async {
  final st = Store.I;
  final v = await showGlassMenu<String>(c, at, [
    for (final name in st.lists.keys) MenuItem(name, name, st.inList(name, l.src) ? CupertinoIcons.checkmark_alt : (name == Store.kLater ? CupertinoIcons.clock : CupertinoIcons.list_bullet)),
    const MenuItem('+', 'قائمة جديدة', CupertinoIcons.add),
  ]);
  if (v == null || !c.mounted) return;
  var name = v;
  if (v == '+') {
    final n = await askText(c, 'اسم القائمة', hint: 'مثل: دروس العقيدة');
    if (n == null || n.trim().isEmpty || !c.mounted) return;
    name = n.trim();
    st.addList(name);
  }
  final on = st.toggleInList(name, l.src, l.sid, l.number, l.msg, lessonName(s, l));
  if (c.mounted) toast(c, on ? 'أُضيف إلى «$name»' : 'أُزيل من «$name»');
}

/// Writes a note at a second of the lesson.
Future<void> writeNote(BuildContext c, Series s, Lesson l, int pos) async {
  final t = await askText(c, 'ملاحظة عند ${clock(pos)}', hint: 'اكتب الفائدة أو القاعدة');
  if (t == null || t.trim().isEmpty) return;
  Store.I.addNote(l.src, l.sid, l.number, l.msg, lessonName(s, l), pos, t);
  if (c.mounted) toast(c, 'حُفظت في «ملاحظاتي»');
}

/// What can be done with a lesson, the same list wherever a lesson shows.
Future<void> lessonMenu(BuildContext c, Offset at, Series s, Lesson l, {VoidCallback? onPlay}) async {
  final fav = Store.I.favLessons.containsKey(l.src);
  final kept = Downloads.I.has(l.src), coming = Downloads.I.busy.containsKey(l.src);
  final v = await showGlassMenu<int>(c, at, [
    if (onPlay != null && l.playable) const MenuItem(0, 'استماع', CupertinoIcons.play_fill),
    if (l.playable && Downloads.I.can)
      MenuItem(3, coming ? 'إيقاف التنزيل' : (kept ? 'حذف التنزيل' : 'تنزيل الدرس'), coming ? CupertinoIcons.xmark : (kept ? CupertinoIcons.trash : CupertinoIcons.arrow_down_circle)),
    MenuItem(4, Store.I.inAnyList(l.src) ? 'تعديل القوائم' : 'إضافة إلى قائمة', CupertinoIcons.text_badge_plus),
    MenuItem(1, fav ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة', fav ? CupertinoIcons.star_slash : CupertinoIcons.star),
    const MenuItem(2, 'مشاركة الدرس', CupertinoIcons.share),
  ]);
  if (!c.mounted || v == null) return;
  switch (v) {
    case 0:
      onPlay?.call();
    case 1:
      final on = Store.I.toggleLesson(l.src, l.sid, l.number, l.msg, lessonName(s, l));
      toast(c, on ? 'أُضيف إلى المفضلة' : 'أُزيل من المفضلة');
    case 2:
      shareLesson(s, l);
    case 3:
      if (coming) {
        Downloads.I.cancel(l.src);
      } else if (kept) {
        Downloads.I.remove(l.src);
        toast(c, 'حُذف التنزيل');
      } else {
        downloadLesson(c, s, l);
      }
    case 4:
      chooseList(c, at, s, l);
  }
}

/// Plays a lesson known only by what was kept of it (a list, a note, a download): the series is
/// brought first, so the lessons after it follow.
Future<void> playKept(BuildContext c, int src, Map<String, dynamic> m, {int? at}) async {
  final s = Library.I.byId[(m['sid'] as num).toInt()];
  if (s == null) {
    toast(c, 'هذه السلسلة لم تعد في القائمة.', bad: true);
    return;
  }
  try {
    final all = await Library.I.lessonsOfSeries(s.sid);
    final l = all.firstWhere((x) => x.src == src, orElse: () => all.first);
    if (!c.mounted) return;
    if (l.src != src) {
      toast(c, 'لم يعد هذا الدرس في القائمة.', bad: true);
      return;
    }
    if (await openOther(c, l)) return;
    await Player.I.open(s, all, l, at0: at);
  } catch (_) {
    // with no network, a lesson kept on the phone still plays alone
    final f = Downloads.I.pathOf(src);
    if (f != null) {
      final l = Lesson(src, s.sid, (m['n'] as num?)?.toInt(), (m['m'] as num?)?.toInt() ?? 0, '${m['t'] ?? ''}');
      await Player.I.open(s, [l], l, at0: at);
    } else if (c.mounted) {
      toast(c, 'تأكد من اتصال الشبكة', bad: true);
    }
  }
}


/// What a lesson that is not a recording opens: an article is read here, a book opens where it was posted.
Future<bool> openOther(BuildContext c, Lesson l) async {
  if (l.readable) {
    push(c, ArticlePage(l));
    return true;
  }
  if (l.isFile || !l.playable) {
    // a book, or a recording the app cannot reach by itself yet: its own post in the sheikh's channel
    if (!l.isFile) Store.I.markHeard(l.src);
    await openLink(c, l.telegram);
    return true;
  }
  return false;
}

/// An article of the sheikh, in large clear letters, with its source under it.
class ArticlePage extends StatefulWidget {
  final Lesson l;
  const ArticlePage(this.l, {super.key});
  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  static double _size = 17.5;

  void _font(double by) => setState(() => _size = (_size + by).clamp(14, 28));

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    var text = en(Library.I.text(l.post));
    // the title is written above already
    final first = text.split('\n').first.trim();
    if (l.title.isNotEmpty && text.length > first.length + 40 && plain(first).replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '') == plain(l.title).replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '')) {
      text = text.substring(text.indexOf('\n')).trim();
    }
    final fav = Store.I.favLessons.containsKey(l.src);
    return Scaffold(
      appBar: AppBar(title: const Text('مقال'), actions: [
        IconButton(tooltip: 'تصغير الخط', icon: const Icon(CupertinoIcons.minus, size: 20), onPressed: () => _font(-1.5)),
        IconButton(tooltip: 'تكبير الخط', icon: const Icon(CupertinoIcons.plus, size: 20), onPressed: () => _font(1.5)),
        const SizedBox(width: 6),
      ]),
      body: ListView(padding: EdgeInsets.only(top: 6, bottom: barRoom(context)), children: [
        Sheet(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (l.title.isNotEmpty) Text(l.title, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.6, color: toneOf(context))),
            Text(l.date, style: TextStyle(fontSize: 12.8, color: mutedOf(context))),
            const SizedBox(height: 12),
            SelectableText(text, style: TextStyle(fontSize: _size, height: 2, fontWeight: FontWeight.w500)),
          ]),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(child: SoftButton(label: 'مشاركة', icon: CupertinoIcons.share, soft: true, height: 48, onTap: () => Share.share('$text\n\n$kSheikh'))),
            const SizedBox(width: 10),
            Expanded(
              child: SoftButton(
                label: fav ? 'في المفضلة' : 'المفضلة',
                icon: fav ? CupertinoIcons.star_fill : CupertinoIcons.star,
                soft: true,
                height: 48,
                onTap: () => setState(() => Store.I.toggleLesson(l.src, l.sid, l.number, l.msg, l.title.isEmpty ? 'مقال' : l.title)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
