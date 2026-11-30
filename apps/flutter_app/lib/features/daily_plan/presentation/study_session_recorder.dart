import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/daily_plan_provider.dart';
import '../data/daily_plan_repository.dart';
import '../domain/completed_study_session.dart';
import '../domain/daily_plan.dart';

abstract interface class StudySessionClock {
  Duration get elapsed;
  void start();
  void stop();
}

final class StopwatchStudySessionClock implements StudySessionClock {
  final Stopwatch _stopwatch = Stopwatch();

  @override
  Duration get elapsed => _stopwatch.elapsed;

  @override
  void start() => _stopwatch.start();

  @override
  void stop() => _stopwatch.stop();
}

/// Explicit, caller-owned study-session recorder. It never installs Auth or
/// reports success until the repository validates the server's response.
class DailyPlanSessionRecorder extends ConsumerStatefulWidget {
  const DailyPlanSessionRecorder({
    required this.repository,
    required this.date,
    required this.availableAreas,
    this.clockFactory = StopwatchStudySessionClock.new,
    this.nowUtc = _nowUtc,
    this.eventIdGenerator = _newUuidV4,
    super.key,
  });

  final DailyPlanRepository repository;
  final DailyPlanDate date;
  final List<DailyPlanArea> availableAreas;
  final StudySessionClock Function() clockFactory;
  final DateTime Function() nowUtc;
  final String Function() eventIdGenerator;

  @override
  ConsumerState<DailyPlanSessionRecorder> createState() =>
      _DailyPlanSessionRecorderState();
}

