import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api.dart' show plain;
import 'kit.dart';
import 'parts.dart';

/// The mushaf of Madinah line by line, and its suras.
class Mushaf {
  final List<(String, int, int)> suras; // name, verses, first page
  final List<List<String>> pages;
  Mushaf(this.suras, this.pages);
  static Future<Mushaf>? _one;
  static Future<Mushaf> load() => _one ??= () async {
        final m = await compute(_read, await rootBundle.loadString('assets/data/mushaf.json', cache: false));
        return Mushaf([for (final s in m['s'] as List) ('${s[0]}', (s[1] as num).toInt(), (s[2] as num).toInt())],
            [for (final p in m['p'] as List) (p as List).cast<String>()]);
      }();
  int suraOf(int page) => suras.lastIndexWhere((s) => s.$3 <= page).clamp(0, 113);
}

Map<String, dynamic> _read(String s) => jsonDecode(s) as Map<String, dynamic>;

/// The first page of each of the thirty parts.
const _juz = [1, 22, 42, 62, 82, 102, 121, 142, 162, 182, 202, 222, 242, 262, 282, 302, 322, 342, 362, 382, 402, 422, 442, 462, 482, 502, 522, 542, 562, 582];
int juzOf(int page) => _juz.lastIndexWhere((p) => p <= page) + 1;

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  final _q = TextEditingController();
  int _last = 1, _tab = 0;

  @override
  void initState() {
    super.initState();
    _place();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _place() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _last = p.getInt('mushafPage') ?? 1);
  }

  Future<void> _open(int page) async {
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => MushafView(page)));
    _place();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('المصحف')),
        body: FutureBuilder<Mushaf>(
          future: Mushaf.load(),
          builder: (context, snap) {
            final m = snap.data;
            if (m == null) return const Waiting();
            final n = plain(_q.text.trim());
            final list = [for (var i = 0; i < 114; i++) if (n.isEmpty || plain(m.suras[i].$1).contains(n) || '${i + 1}' == n) i];
            Widget row(String no, String title, String sub, int page) => InkWell(
                  onTap: () => _open(page),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: toneOf(context).withValues(alpha: isDark(context) ? .18 : .09), borderRadius: BorderRadius.circular(12)),
                        child: Text(no, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: toneOf(context))),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.45)),
                          Text(sub, style: TextStyle(fontSize: 12.8, color: mutedOf(context))),
                        ]),
                      ),
                      Text('$page', style: TextStyle(fontSize: 13, color: mutedOf(context))),
                      const SizedBox(width: 6),
                      Icon(CupertinoIcons.chevron_left, size: 15, color: mutedOf(context).withValues(alpha: .6)),
                    ]),
                  ),
                );
            return ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(top: 6, bottom: barRoom(context)),
              children: [
                Sheet(
                  onTap: () => _open(_last),
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_last == 1 ? 'ابدأ القراءة' : 'أكمل من حيث وقفت', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: toneOf(context))),
                        const SizedBox(height: 3),
                        Text('سورة ${m.suras[m.suraOf(_last)].$1}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.5)),
                        Text('الصفحة $_last · الجزء ${juzOf(_last)}', style: TextStyle(fontSize: 13, color: mutedOf(context))),
                      ]),
                    ),
                    const ToneSquare(CupertinoIcons.book_fill, size: 60),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: SearchPill(controller: _q, hint: 'ابحث باسم السورة', autofocus: false, onChanged: (_) => setState(() {})),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: LensTabs(items: const ['السور', 'الأجزاء'], selected: _tab, onChanged: (i) => setState(() => _tab = i)),
                ),
                if (_tab == 1 && n.isEmpty)
                  RowsCard(indent: 68, children: [
                    for (var j = 0; j < 30; j++) row('${j + 1}', 'الجزء ${j + 1}', 'يبدأ من سورة ${m.suras[m.suraOf(_juz[j])].$1}', _juz[j]),
                  ])
                else
                  RowsCard(indent: 68, children: [
                    for (final i in list) row('${i + 1}', 'سورة ${m.suras[i].$1}', '${m.suras[i].$2} ${m.suras[i].$2 <= 10 ? 'آيات' : 'آية'}', m.suras[i].$3),
                  ]),
              ],
            );
          },
        ),
      );
}

