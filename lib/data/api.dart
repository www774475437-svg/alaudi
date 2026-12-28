import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Where the lessons come from: the list kept on Cloudflare for the sheikh's lessons.
const kApi = String.fromEnvironment('API', defaultValue: 'https://muwaffaq-transfer.www774475437.workers.dev/app');
const kSourceChannel = 'whudicycjdksiucgvgvkxo';
/// The sorted channel is not public yet: until it is, lessons open in the channel they were first posted in.
const kSortedChannel = '';
const kBot = 'muwaffaq_alaudi_dorous_bot';
const kSheikh = 'الشيخ موفق العودي';

/// The app's page, and where its newer list of lessons is looked for.
const kSite = 'https://www774475437-svg.github.io/alaudi/';
const kData = '${kSite}data/';

/// The sections in the order they show, each with the word its items are counted by.
const kSections = <String, (String, String, String, String)>{
  'العقيدة والتوحيد': _les,
  'السنة والمنهج': _les,
  'الحديث': _les,
  'الفقه': _les,
  'اللغة العربية': _les,
  'الخطب': ('خطبة واحدة', 'خطبتان', 'خطب', 'خطبة'),
  'المحاضرات والمواعظ': ('محاضرة واحدة', 'محاضرتان', 'محاضرات', 'محاضرة'),
  'التلاوات': ('تلاوة واحدة', 'تلاوتان', 'تلاوات', 'تلاوة'),
  'المقتطفات': ('مقتطف واحد', 'مقتطفان', 'مقتطفات', 'مقتطفًا'),
  'المنشورات': ('مقال واحد', 'مقالان', 'مقالات', 'مقالًا'),
  'المؤلفات': ('ملف واحد', 'ملفان', 'ملفات', 'ملفًا'),
};
const _les = ('درس واحد', 'درسان', 'دروس', 'درسًا');
bool isLessonSection(String s) => kSections[s] == _les;

/// «12 خطبة», «3 مقالات»: a number of items with the word of their section.
String itemsOf(int n, String section) {
  final w = kSections[section] ?? _les;
  return countOf(n, w.$1, w.$2, w.$3, w.$4);
}

/// Numbers are written 1 2 3 everywhere in the app.
String en(String s) {
  const a = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = a.indexOf(c);
    b.write(i >= 0 ? '$i' : c);
  }
  return b.toString();
}

/// Letters made alike, so a search finds the word however it was typed.
String plain(String s) {
  final b = StringBuffer();
  for (final r in en(s).runes) {
    if (r >= 0x64B && r <= 0x65F || r == 0x670 || r == 0x640) continue;
    var c = String.fromCharCode(r);
    if ('أإآٱ'.contains(c)) c = 'ا';
    if (c == 'ى') c = 'ي';
    if (c == 'ة') c = 'ه';
    b.write(c);
  }
  return b.toString().toLowerCase();
}

