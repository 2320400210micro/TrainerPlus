import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../plan/plan_generator.dart';
import 'run_math.dart';
import 'voice_coach.dart';

enum RunStatus { idle, running, paused, finished }

class RunState {
  const RunState({
    this.status = RunStatus.idle,
    this.elapsedSeconds = 0,
    this.distanceMeters = 0,
    this.workout,
    this.startedAt,
    this.lastCue,
    this.locationAvailable = true,
    this.message,
  });

  final RunStatus status;
  final int elapsedSeconds;
  final double distanceMeters;

  /// null ise serbest koşu.
  final Workout? workout;
  final DateTime? startedAt;
  final String? lastCue;
  final bool locationAvailable;
  final String? message;

  RunState copyWith({
    RunStatus? status,
    int? elapsedSeconds,
    double? distanceMeters,
    Workout? workout,
    bool clearWorkout = false,
    String? lastCue,
    bool? locationAvailable,
    String? message,
    bool clearMessage = false,
  }) =>
      RunState(
        status: status ?? this.status,
        elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
        distanceMeters: distanceMeters ?? this.distanceMeters,
        workout: clearWorkout ? null : (workout ?? this.workout),
        startedAt: startedAt,
        lastCue: lastCue ?? this.lastCue,
        locationAvailable: locationAvailable ?? this.locationAvailable,
        message: clearMessage ? null : (message ?? this.message),
      );

  /// Planlı antrenmanda şu anki parça; yoksa null.
  Segment? get currentSegment {
    final w = workout;
    if (w == null) return null;
    final i = segmentIndexAt(w, elapsedSeconds);
    return i == null ? null : w.segments[i];
  }
}

final speakerProvider = Provider<Speaker>((ref) => TtsSpeaker());

class RunController extends Notifier<RunState> {
  Timer? _timer;
  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  CoachSchedule? _schedule;
  bool _voiceEnabled = true;

  @override
  RunState build() {
    ref.onDispose(_cancelAll);
    return const RunState();
  }

  bool get voiceEnabled => _voiceEnabled;

  void setVoiceEnabled(bool value) {
    _voiceEnabled = value;
    if (!value) ref.read(speakerProvider).stop();
  }

  /// [workout] null ise serbest koşu başlatır.
  Future<void> start({Workout? workout}) async {
    if (state.status == RunStatus.running) return;
    _cancelAll();
    _lastPosition = null;
    _schedule = workout == null ? CoachSchedule.freeRun() : CoachSchedule.forWorkout(workout);
    state = RunState(
      status: RunStatus.running,
      workout: workout,
      startedAt: DateTime.now(),
    );

    await _startLocation();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _tick(advance: false);
  }

  void pause() {
    if (state.status != RunStatus.running) return;
    _timer?.cancel();
    _positionSub?.pause();
    _lastPosition = null;
    state = state.copyWith(status: RunStatus.paused);
  }

  void resume() {
    if (state.status != RunStatus.paused) return;
    _lastPosition = null;
    _positionSub?.resume();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    state = state.copyWith(status: RunStatus.running);
  }

  void finish() {
    if (state.status == RunStatus.idle || state.status == RunStatus.finished) return;
    _cancelAll();
    ref.read(speakerProvider).stop();
    state = state.copyWith(status: RunStatus.finished);
  }

  void reset() {
    _cancelAll();
    state = const RunState();
  }

  void _tick({bool advance = true}) {
    final elapsed = advance ? state.elapsedSeconds + 1 : state.elapsedSeconds;
    final due = _schedule?.popDue(elapsed) ?? const <String>[];
    state = state.copyWith(
      elapsedSeconds: elapsed,
      lastCue: due.isNotEmpty ? due.last : null,
    );
    if (_voiceEnabled && due.isNotEmpty) {
      ref.read(speakerProvider).speak(due.join(' '));
    }
    // Planlı antrenman bitince otomatik sonlandır.
    final w = state.workout;
    if (w != null && elapsed >= w.totalMinutes * 60) {
      finish();
    }
  }

  Future<void> _startLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        state = state.copyWith(
          locationAvailable: false,
          message: 'Konum servisi kapalı; yalnızca süre takip edilecek.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        state = state.copyWith(
          locationAvailable: false,
          message: 'Konum izni verilmedi; yalnızca süre takip edilecek.',
        );
        return;
      }
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        ),
      ).listen(_onPosition, onError: (_) {
        state = state.copyWith(
          locationAvailable: false,
          message: 'Konum alınamadı; yalnızca süre takip ediliyor.',
        );
      });
    } catch (_) {
      state = state.copyWith(
        locationAvailable: false,
        message: 'Konum başlatılamadı; yalnızca süre takip edilecek.',
      );
    }
  }

  void _onPosition(Position p) {
    if (state.status != RunStatus.running) return;
    // Düşük doğruluklu okumaları yok say.
    if (p.accuracy > 30) return;
    final last = _lastPosition;
    _lastPosition = p;
    if (last == null) return;
    final d = haversineMeters(last.latitude, last.longitude, p.latitude, p.longitude);
    // İki okuma arasında 50 m'den büyük sıçramalar GPS gürültüsü sayılır.
    if (d > 50) return;
    state = state.copyWith(distanceMeters: state.distanceMeters + d);
  }

  void _cancelAll() {
    _timer?.cancel();
    _timer = null;
    _positionSub?.cancel();
    _positionSub = null;
  }
}

final runControllerProvider =
    NotifierProvider<RunController, RunState>(RunController.new);
