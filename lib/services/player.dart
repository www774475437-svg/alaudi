import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../data/api.dart';
import 'downloads.dart';
import 'store.dart';

/// The one player of the app: a series is given to it with the lesson to begin from, and the
/// lessons after it follow by themselves. It goes on with the screen off and shows on the lock screen.
class Player extends ChangeNotifier {
  Player._();
  static final Player I = Player._();

  final AudioPlayer _p = AudioPlayer();
  List<Lesson> queue = [];
  Series? series;
  int index = -1;
  bool playing = false, waiting = false;
  Duration position = Duration.zero, duration = Duration.zero, buffered = Duration.zero;
  String? problem; // a short reason when a lesson could not be played
  DateTime? sleepAt;
  Timer? _sleep;
  int _kept = 0;
  bool _started = false, _ended = false;
  int _turn = 0; // counts what was asked for, so a slow answer to an older touch is left

  Lesson? get current => index >= 0 && index < queue.length ? queue[index] : null;
  bool get active => current != null;
  bool get hasNext => index + 1 < queue.length;
  bool get hasPrev => index > 0;

  String titleOf(Lesson l) {
    final s = series;
    if (s == null) return l.title.isEmpty ? 'درس' : l.title;
    return l.label(s.name);
  }

  void _start() {
    if (_started) return;
    _started = true;
    _p.playerStateStream.listen((st) {
      playing = st.playing && st.processingState != ProcessingState.completed;
      waiting = st.processingState == ProcessingState.loading || st.processingState == ProcessingState.buffering;
      if (st.processingState == ProcessingState.completed) {
        final c = current;
        if (c != null && !_ended) {
          _ended = true;
          Store.I.markHeard(c.src);
          if (hasNext) unawaited(_playAt(index + 1, 0));
        }
      }
      notifyListeners();
    });
    _p.positionStream.listen((d) {
      position = d;
      final c = current, s = series;
      if (c != null && s != null && (d.inSeconds - _kept).abs() >= 5) {
        _kept = d.inSeconds;
        Store.I.keepPlace(s.sid, c.src, d.inSeconds);
      }
      notifyListeners();
    });
    _p.bufferedPositionStream.listen((d) => buffered = d);
    _p.durationStream.listen((d) {
      duration = d ?? Duration.zero;
      notifyListeners();
    });
    _p.errorStream.listen((e) => _failed());
  }

  void _failed() {
    problem = 'تعذّر تشغيل هذا الدرس الآن. جرّب درسًا آخر أو عُد إليه بعد قليل.';
    waiting = false;
    playing = false;
    notifyListeners();
  }

  /// Plays [all] beginning from the lesson at [at]; only the lessons that can be played are queued.
  Future<void> open(Series s, List<Lesson> all, Lesson first, {bool resume = true, int? at0}) async {
    _start();
    final list = all.where((l) => l.playable).toList();
    final at = list.indexWhere((l) => l.src == first.src);
    if (at < 0) return;
    series = s;
    queue = list;
    final from = at0 != null ? at0 + 3 : (resume && !Store.I.heard.contains(first.src) ? (Store.I.places[first.src] ?? 0) : 0);
    await _playAt(at, from);
  }

  Future<void> _playAt(int i, int from) async {
    if (i < 0 || i >= queue.length) return;
    final turn = ++_turn, l = queue[i], s = series!;
    index = i;
    problem = null;
    waiting = true;
    position = duration = Duration.zero;
    _kept = 0;
    notifyListeners();
    try {
      final f = Downloads.I.pathOf(l.src);
      final u = f != null ? Uri.file(f) : Uri.parse(await l.address());
      if (turn != _turn) return;
      await _p.setAudioSource(AudioSource.uri(u, tag: MediaItem(id: '${l.src}', title: titleOf(l), album: s.name, artist: kSheikh)),
          initialPosition: Duration(seconds: from > 5 ? from - 3 : 0));
      if (turn != _turn) return;
      _ended = false;
      await _p.setSpeed(Store.I.speed);
      Store.I.keepPlace(s.sid, l.src, from, silent: false);
      unawaited(_p.play());
    } catch (_) {
      if (turn == _turn) _failed();
    }
  }

  void toggle() {
    if (!active) return;
    if (_p.playing) {
      _p.pause();
    } else {
      if (_p.processingState == ProcessingState.completed) {
        _ended = false;
        _p.seek(Duration.zero);
      }
      _p.play();
    }
  }

  void seek(Duration d) {
    if (d < Duration.zero) d = Duration.zero;
    if (duration > Duration.zero && d > duration) d = duration;
    _p.seek(d);
  }

  void jump(int seconds) => seek(position + Duration(seconds: seconds));
  void next() {
    if (hasNext) _playAt(index + 1, 0);
  }

  void prev() {
    if (position.inSeconds > 5 || !hasPrev) {
      _p.seek(Duration.zero);
    } else {
      _playAt(index - 1, 0);
    }
  }

  void goTo(int i) {
    if (i >= 0 && i < queue.length) {
      _playAt(i, 0);
    }
  }

  void setSpeed(double s) {
    Store.I.setSpeed(s);
    _p.setSpeed(s);
    notifyListeners();
  }

  /// Stops by itself after [minutes]; zero cancels it.
  void sleepIn(int minutes) {
    _sleep?.cancel();
    sleepAt = null;
    if (minutes > 0) {
      sleepAt = DateTime.now().add(Duration(minutes: minutes));
      _sleep = Timer(Duration(minutes: minutes), () {
        _p.pause();
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  Future<void> close() async {
    _sleep?.cancel();
    sleepAt = null;
    _turn++;
    final c = current, s = series;
    if (c != null && s != null) Store.I.keepPlace(s.sid, c.src, position.inSeconds, silent: false);
    await _p.stop();
    queue = [];
    index = -1;
    series = null;
    playing = false;
    notifyListeners();
  }
}