/// The pages of the mushaf, turned like a book; the page he stops at is kept.
class MushafView extends StatefulWidget {
  final int page;
  const MushafView(this.page, {super.key});
  @override
  State<MushafView> createState() => _MushafViewState();
}

class _MushafViewState extends State<MushafView> {
  late int _page = widget.page;
  late final _c = PageController(initialPage: widget.page - 1);

  @override
  void initState() {
    super.initState();
    _keep(widget.page);
  }

  void _keep(int p) => SharedPreferences.getInstance().then((x) => x.setInt('mushafPage', p));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final paper = dark ? Colors.black : const Color(0xFFFFFDF6);
    return FutureBuilder<Mushaf>(
      future: Mushaf.load(),
      builder: (context, snap) {
        final m = snap.data;
        return Scaffold(
          backgroundColor: paper,
          appBar: AppBar(
            backgroundColor: paper,
            title: m == null ? null : Text('سورة ${m.suras[m.suraOf(_page)].$1}'),
            actions: [Padding(padding: const EdgeInsetsDirectional.only(end: 16), child: Center(child: Text('الجزء ${juzOf(_page)}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: mutedOf(context)))))],
          ),
          body: m == null
              ? const Waiting()
              : SafeArea(
                  top: false,
                  child: Column(children: [
                    Expanded(
                      child: PageView.builder(
                        controller: _c,
                        itemCount: 604,
                        onPageChanged: (i) {
                          HapticFeedback.selectionClick();
                          setState(() => _page = i + 1);
                          _keep(i + 1);
                        },
                        itemBuilder: (_, i) => _Leaf(m, i),
                      ),
                    ),
                    Padding(padding: const EdgeInsets.only(bottom: 10, top: 4), child: Text('$_page', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: mutedOf(context)))),
                  ]),
                ),
        );
      },
    );
  }
}

class _Leaf extends StatelessWidget {
  final Mushaf m;
  final int i;
  const _Leaf(this.m, this.i);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final lines = m.pages[i], ink = inkOf(context), tone = toneOf(context);
        final w = box.maxWidth - 28;
        final rows = i < 2 ? 11 : 15;
        final h = (box.maxHeight / rows).clamp(26.0, 62.0);
        const probe = 40.0;
        double widest = 1;
        final words = [for (final l in lines) l.startsWith('#') || l == '@' ? const <String>[] : l.split(' ')];
        final wide = <double>[];
        for (final l in lines) {
          if (l.startsWith('#') || l == '@') {
            wide.add(0);
            continue;
          }
          final t = TextPainter(text: TextSpan(text: l, style: const TextStyle(fontFamily: 'UthmanicHafs', fontSize: probe)), textDirection: TextDirection.rtl)..layout();
          wide.add(t.width);
          if (t.width > widest) widest = t.width;
        }
        final size = (probe * w / widest * .985).clamp(10.0, h * .62);
        TextSpan word(String x, bool last) {
          final mark = x.codeUnits.every((c) => c >= 0x660 && c <= 0x669);
          return TextSpan(text: last ? x : '$x ', style: mark ? TextStyle(color: tone) : null);
        }

        final style = TextStyle(fontFamily: 'UthmanicHafs', fontSize: size, height: 1.7, color: ink);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < lines.length; k++)
              SizedBox(
                height: h,
                width: w,
                child: lines[k].startsWith('#')
                    ? Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: tone.withValues(alpha: .08), borderRadius: BorderRadius.circular(10), border: Border.all(color: tone.withValues(alpha: .35))),
                        child: FittedBox(child: Text('سُورَةُ ${m.suras[int.parse(lines[k].substring(1)) - 1].$1}', style: TextStyle(fontFamily: 'Amiri', fontSize: 20, fontWeight: FontWeight.w700, color: tone))),
                      )
                    : lines[k] == '@'
                        ? Center(child: FittedBox(child: Text('بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ', style: style)))
                        : i >= 2 && wide[k] * size / probe > w * .74
                            ? Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                for (final x in words[k]) Text.rich(word(x, true), textScaler: TextScaler.noScaling, softWrap: false, style: style),
                              ])
                            : Center(
                                child: FittedBox(
                                  child: Text.rich(TextSpan(children: [for (var j = 0; j < words[k].length; j++) word(words[k][j], j == words[k].length - 1)]), textScaler: TextScaler.noScaling, softWrap: false, style: style),
                                ),
                              ),
              ),
          ]),
        );
      });
}