class _DailyPlanSessionRecorderState
    extends ConsumerState<DailyPlanSessionRecorder> {
  static const _minimumDuration = Duration(minutes: 1);
  static const _maximumDuration = Duration(hours: 25);
  static const _maximumClockDrift = Duration(seconds: 10);

  DailyPlanArea? _selectedArea;
  DailyPlanArea? _activeArea;
  StudySessionClock? _clock;
  Timer? _ticker;
  DateTime? _startedAt;
  Duration _elapsed = Duration.zero;
  CompletedStudySession? _pending;
  DailyPlanFailure? _failure;
  String? _localError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedArea = _firstArea;
  }

  DailyPlanArea? get _firstArea => widget.availableAreas.isEmpty
      ? null
      : widget.availableAreas.first;

  @override
  void didUpdateWidget(covariant DailyPlanSessionRecorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.repository, widget.repository) ||
        oldWidget.date.value != widget.date.value) {
      _reset();
      _selectedArea = _firstArea;
      return;
    }
    if (_activeArea != null &&
        !widget.availableAreas.contains(_activeArea)) {
      _reset();
    }
    if (_selectedArea != null &&
        !widget.availableAreas.contains(_selectedArea)) {
      _selectedArea = _firstArea;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _clock?.stop();
    super.dispose();
  }

  void _reset() {
    _ticker?.cancel();
    _clock?.stop();
    _ticker = null;
    _clock = null;
    _startedAt = null;
    _activeArea = null;
    _elapsed = Duration.zero;
    _pending = null;
    _failure = null;
    _localError = null;
    _saving = false;
  }

  void _start() {
    if (!widget.repository.isCurrent ||
        !widget.repository.canSubmitStudySession ||
        _selectedArea == null ||
        _clock != null ||
        _pending != null ||
        _saving) {
      return;
    }
    try {
      final clock = widget.clockFactory();
      final startedAt = widget.nowUtc().toUtc();
      clock.start();
      setState(() {
        _clock = clock;
        _startedAt = startedAt;
        _activeArea = _selectedArea;
        _elapsed = Duration.zero;
        _failure = null;
        _localError = null;
      });
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (!widget.repository.isCurrent) {
          setState(_reset);
          return;
        }
        final activeClock = _clock;
        if (activeClock != null) {
          setState(() => _elapsed = activeClock.elapsed);
        }
      });
    } on Object {
      setState(() {
        _localError = 'Không thể bắt đầu bộ đếm an toàn. Chưa gửi dữ liệu.';
      });
    }
  }

  bool get _canFinish =>
      _clock != null &&
      _elapsed >= _minimumDuration &&
      _elapsed <= _maximumDuration;

  Future<void> _finish() async {
    final clock = _clock;
    final startedAt = _startedAt;
    final area = _activeArea;
    if (clock == null || startedAt == null || area == null || !_canFinish) {
      return;
    }

    final elapsed = clock.elapsed;
    clock.stop();
    _ticker?.cancel();
    final endedAt = widget.nowUtc().toUtc();
    final wallElapsed = endedAt.difference(startedAt);
    final drift = (wallElapsed.inMilliseconds - elapsed.inMilliseconds).abs();
    if (wallElapsed < _minimumDuration ||
        wallElapsed > _maximumDuration ||
        drift > _maximumClockDrift.inMilliseconds) {
      setState(() {
        _clock = null;
        _ticker = null;
        _startedAt = null;
        _activeArea = null;
        _elapsed = Duration.zero;
        _localError =
            'Thời gian hệ thống không nhất quán. Buổi học chưa được gửi.';
      });
      return;
    }

    late final CompletedStudySession event;
    try {
      event = CompletedStudySession(
        clientEventId: widget.eventIdGenerator(),
        date: widget.date,
        area: area,
        startedAt: startedAt,
        endedAt: endedAt,
      );
    } on Object {
      setState(() {
        _clock = null;
        _ticker = null;
        _startedAt = null;
        _activeArea = null;
        _elapsed = Duration.zero;
        _localError =
            'Không thể tạo bản ghi buổi học hợp lệ. Chưa gửi dữ liệu.';
      });
      return;
    }

    setState(() {
      _clock = null;
      _ticker = null;
      _startedAt = null;
      _activeArea = null;
      _elapsed = elapsed;
      _pending = event;
      _failure = null;
      _localError = null;
    });
    await _submitPending();
  }

  bool _canRetryManually(DailyPlanFailure failure) =>
      !const {
        DailyPlanErrorCode.unauthorized,
        DailyPlanErrorCode.forbidden,
        DailyPlanErrorCode.notFound,
        DailyPlanErrorCode.validationFailure,
        DailyPlanErrorCode.syncConflict,
      }.contains(failure.code);

  Future<void> _submitPending() async {
    final event = _pending;
    if (event == null || _saving) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      await widget.repository.submit(event);
      if (!mounted) return;
      if (!widget.repository.isCurrent) {
        setState(_reset);
        return;
      }
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'Máy chủ đã xác nhận buổi học. Đang tải lại kế hoạch.',
          ),
        ),
      );
      setState(() {
        _pending = null;
        _failure = null;
        _localError = null;
      });
      // A replay may return an older plan snapshot. Always reload the latest
      // authoritative projection rather than displaying the replay payload.
      ref.invalidate(dailyPlanProvider);
    } on DailyPlanFailure catch (failure) {
      if (!mounted) return;
      if (!widget.repository.isCurrent) {
        setState(_reset);
        return;
      }
      setState(() {
        _failure = failure;
        if (!_canRetryManually(failure)) _pending = null;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _failure = const DailyPlanFailure(DailyPlanErrorCode.internalError);
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _cancelActive() {
    setState(() {
      _ticker?.cancel();
      _clock?.stop();
      _ticker = null;
      _clock = null;
      _startedAt = null;
      _activeArea = null;
      _elapsed = Duration.zero;
      _localError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.repository.isCurrent) {
      _reset();
      return _notice(
        'Phiên đăng nhập đã thay đổi',
        'Bộ ghi nhận đã dừng. Dữ liệu của phiên cũ không được gửi.',
      );
    }
    if (!widget.repository.canSubmitStudySession) {
      return _notice(
        'Ghi nhận buổi học chưa được kết nối',
        'Phiên hiện tại chỉ có quyền đọc kế hoạch. '
        'Chưa có thao tác lưu buổi học.',
      );
    }
    if (widget.availableAreas.isEmpty) {
      return _notice(
        'Chưa có phần học khả dụng',
        'Các phần đang ở trạng thái BLOCKED không thể ghi nhận thời gian.',
      );
    }

    final active = _clock != null;
    final pending = _pending != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ghi nhận buổi học',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Thời gian chỉ được cộng vào kế hoạch sau khi máy chủ xác nhận. '
              'Đây là thời lượng tự báo cáo, không phải điểm thành thạo.',
            ),
            const SizedBox(height: 12),
            if (active) ...[
              Text('Đang học: ${_areaLabel(_activeArea!)}'),
              const SizedBox(height: 4),
              Semantics(
                label: 'Thời lượng buổi học',
                value: _formatElapsed(_elapsed),
                child: Text(
                  _formatElapsed(_elapsed),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              if (_elapsed < _minimumDuration)
                const Text('Cần ít nhất 1 phút trước khi kết thúc buổi học.'),
              if (_elapsed > _maximumDuration)
                const Text('Buổi học vượt giới hạn 25 giờ. Hãy hủy phiên này.'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _canFinish ? _finish : null,
                    icon: const Icon(Icons.check),
                    label: const Text('Kết thúc & lưu'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _cancelActive,
                    icon: const Icon(Icons.close),
                    label: const Text('Hủy buổi học'),
                  ),
                ],
              ),
            ] else if (pending) ...[
              Text(
                'Buổi học ${_areaLabel(_pending!.area)} chưa được xác nhận. '
                'Hãy gửi lại đúng sự kiện này; không tạo buổi mới.',
              ),
              const SizedBox(height: 8),
              if (_saving)
                const Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text('Đang chờ máy chủ xác nhận...'),
                  ],
                )
              else
                FilledButton.icon(
                  onPressed: _submitPending,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Thử gửi lại'),
                ),
            ] else ...[
              DropdownButton<DailyPlanArea>(
                value: _selectedArea,
                isExpanded: true,
                items: [
                  for (final area in widget.availableAreas)
                    DropdownMenuItem(
                      value: area,
                      child: Text(_areaLabel(area)),
                    ),
                ],
                onChanged: (area) => setState(() => _selectedArea = area),
              ),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Bắt đầu học'),
              ),
            ],
            if (_failure != null) ...[
              const SizedBox(height: 8),
              Text(
                _failure!.messageVi,
                key: const Key('study-session-failure'),
              ),
            ],
            if (_localError != null) ...[
              const SizedBox(height: 8),
              Text(
                _localError!,
                key: const Key('study-session-local-error'),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Bản ghi chờ chỉ được giữ trong màn hình hiện tại. '
              'Phục hồi sau khi đóng hoặc khởi động lại chưa khả dụng.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _notice(String title, String message) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(message),
        ],
      ),
    ),
  );
}

DateTime _nowUtc() => DateTime.now().toUtc();

String _newUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final value = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${value.substring(0, 8)}-${value.substring(8, 12)}-'
      '${value.substring(12, 16)}-${value.substring(16, 20)}-'
      '${value.substring(20)}';
}

String _formatElapsed(Duration elapsed) {
  final seconds = elapsed.inSeconds;
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remainder = seconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${remainder.toString().padLeft(2, '0')}';
}

String _areaLabel(DailyPlanArea area) => switch (area) {
  DailyPlanArea.srs => 'Ôn tập SRS',
  DailyPlanArea.vocabulary => 'Từ vựng',
  DailyPlanArea.kanji => 'Kanji',
  DailyPlanArea.grammar => 'Ngữ pháp',
  DailyPlanArea.listeningReading => 'Nghe và đọc',
  DailyPlanArea.aiConversation => 'Hội thoại AI',
  DailyPlanArea.quizReview => 'Ôn tập kiểm tra',
};