/// 118294 → «118,294»
String fig(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// 3725 seconds → «1:02:05»
String clock(int sec) {
  if (sec < 0) sec = 0;
  final h = sec ~/ 3600, m = (sec % 3600) ~/ 60, s = sec % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

/// A length in plain words: «38 دقيقة», «ساعتان و5 دقائق».
String span(int sec) {
  if (sec <= 0) return '';
  final h = sec ~/ 3600, m = (sec % 3600) ~/ 60;
  String hours(int v) => v == 1 ? 'ساعة' : (v == 2 ? 'ساعتان' : (v <= 10 ? '$v ساعات' : '$v ساعة'));
  String mins(int v) => v == 1 ? 'دقيقة' : (v == 2 ? 'دقيقتان' : (v <= 10 ? '$v دقائق' : '$v دقيقة'));
  if (h == 0) return m == 0 ? 'أقل من دقيقة' : mins(m);
  return m == 0 ? hours(h) : '${hours(h)} و${mins(m)}';
}

String countOf(int n, String one, String two, String few, String many) =>
    n == 1 ? one : (n == 2 ? two : (n >= 3 && n <= 10 ? '$n $few' : '${fig(n)} $many'));
String lessonsOf(int n) => countOf(n, 'درس واحد', 'درسان', 'دروس', 'درسًا');
String seriesOf(int n) => countOf(n, 'سلسلة واحدة', 'سلسلتان', 'سلاسل', 'سلسلة');

class Series {
  final int sid, n, pub, newest, dur;
  final String name, who, section;
  /// The Telegram channel the series was first posted in.
  final String chan;
  late final String key = plain('$name $who');
  Series(this.sid, this.name, this.who, this.section, this.n, this.pub, this.newest, this.dur, [this.chan = '']);
  factory Series.of(List r) => Series((r[0] as num).toInt(), en('${r[1]}'), en('${r[2]}'), '${r[3]}', (r[4] as num).toInt(), (r[5] as num).toInt(),
      (r[6] as num).toInt(), (r[7] as num).toInt(), r.length > 8 ? '${r[8]}' : '');
  bool get isQuran => section.isNotEmpty;

  /// The whole length, when the figure kept for it is a believable one (some old lists hold a wrong sum).
  int get length => n > 0 && dur / n <= 4 * 3600 ? dur : 0;
}

class Sheikh {
  final String name;
  final List<Series> series = [];
  int lessons = 0, newest = 0;
  late final String key = plain(name);
  Sheikh(this.name);

  /// The name as people say it, without the long kunya before it when one is there.
  String get short {
    final p = name.split(' ');
    if (p.length > 3 && (p[0] == 'أبو' || p[0] == 'ابو')) return p.sublist(2).join(' ');
    return name;
  }
}

class Lesson {
  final int src, sid;
  final int? number, msg;
  final String cap;

  /// What it is: a recording (a), one that can be heard from its own post (p, or v for a film), a film (w),
  /// an article (t), or a book or written sermon kept as a file (f).
  String kind = 'a';

  /// Where it was first posted: «channel/number».
  String post = '';
  late final String title, length, date;

  /// Which piece of its lesson this is, when one lesson came as several recordings (0 when it is whole).
  int part = 0;

  /// A recording kept somewhere else than the lessons' channel (a live lesson): its own address.
  String? url;

  /// The Hijri day alone, as written with the lesson.
  String get day => date.split('–').first.split(' - ').first.trim();
  Lesson(this.src, this.sid, this.number, this.msg, this.cap) {
    var t = '', l = '', d = '';
    for (final raw in cap.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('⏱')) {
        l = line.replaceFirst(RegExp(r'^⏱\s*(المدة:)?\s*'), '');
      } else if (line.startsWith('📅')) {
        d = line.replaceFirst(RegExp(r'^📅\s*'), '');
      } else if (t.isEmpty && !line.startsWith('#') && !line.startsWith('🎙') && !line.startsWith('🔗') && !line.startsWith('⏰')) {
        t = line.replaceFirst(RegExp(r'^[^\p{L}\p{N}(«]+', unicode: true), '');
      }
    }
    title = en(t);
    length = en(l);
    date = en(d);
  }
  bool get direct => kind == 'p' || kind == 'v';
  bool get playable => url != null || (msg != null && !readable && !isFile) || (direct && !kIsWeb);
  bool get isFilm => kind == 'v' || kind == 'w';
  bool get readable => kind == 't';
  bool get isFile => kind == 'f';
  String get audioUrl => url ?? '$kApi/audio?m=$msg';

  /// The address the sound is played from now. A recording heard from its own post is given a new address
  /// each day, so it is asked for when it is wanted.
  Future<String> address() async {
    if (url != null || msg != null || !direct) return audioUrl;
    final r = await http.get(Uri.parse('https://t.me/$post?embed=1')).timeout(const Duration(seconds: 20));
    final m = RegExp(r'<(?:video|audio)[^>]*src="([^"]+)"').firstMatch(r.body);
    if (r.statusCode != 200 || m == null) throw Exception('no address');
    return m.group(1)!.replaceAll('&amp;', '&');
  }
  String get telegram {
    if (msg != null && kSortedChannel.isNotEmpty) return 'https://t.me/$kSortedChannel/$msg';
    if (post.isNotEmpty) return 'https://t.me/$post';
    final c = Library.I.byId[sid]?.chan ?? '';
    return 'https://t.me/${c.isEmpty ? kSourceChannel : c}/${src % 100000}';
  }

  /// What to call it inside its own series: its title, or «الدرس 12» when it has none.
  String label(String seriesName) {
    if (title.isNotEmpty) return title;
    final w = sid == 118 ? 'خطبة' : (sid == 138 ? 'محاضرة' : (sid == 197 ? 'خطبة مكتوبة' : (kind == 't' ? 'مقال' : (kind == 'f' ? 'كتاب' : 'الدرس'))));
    return number != null ? '$w $number' : w;
  }
}

/// The whole list of the sheikh's lessons: read once, kept on the phone, and renewed when the guide's own list changes.
class Library extends ChangeNotifier {
  Library._();
  static final Library I = Library._();

  List<Series> series = [];
  List<Sheikh> sheikhs = [];
  final Map<int, Series> byId = {};
  final Map<String, Sheikh> byName = {};
  String version = '';
  bool loading = false, failed = false;
  int get lessons => series.fold(0, (a, s) => a + s.n);
  bool get ready => series.isNotEmpty;

  final Map<int, List<Lesson>> _lessons = {};

  int _at = 0;
  Map<String, dynamic> _items = const {}, _texts = const {};

  /// The list that came with the app opens at once with no network; a newer one takes its place when there is one.
  Future<void> load() async {
    try {
      final m = await compute(_decode, await rootBundle.loadString('assets/data/lib.json', cache: false));
      _take(m);
    } catch (_) {}
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    final kept = p.getString('lib2');
    if (kept != null) {
      try {
        final m = await compute(_decode, kept);
        if ((m['at'] as num) > _at) {
          _take(m);
          notifyListeners();
        } else {
          await p.remove('lib2');
        }
      } catch (_) {
        await p.remove('lib2');
      }
    }
    await refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    failed = false;
    try {
      final h = await http.get(Uri.parse('${kData}v.json')).timeout(const Duration(seconds: 20));
      if (h.statusCode == 200 && ((jsonDecode(h.body) as Map)['at'] as num) > _at) {
        final r = await http.get(Uri.parse('${kData}lib.json')).timeout(const Duration(seconds: 60));
        if (r.statusCode == 200) {
          final body = utf8.decode(r.bodyBytes);
          final m = await compute(_decode, body);
          if ((m['at'] as num) > _at) {
            _take(m);
            final p = await SharedPreferences.getInstance();
            await p.setString('lib2', body);
          }
        }
      }
    } catch (_) {
      failed = series.isEmpty;
    }
    loading = false;
    notifyListeners();
  }

  void _take(Map<String, dynamic> m) {
    _items = m['items'] as Map<String, dynamic>;
    _texts = m['texts'] as Map<String, dynamic>;
    _lessons.clear();
    _all = null;
    _at = (m['at'] as num?)?.toInt() ?? 0;
    final list = [for (final r in (m['series'] as List)) Series.of(r as List)];
    final names = <String, Sheikh>{};
    for (final s in list) {
      if (s.isQuran || s.who.isEmpty) continue;
      final sh = names.putIfAbsent(s.who, () => Sheikh(s.who));
      sh.series.add(s);
      sh.lessons += s.n;
      if (s.newest > sh.newest) sh.newest = s.newest;
    }
    final order = kSections.keys.toList();
    int at(Sheikh s) => order.contains(s.name) ? order.indexOf(s.name) : 99;
    final all = names.values.toList()..sort((a, b) => at(a).compareTo(at(b)));
    series = list;
    sheikhs = all;
    byId
      ..clear()
      ..addEntries(list.map((s) => MapEntry(s.sid, s)));
    byName
      ..clear()
      ..addAll(names);
    version = '${m['v'] ?? ''}';
  }

  List<Series> get quran => series.where((s) => s.isQuran).toList()..sort((a, b) => b.n.compareTo(a.n));
  List<Series> get latest => (series.where((s) => s.newest > 0).toList()..sort((a, b) => b.newest.compareTo(a.newest))).take(14).toList();

  Future<List<Lesson>> lessonsOfSeries(int sid) async => itemsIn(sid);

  List<Lesson> itemsIn(int sid) {
    final had = _lessons[sid];
    if (had != null) return had;
    final list = [
      for (final i in (_items['$sid'] as List? ?? const []))
        Lesson((i[0] as num).toInt(), sid, (i[1] as num?)?.toInt(), (i[2] as num?)?.toInt(), '${i[3] ?? ''}')
          ..kind = '${i[4]}'
          ..post = '${i[5]}'
    ];
    final seen = <int, int>{};
    for (final l in list) {
      if (l.number != null) seen[l.number!] = (seen[l.number!] ?? 0) + 1;
    }
    final at = <int, int>{};
    for (final l in list) {
      if (l.number != null && seen[l.number!]! > 1) l.part = at[l.number!] = (at[l.number!] ?? 0) + 1;
    }
    _lessons[sid] = list;
    return list;
  }

  /// Words typed in the search: the series and sheikhs are found on the phone at once.
  List<Series> findSeries(String q) {
    final words = plain(q).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final out = series.where((s) => words.every(s.key.contains)).toList()..sort((a, b) => b.n.compareTo(a.n));
    return out.take(60).toList();
  }

  List<Sheikh> findSheikhs(String q) {
    final words = plain(q).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    return sheikhs.where((s) => words.every(s.key.contains)).take(20).toList();
  }

  List<(Lesson, String)>? _all;

  /// The lessons and articles that hold the words, found on the phone itself.
  List<Lesson> findLessons(String q, {int max = 80}) {
    final words = plain(q).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return const [];
    final all = _all ??= [
      for (final s in series)
        for (final l in itemsIn(s.sid)) (l, plain('${l.title} ${s.name}'))
    ];
    final a = [for (final x in all) if (words.every(x.$2.contains)) x.$1];
    if (a.length < max && words.join().length >= 3) {
      final have = {for (final l in a) l.src};
      for (final x in all) {
        if (a.length >= max) break;
        if (x.$1.kind == 't' && !have.contains(x.$1.src) && words.every(plain('${_texts[x.$1.post] ?? ''}').contains)) a.add(x.$1);
      }
    }
    return a.take(max).toList();
  }

  /// The newest thing posted in the sections asked for.
  List<Lesson> newest(bool Function(Series) want, {int n = 8}) {
    final all = [
      for (final s in series)
        if (want(s)) ...itemsIn(s.sid)
    ].where((l) => l.title.isNotEmpty).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return all.take(n).toList();
  }

  /// The whole text of an article, as the sheikh wrote it.
  String text(String post) => '${_texts[post] ?? ''}';

  Future<Map<String, dynamic>?> stats() async {
    try {
      final r = await http.get(Uri.parse('$kApi/stats')).timeout(const Duration(seconds: 20));
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }


  void opened() {
    http.post(Uri.parse('$kApi/open')).timeout(const Duration(seconds: 10)).then((_) {}, onError: (_) {});
  }
}

Map<String, dynamic> _decode(String s) => jsonDecode(s) as Map<String, dynamic>;
