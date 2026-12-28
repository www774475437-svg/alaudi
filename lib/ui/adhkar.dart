import 'dart:convert';

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api.dart' show plain;
import 'kit.dart';
import 'parts.dart';

class _Chapter {
  final int i;
  final String name;
  final List<(String, int)> items;
  _Chapter(this.i, this.name, this.items);
}

Future<List<_Chapter>>? _all;
Future<List<_Chapter>> _load() => _all ??= () async {
      final list = jsonDecode(await rootBundle.loadString('assets/data/adhkar.json')) as List;
      return [
        for (var i = 0; i < list.length; i++)
          _Chapter(i, '${list[i]['c']}', [for (final a in list[i]['a'] as List) ('${a['t']}', ((a['n'] ?? 1) as num).toInt())])
      ];
    }();

/// «الأذكار»: the chapters of «حصن المسلم» in the book's order, with no network.
class AdhkarPage extends StatefulWidget {
  const AdhkarPage({super.key});
  @override
  State<AdhkarPage> createState() => _AdhkarPageState();
}

class _AdhkarPageState extends State<AdhkarPage> {
  final _q = TextEditingController();
  static const _four = [
    ('أذكار الصباح', CupertinoIcons.sun_max_fill, Color(0xFFFF9500), 0),
    ('أذكار المساء', CupertinoIcons.sunset_fill, Color(0xFFC2542E), 0),
    ('بعد الصلاة', Icons.mosque_rounded, Color(0xFF2E8B63), 26),
    ('أذكار النوم', CupertinoIcons.moon_fill, Color(0xFF5856D6), 1),
  ];

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('الأذكار')),
        body: FutureBuilder<List<_Chapter>>(
          future: _load(),
          builder: (context, snap) {
            final all = snap.data;
            if (all == null) return const Waiting();
            final n = plain(_q.text.trim());
            final list = n.isEmpty ? all : [for (final c in all) if (plain(c.name).contains(n) || c.items.any((d) => plain(d.$1).contains(n))) c];
            Widget card(int i) {
              final f = _four[i];
              return Expanded(
                child: Sheet(
                  margin: EdgeInsets.zero,
                  onTap: () => push(context, _ChapterPage(all[f.$4], f.$1)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconSquare(f.$2, color: f.$3, size: 42),
                    const SizedBox(height: 12),
                    Text(f.$1, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.4)),
                    Text('${all[f.$4].items.length} ذكرًا', style: TextStyle(fontSize: 12.8, color: mutedOf(context))),
                  ]),
                ),
              );
            }

            return ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: barRoom(context)),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: SearchPill(controller: _q, hint: 'ابحث: السفر، الكرب، المريض', autofocus: false, onChanged: (_) => setState(() {})),
                ),
                if (n.isEmpty) ...[
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [card(0), const SizedBox(width: 12), card(1)])),
                  const SizedBox(height: 12),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [card(2), const SizedBox(width: 12), card(3)])),
                  const SectionHead('أبواب حصن المسلم'),
                ],
                if (list.isEmpty)
                  const SizedBox(height: 260, child: Nothing(CupertinoIcons.search, 'لا يوجد باب بهذه الكلمة.'))
                else
                  RowsCard(indent: 66, children: [
                    for (final c in list)
                      InkWell(
                        onTap: () => push(context, _ChapterPage(c, c.name)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(children: [
                            Container(
                              width: 38,
                              height: 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: toneOf(context).withValues(alpha: isDark(context) ? .18 : .09), borderRadius: BorderRadius.circular(12)),
                              child: Text('${c.i + 1}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: toneOf(context))),
                            ),
                            const SizedBox(width: 14),
                            Expanded(child: Text(c.name, style: const TextStyle(fontSize: 15.8, height: 1.5, fontWeight: FontWeight.w600))),
                            Text('${c.items.length}', style: TextStyle(fontSize: 13, color: mutedOf(context))),
                            const SizedBox(width: 6),
                            Icon(CupertinoIcons.chevron_left, size: 15, color: mutedOf(context).withValues(alpha: .6)),
                          ]),
                        ),
                      ),
                  ]),
                const SizedBox(height: 14),
                Center(child: Text('من كتاب «حصن المسلم» بترتيبه', style: TextStyle(fontSize: 12.5, color: mutedOf(context)))),
              ],
            );
          },
        ),
      );
}

/// The adhkar of one chapter under each other: a touch counts, and when one is done the page goes on to the next.
class _ChapterPage extends StatefulWidget {
  final _Chapter c;
  final String name;
  const _ChapterPage(this.c, this.name);
  @override
  State<_ChapterPage> createState() => _ChapterPageState();
}

class _ChapterPageState extends State<_ChapterPage> {
  late final List<int> _left = [for (final d in widget.c.items) d.$2];
  late final List<GlobalKey> _keys = [for (final _ in widget.c.items) GlobalKey()];
  double _size = 21;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _size = p.getDouble('adhkarSize') ?? 21);
    });
  }

  void _font(double by) {
    setState(() => _size = (_size + by).clamp(16, 32));
    SharedPreferences.getInstance().then((p) => p.setDouble('adhkarSize', _size));
  }

  void _count(int i) {
    if (_left[i] <= 0) return;
    setState(() => _left[i]--);
    if (_left[i] > 0) {
      HapticFeedback.selectionClick();
      return;
    }
    HapticFeedback.mediumImpact();
    final next = _left.indexWhere((n) => n > 0, i);
    if (next < 0) {
      if (_left.every((n) => n <= 0)) toast(context, 'أتممتها، تقبّل الله منك');
      return;
    }
    final c = _keys[next].currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic, alignment: .1);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.c.items, done = _left.where((n) => n <= 0).length, tone = toneOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
        IconButton(tooltip: 'تصغير الخط', icon: const Icon(CupertinoIcons.minus, size: 20), onPressed: () => _font(-2)),
        IconButton(tooltip: 'تكبير الخط', icon: const Icon(CupertinoIcons.plus, size: 20), onPressed: () => _font(2)),
        const SizedBox(width: 6),
      ]),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 12),
          child: Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: done / items.length, minHeight: 6, color: tone, backgroundColor: tone.withValues(alpha: .13)),
              ),
            ),
            const SizedBox(width: 12),
            Text('$done من ${items.length}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: mutedOf(context))),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: barRoom(context)),
            child: Column(children: [
              for (var i = 0; i < items.length; i++)
                Padding(
                  key: _keys[i],
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AnimatedOpacity(
                    opacity: _left[i] <= 0 ? .5 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: Sheet(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                      onTap: () => _count(i),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(items[i].$1, style: TextStyle(fontFamily: 'Amiri', fontSize: _size, height: 2)),
                        const SizedBox(height: 10),
                        Row(children: [
                          Text(items[i].$2 == 1 ? 'مرة واحدة' : (items[i].$2 == 2 ? 'مرتان' : '${items[i].$2} ${items[i].$2 <= 10 ? 'مرات' : 'مرة'}'),
                              style: TextStyle(fontSize: 13, color: mutedOf(context))),
                          const Spacer(),
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: (_left[i] <= 0 ? kGreen : tone).withValues(alpha: isDark(context) ? .22 : .11)),
                            child: _left[i] <= 0
                                ? const Icon(CupertinoIcons.checkmark_alt, color: kGreen)
                                : Text('${_left[i]}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tone)),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
