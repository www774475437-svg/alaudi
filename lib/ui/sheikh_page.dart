import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../data/api.dart';
import 'kit.dart';
import 'parts.dart';

/// One section: how much is in it, a box to find something in it, and its series.
class SheikhPage extends StatefulWidget {
  final Sheikh s;
  const SheikhPage(this.s, {super.key});
  @override
  State<SheikhPage> createState() => _SheikhPageState();
}

class _SheikhPageState extends State<SheikhPage> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Library.I.byName[widget.s.name] ?? widget.s;
    final q = _q.text.trim();
    final words = plain(q).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final found = q.length < 2
        ? const <Lesson>[]
        : [for (final x in s.series) for (final l in Library.I.itemsIn(x.sid)) if (words.every(plain('${l.title} ${x.name}').contains)) l].take(80).toList();
    final total = s.series.fold<int>(0, (a, x) => a + x.length);
    return Scaffold(
      appBar: AppBar(title: Text(s.name == 'المنشورات' ? 'المقالات' : s.name)),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: barRoom(context)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: SearchPill(controller: _q, hint: 'ابحث في هذا القسم', autofocus: false, onChanged: (_) => setState(() {})),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 2, 26, 12),
            child: Text([itemsOf(s.lessons, s.name), seriesOf(s.series.length), if (total > 0) span(total)].join(' · '), style: TextStyle(fontSize: 13.2, color: mutedOf(context))),
          ),
          if (q.length < 2)
            RowsCard(indent: 73, children: [for (final x in s.series) SeriesTile(x, showSheikh: false)])
          else if (found.isEmpty)
            const SizedBox(height: 240, child: Nothing(CupertinoIcons.search, 'لا يوجد ما يطابق بحثك في هذا القسم.'))
          else
            RowsCard(indent: 64, children: [for (final l in found) LessonRow(l)]),
        ],
      ),
    );
  }
}
