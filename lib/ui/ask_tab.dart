import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../data/api.dart';
import '../services/account.dart';
import 'kit.dart';
import 'messages.dart';
import 'parts.dart';
import 'series_page.dart';
import 'sign_in.dart';

/// «اسأل الشيخ»: the listener's own letters to the sheikh and their answers, and the answers he gave before.
class AskTab extends StatefulWidget {
  final ScrollController controller;
  const AskTab({super.key, required this.controller});
  @override
  State<AskTab> createState() => _AskTabState();
}

class _AskTabState extends State<AskTab> {
  final _t = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _t.text.trim();
    if (t.length < 5) {
      toast(context, 'اكتب سؤالك أولًا.', bad: true);
      return;
    }
    if (_sending || !await ensureAccount(context, why: 'سجّل الدخول ليصلك جواب سؤالك هنا.')) return;
    if (!mounted) return;
    setState(() => _sending = true);
    final e = await sendLetter(t);
    if (!mounted) return;
    setState(() => _sending = false);
    if (e != null) {
      toast(context, e, bad: true);
      return;
    }
    _t.clear();
    FocusScope.of(context).unfocus();
    toast(context, 'وصل سؤالك');
    _mine();
  }

  void _mine() => pushOver(context, ChatPage(uid: Account.I.uid, title: 'أسئلتي', asStaff: false, sheikh: true));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([Account.I, Library.I, _t]),
        builder: (context, _) {
          final a = Account.I, lib = Library.I;
          final fatwa = lib.byId[53];
          final near = _t.text.trim().length > 7 ? lib.findLessons(_t.text.trim().split(RegExp(r'\s+')).where((w) => w.length > 3).take(3).join(' '), max: 4) : const <Lesson>[];
          return ListView(
            controller: widget.controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: EdgeInsets.only(bottom: barRoom(context)),
            children: [
              const PageHead(title: 'اسأل الشيخ'),
              Sheet(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  TextField(
                    controller: _t,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 2000,
                    style: const TextStyle(fontSize: 16.5, height: 1.7),
                    decoration: const InputDecoration(
                      hintText: 'اكتب سؤالك هنا بوضوح',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SoftButton(label: _sending ? 'يُرسل الآن' : 'أرسل السؤال', icon: CupertinoIcons.paperplane_fill, height: 52, onTap: _sending ? null : _send),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
                child: Text('سؤالك خاص بك، يقرؤه الشيخ والإدارة، ويصلك الجواب في «أسئلتي».', style: TextStyle(fontSize: 13, height: 1.7, color: mutedOf(context))),
              ),
              if (near.isNotEmpty) ...[
                const SectionHead('ربما تجد جوابك هنا'),
                RowsCard(indent: 64, children: [for (final l in near) LessonRow(l)]),
              ],
              const SizedBox(height: 14),
              GroupCard(children: [
                GroupTile(
                  icon: CupertinoIcons.chat_bubble_2_fill,
                  title: 'أسئلتي',
                  subtitle: 'ما أرسلته وأجوبته',
                  onTap: () async {
                    if (await ensureAccount(context, why: 'سجّل الدخول لترى أسئلتك وأجوبتها.') && mounted) _mine();
                  },
                ),
                if (fatwa != null)
                  GroupTile(icon: CupertinoIcons.checkmark_seal_fill, title: fatwa.name, subtitle: 'أجوبة سابقة للشيخ', onTap: () => push(context, SeriesPage(fatwa))),
                if (a.isStaff) GroupTile(icon: CupertinoIcons.tray_full_fill, title: 'أسئلة المتابعين', subtitle: 'اقرأها وأجب عنها', onTap: () => push(context, const InboxPage())),
              ]),
            ],
          );
        },
      );
}
