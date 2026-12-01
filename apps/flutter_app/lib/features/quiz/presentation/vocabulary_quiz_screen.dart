import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_body.dart';
import '../../settings/application/preview_preferences.dart';
import '../application/vocabulary_quiz_provider.dart';
import '../data/vocabulary_quiz_attempt_repository.dart';
import '../data/vocabulary_quiz_repository.dart';
import '../domain/vocabulary_quiz.dart';
import '../domain/vocabulary_quiz_progress.dart';
import 'pending_attempts_panel.dart';


class VocabularyQuizScreen extends ConsumerWidget {
  const VocabularyQuizScreen({
    super.key,
    this.target,
    this.invalidTarget = false,
  });

  final CapturedVocabularyQuizTarget? target;
  final bool invalidTarget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedLevel = ref.watch(previewLevelProvider);
    final capturedSession = ref.watch(capturedReadyQuizSessionProvider);
    final reviewTarget = target;
    final targeted = reviewTarget != null || invalidTarget;

    if (invalidTarget) {
      return PageBody(
        children: [
          const PageHeading(
            title: 'Ôn lại mục cần ôn',
            subtitle: 'Yêu cầu ôn tập không hợp lệ.',
          ),
          const Text(
            'Không thể mở mục ôn tập này. Hãy quay lại tiến độ và chọn lại.',
            key: Key('quiz-target-invalid'),
          ),
        ],
      );
    }

    if (reviewTarget != null &&
        (!reviewTarget.isCurrent ||
            capturedSession == null ||
            !capturedSession.isCurrent ||
            capturedSession.ownerId != reviewTarget.ownerId ||
            capturedSession.generation != reviewTarget.generation ||
            (reviewTarget.level != 'N5' && reviewTarget.level != 'N4') ||
            reviewTarget.itemId.isEmpty ||
            reviewTarget.itemId != reviewTarget.itemId.trim() ||
            reviewTarget.itemId.length > 128)) {
      return PageBody(
        children: [
          const PageHeading(
            title: 'Ôn lại mục cần ôn',
            subtitle: 'Phiên đăng nhập đã thay đổi.',
          ),
          const Text(
            'Mục ôn tập thuộc phiên trước và không được chuyển sang tài khoản hiện tại. Hãy quay lại tiến độ.',
            key: Key('quiz-target-session-changed'),
          ),
        ],
      );
    }

    final level = reviewTarget?.level ?? selectedLevel.name.toUpperCase();
    return PageBody(
      children: [
        PageHeading(
          title: targeted ? 'Ôn lại mục cần ôn' : 'Kiểm tra nhanh',
          subtitle: targeted
              ? 'Một câu từ đúng mục hiện hành. Chỉ xác nhận đã lưu khi máy chủ trả receipt hợp lệ.'
              : 'Chọn cách đọc theo dữ liệu gốc. Chỉ xác nhận đã lưu khi máy chủ trả receipt hợp lệ.',
        ),
        const PendingVocabularyQuizAttemptsPanel(),
        const SizedBox(height: 12),
        if (reviewTarget != null)
          Text(
            'Cấp độ $level · một mục từ nội dung hiện hành',
            key: const Key('quiz-target-level'),
          )
        else
          DropdownButton<PreviewLevel>(
            key: const Key('quiz-level'),
            value: selectedLevel,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: PreviewLevel.n5, child: Text('N5')),
              DropdownMenuItem(
                value: PreviewLevel.n4,
                child: Text('N4 · chưa tích hợp'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(previewLevelProvider.notifier).state = value;
              }
            },
          ),
        const SizedBox(height: 16),
        _VocabularyQuizRound(
          key: ValueKey('$level:${reviewTarget?.itemId ?? "all"}'),
          level: level,
          targetItemId: reviewTarget?.itemId,
          target: reviewTarget,
        ),
        const SizedBox(height: 16),
        const Text(
          'Không tự thay đổi SRS, MASTERED, thời gian học hoặc Daily Plan.',
        ),
      ],
    );
  }
}

class _VocabularyQuizRound extends ConsumerStatefulWidget {
  const _VocabularyQuizRound({
    super.key,
    required this.level,
    this.targetItemId,
    this.target,
  });

