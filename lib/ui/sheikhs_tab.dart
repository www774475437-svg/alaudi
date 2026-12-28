import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../data/api.dart';
import '../services/store.dart';
import 'kit.dart';
import 'library_tab.dart' show DownloadsPage;
import 'parts.dart';
import 'search.dart';
import 'sheikh_page.dart';

/// «الدروس»: every section under its own heading with its series, and pills that go to one of them alone.
class LessonsTab extends StatefulWidget {
  final ScrollController controller;
  const LessonsTab({super.key, required this.controller});
  @override
  State<LessonsTab> createState() => _LessonsTabState();
}

class _LessonsTabState extends State<LessonsTab> {
  static const _kinds = ['الدروس العلمية', 'الخطب', 'المحاضرات والمواعظ', 'التلاوات', 'المقتطفات', 'المنشورات', 'المؤلفات'];
  String _at = _kinds.first;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Library.I, Store.I]),
        builder: (context, _) {
          final lib = Library.I;
          final shown = _at == _kinds.first ? [for (final s in lib.sheikhs) if (isLessonSection(s.name)) s] : [if (lib.byName[_at] != null) lib.byName[_at]!];
          return ListView(
            controller: widget.controller,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.only(bottom: barRoom(context)),
            children: [
              PageHead(title: 'الدروس', actions: [
                IconButton(tooltip: 'التنزيلات', icon: const Icon(CupertinoIcons.arrow_down_circle, size: 23), onPressed: () => push(context, const DownloadsPage())),
                IconButton(tooltip: 'بحث', icon: const Icon(CupertinoIcons.search, size: 22), onPressed: () => push(context, const SearchPage())),
              ]),
              Pills<String>(
                values: _kinds,
                selected: _at,
                label: (v) => v == 'المنشورات' ? 'المقالات' : (v == 'المحاضرات والمواعظ' ? 'المحاضرات' : v),
                scroll: true,
                onChanged: (v) => setState(() => _at = v),
              ),
              if (!lib.ready)
                SizedBox(height: 320, child: Waiting(failed: lib.failed, onRetry: lib.load))
              else if (_at == _kinds.first)
                for (final s in shown) ...[
                  _Group(s),
                  RowsCard(indent: 73, children: [for (final x in s.series.take(4)) SeriesTile(x, showSheikh: false)]),
                ]
              else
                for (final s in shown) ...[
                  const SizedBox(height: 14),
                  RowsCard(indent: 73, children: [for (final x in s.series) SeriesTile(x, showSheikh: false)]),
                ],
            ],
          );
        },
      );
}

class _Group extends StatelessWidget {
  final Sheikh s;
  const _Group(this.s);
  @override
  Widget build(BuildContext context) => SectionHead(s.name, onAll: s.series.length > 4 ? () => push(context, SheikhPage(s)) : null, count: s.series.length);
}