  final String level;
  final String? targetItemId;
  final CapturedVocabularyQuizTarget? target;

  @override
  ConsumerState<_VocabularyQuizRound> createState() =>
      _VocabularyQuizRoundState();
}

class _VocabularyQuizRoundState extends ConsumerState<_VocabularyQuizRound> {
  int _batchIndex = 0;
  VocabularyQuizSession? _session;
  VocabularyQuizAttempt? _pendingAttempt;
  CapturedReadyQuizSession? _attemptSession;
  VocabularyQuizAttemptReceipt? _savedReceipt;
  String? _submissionMessage;
  bool _isSubmitting = false;
  bool _retryable = false;

  bool get _canStartAnotherRound =>
      _pendingAttempt == null || _savedReceipt != null;

  @override
  Widget build(BuildContext context) {
    final request = (
      level: widget.level,
      batchIndex: _batchIndex,
      targetItemId: widget.targetItemId,
    );
    final provider = vocabularyQuizRoundProvider(request);
    ref.listen(provider, (_, next) {
      next.whenData((round) {
        if (mounted && !identical(_session?.round, round)) {
          setState(() => _session = VocabularyQuizSession(round));
        }
      });
    });
    final content = ref.watch(provider);

    return content.when(
      skipLoadingOnRefresh: false,
      skipLoadingOnReload: false,
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(),
          SizedBox(height: 12),
          Text('Đang tải câu hỏi…'),
        ],
      ),
      error: (error, _) => _error(error, () {
        ref.invalidate(provider);
      }),
      data: (round) {
        if (!identical(_session?.round, round)) {
          _session = VocabularyQuizSession(round);
        }
        return _buildRound(context, round, _session!);
      },
    );
  }

  Widget _error(Object error, VoidCallback retry) {
    if (error is QuizContentUnavailable) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '${error.level} chưa được tích hợp. Không thay thế bằng N5; '
            'nội dung đang chờ được rà soát.',
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Không tải được câu hỏi. Dữ liệu không thay đổi; hãy thử lại.',
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('quiz-retry'),
          onPressed: retry,
          child: const Text('Thử lại'),
        ),
      ],
    );
  }

  Widget _buildRound(
    BuildContext context,
    VocabularyQuizRound round,
    VocabularyQuizSession session,
  ) {
    if (round.status == VocabularyQuizBuildStatus.empty) {
      return const Text(
        'Chưa có từ vựng Kanji phù hợp để tạo câu hỏi.',
        key: Key('quiz-empty'),
      );
    }
    if (round.status == VocabularyQuizBuildStatus.targetUnavailable) {
      return const Text(
        'Mục cần ôn không còn trong nội dung hiện hành. Hãy tải lại tiến độ.',
        key: Key('quiz-target-unavailable'),
      );
    }
    if (round.status == VocabularyQuizBuildStatus.insufficientContent) {
      return const Text(
        'Chưa đủ bốn cách đọc khác nhau trong nội dung cấp độ này.',
        key: Key('quiz-insufficient'),
      );
    }
    if (session.isComplete) return _buildResult(round, session);

    final question = session.currentQuestion;
    if (question == null) {
      return const Text('Không có câu hỏi hiện tại.');
    }
    final answer = session.answers[question.questionId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Lượt ${round.batchIndex + 1} · Câu ${session.currentIndex + 1}/${round.questions.length}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (session.currentIndex + 1) / round.questions.length,
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.expression,
                  key: const Key('quiz-question-expression'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(question.meaningVi),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                key: Key('quiz-option-${option.id}'),
                onPressed: answer == null
                    ? () => setState(() {
                        _session = session.answer(
                          questionId: question.questionId,
                          optionId: option.id,
                        );
                      })
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                child: Text(option.label, textAlign: TextAlign.start),
              ),
            ),
          ),
        if (answer != null) ...[
          Card(
            key: const Key('quiz-answer-feedback'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(answer.isCorrect ? 'Chính xác!' : 'Chưa chính xác.'),
                  const SizedBox(height: 4),
                  Text('Cách đọc theo bài gốc: ${question.reading}'),
                  Text('Nghĩa: ${question.meaningVi}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('quiz-next'),
            onPressed: () => _advance(session, question.questionId),
            child: const Text('Câu tiếp theo'),
          ),
        ],
      ],
    );
  }

  void _advance(VocabularyQuizSession session, String questionId) {
    final next = session.next(questionId);
    if (identical(next, session)) return;
    setState(() => _session = next);
    if (next.isComplete) _submitCompletedAttempt(next);
  }

  void _submitCompletedAttempt(VocabularyQuizSession completed) {
    if (_pendingAttempt != null || _isSubmitting || _savedReceipt != null) {
      return;
    }
    final capturedSession = ref.read(capturedReadyQuizSessionProvider);
    if (capturedSession == null || !capturedSession.isCurrent) {
      setState(() {
        _submissionMessage =
            'Chưa có phiên đăng nhập sẵn sàng. Kết quả chỉ giữ trong lượt hiện tại; chưa có dữ liệu được lưu.';
        _retryable = false;
      });
      return;
    }

    final target = widget.target;
    if (target != null &&
        (!target.isCurrent ||
            target.ownerId != capturedSession.ownerId ||
            target.generation != capturedSession.generation)) {
      setState(() {
        _submissionMessage =
            'Phiên đăng nhập đã thay đổi. Không gửi mục ôn tập sang tài khoản khác.';
        _retryable = false;
      });
      return;
    }

    try {
      final attempt = VocabularyQuizAttempt.fromSession(
        eventId: ref.read(vocabularyQuizAttemptIdGeneratorProvider)(),
        completedAt: ref.read(vocabularyQuizAttemptClockProvider)().toUtc(),
        session: completed,
      );
      setState(() {
        _pendingAttempt = attempt;
        _attemptSession = capturedSession;
        _isSubmitting = true;
        _submissionMessage = null;
        _retryable = false;
      });
      unawaited(_submitAttempt(attempt, capturedSession));
    } catch (_) {
      setState(() {
        _submissionMessage = 'Không thể chuẩn bị lượt kiểm tra để đồng bộ.';
        _retryable = false;
      });
    }
  }

  Future<void> _submitAttempt(
    VocabularyQuizAttempt attempt,
    CapturedReadyQuizSession capturedSession,
  ) async {
    try {
      final repositoryFactory = ref.read(
        vocabularyQuizAttemptRepositoryFactoryProvider,
      );
      final result = await repositoryFactory(capturedSession).submit(attempt);
      if (!_isCurrentSubmission(attempt, capturedSession)) return;
      if (!result.isCurrent) {
        _failSubmission(
          attempt,
          capturedSession,
          'Phiên đăng nhập đã thay đổi. Không gửi lại lượt này sang tài khoản khác.',
        );
        return;
      }
      setState(() {
        _savedReceipt = result.receipt;
        _isSubmitting = false;
        _submissionMessage = null;
        _retryable = false;
      });
    } on VocabularyQuizSessionChanged {
      _failSubmission(
        attempt,
        capturedSession,
        'Phiên đăng nhập đã thay đổi. Không gửi lại lượt này sang tài khoản khác.',
      );
    } on VocabularyQuizSessionUnavailable {
      _failSubmission(
        attempt,
        capturedSession,
        'Phiên đăng nhập không còn sẵn sàng. Lượt này chưa được xác nhận đã lưu.',
      );
    } on VocabularyQuizRepositoryFailure catch (error) {
      _failSubmission(
        attempt,
        capturedSession,
        error.messageVi,
        retryable: error.retryable,
      );
    } catch (_) {
      _failSubmission(
        attempt,
        capturedSession,
        'Không thể xác nhận kết quả kiểm tra. Hãy tải lại sau khi kiểm tra phiên.',
      );
    }
  }

  bool _isCurrentSubmission(
    VocabularyQuizAttempt attempt,
    CapturedReadyQuizSession capturedSession,
  ) {
    final target = widget.target;
    return mounted &&
        identical(_pendingAttempt, attempt) &&
        identical(_attemptSession, capturedSession) &&
        (target == null ||
            (target.isCurrent &&
                target.ownerId == capturedSession.ownerId &&
                target.generation == capturedSession.generation));
  }

  void _failSubmission(
    VocabularyQuizAttempt attempt,
    CapturedReadyQuizSession capturedSession,
    String message, {
    bool retryable = false,
  }) {
    if (!_isCurrentSubmission(attempt, capturedSession)) return;
    setState(() {
      _isSubmitting = false;
      _submissionMessage = message;
      _retryable = retryable;
    });
  }

  void _retrySubmission() {
    final attempt = _pendingAttempt;
    final capturedSession = _attemptSession;
    if (attempt == null ||
        capturedSession == null ||
        !_retryable ||
        _isSubmitting) {
      return;
    }
    if (!capturedSession.isCurrent) {
      _failSubmission(
        attempt,
        capturedSession,
        'Phiên đăng nhập đã thay đổi. Không gửi lại lượt này sang tài khoản khác.',
      );
      return;
    }
    setState(() {
      _isSubmitting = true;
      _submissionMessage = null;
      _retryable = false;
    });
    unawaited(_submitAttempt(attempt, capturedSession));
  }

  Widget _submissionStatus() {
    if (_isSubmitting) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(key: Key('quiz-save-progress')),
          SizedBox(height: 8),
          Text('Đang gửi kết quả đến tài khoản…'),
        ],
      );
    }

    final receipt = _savedReceipt;
    if (receipt != null) {
      return Text(
        'Đã lưu vào tài khoản: ${receipt.correctCount}/${receipt.answerCount} câu đúng.',
        key: const Key('quiz-saved-receipt'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _submissionMessage ??
              'Chưa có phiên đăng nhập sẵn sàng. Kết quả chỉ giữ trong lượt hiện tại; chưa có dữ liệu được lưu.',
          key: const Key('quiz-save-message'),
        ),
        if (_retryable) ...[
          const SizedBox(height: 8),
          const Text(
            'Lần thử lại giữ nguyên mã và nội dung lượt để máy chủ có thể trả receipt gốc nếu lần gửi trước đã được nhận.',
          ),
          OutlinedButton(
            key: const Key('quiz-save-retry'),
            onPressed: _retrySubmission,
            child: const Text('Thử đồng bộ lại'),
          ),
        ],
      ],
    );
  }

  void _clearSubmission() {
    _pendingAttempt = null;
    _attemptSession = null;
    _savedReceipt = null;
    _submissionMessage = null;
    _isSubmitting = false;
    _retryable = false;
  }

  Widget _buildResult(
    VocabularyQuizRound round,
    VocabularyQuizSession session,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Hoàn thành lượt ôn'),
        const SizedBox(height: 8),
        Text(
          'Điểm tạm thời: ${session.scoreLabel}',
          key: const Key('quiz-score'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (session.incorrectQuestions.isEmpty)
          const Text('Bạn đã trả lời đúng tất cả câu hỏi.'),
        if (session.incorrectQuestions.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Cần ôn lại'),
          for (final question in session.incorrectQuestions)
            Card(
              child: ListTile(
                title: Text(question.expression),
                subtitle: Text('${question.reading} · ${question.meaningVi}'),
              ),
            ),
        ],
        const SizedBox(height: 12),
        _submissionStatus(),
        if (widget.target != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('quiz-back-to-progress'),
            onPressed: () => context.go('/progress'),
            child: const Text('Quay lại tiến độ'),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton(
          key: const Key('quiz-restart'),
          onPressed: _canStartAnotherRound
              ? () => setState(() {
                  _session = session.restart();
                  _clearSubmission();
                })
              : null,
          child: const Text('Làm lại lượt này'),
        ),
        if (round.hasNextBatch) ...[
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('quiz-next-batch'),
            onPressed: _canStartAnotherRound
                ? () => setState(() {
                    _batchIndex++;
                    _session = null;
                    _clearSubmission();
                  })
                : null,
            child: const Text('Làm tiếp lượt kế tiếp'),
          ),
        ],
      ],
    );
  }
}
