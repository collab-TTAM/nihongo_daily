import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_body.dart';
import '../application/grammar_quiz_provider.dart';
import '../application/vocabulary_quiz_provider.dart';
import '../data/grammar_quiz_history_repository.dart';
import '../data/vocabulary_quiz_attempt_repository.dart';
import '../data/vocabulary_quiz_repository.dart';
import '../domain/vocabulary_quiz.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String _level = 'N5';

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(capturedReadyQuizSessionProvider);
    final heading = const PageHeading(
      title: 'Tiến độ học tập',
      subtitle:
          'Lịch sử quiz chỉ lấy từ các lượt đã được máy chủ xác nhận cho phiên hiện tại.',
    );
    final levelSelector = Material(
      type: MaterialType.transparency,
      child: Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            key: const Key('progress-level-N5'),
            label: const Text('N5'),
            selected: _level == 'N5',
            onSelected: (_) => setState(() => _level = 'N5'),
          ),
          ChoiceChip(
            key: const Key('progress-level-N4'),
            label: const Text('N4'),
            selected: _level == 'N4',
            onSelected: (_) => setState(() => _level = 'N4'),
          ),
        ],
      ),
    );

    if (session == null || !session.isCurrent) {
      return PageBody(
        children: [
          heading,
          levelSelector,
          const SizedBox(height: 16),
          const _ProgressNotice(
            key: Key('progress-no-session'),
            icon: Icons.lock_outline,
            title: 'Chưa có phiên đăng nhập sẵn sàng',
            message:
                'Lịch sử cá nhân chỉ được tải khi caller cung cấp phiên Supabase đã xác minh. Bản preview mặc định không tạo tài khoản hoặc dữ liệu đã lưu.',
          ),
        ],
      );
    }

    final vocabularyState = ref.watch(vocabularyQuizProgressProvider(_level));
    final grammarState = ref.watch(grammarQuizProgressProvider(_level));
    return PageBody(
      children: [
        heading,
        levelSelector,
        const SizedBox(height: 16),
        Text('Từ vựng', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        vocabularyState.when(
          loading: () => const _ProgressLoading(key: Key('progress-loading')),
          error: (error, stackTrace) {
            final unavailableContent = error is QuizContentUnavailable;
            return _ProgressNotice(
              key: Key(
                unavailableContent
                    ? 'progress-n4-unavailable'
                    : 'progress-load-error',
              ),
              icon: unavailableContent
                  ? Icons.menu_book_outlined
                  : Icons.cloud_off_outlined,
              title: unavailableContent
                  ? 'Nội dung quiz $_level chưa khả dụng'
                  : 'Không thể tải tiến độ từ vựng',
              message: _safeErrorMessage(error),
              action: _canRetry(error)
                  ? FilledButton.tonalIcon(
                      key: const Key('progress-retry'),
                      onPressed: () => ref.invalidate(
                        vocabularyQuizProgressProvider(_level),
                      ),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử tải lại'),
                    )
                  : null,
            );
          },
          data: (snapshot) {
            if (snapshot == null || !snapshot.isCurrent) {
              return const _ProgressNotice(
                key: Key('progress-session-changed'),
                icon: Icons.sync_problem_outlined,
                title: 'Phiên đăng nhập đã thay đổi',
                message:
                    'Dữ liệu từ vựng của phiên cũ không được hiển thị. Hãy chờ tài khoản hiện tại sẵn sàng rồi tải lại.',
              );
            }
            return _buildSnapshot(context, snapshot);
          },
        ),
        const Divider(height: 32),
        Text('Ngữ pháp', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        grammarState.when(
          loading: () =>
              const _ProgressLoading(key: Key('progress-grammar-loading')),
          error: (error, stackTrace) => _ProgressNotice(
            key: const Key('progress-grammar-load-error'),
            icon: Icons.cloud_off_outlined,
            title: 'Không thể tải lịch sử ngữ pháp',
            message: _safeGrammarErrorMessage(error),
            action: _canRetryGrammar(error)
                ? FilledButton.tonalIcon(
                    key: const Key('progress-grammar-retry'),
                    onPressed: () {
                      ref.invalidate(grammarQuizHistoryProvider(_level));
                      ref.invalidate(grammarQuizProgressProvider(_level));
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Thử tải lại'),
                  )
                : null,
          ),
          data: (snapshot) {
            if (snapshot == null || !snapshot.isCurrent) {
              return const _ProgressNotice(
                key: Key('progress-grammar-session-changed'),
                icon: Icons.sync_problem_outlined,
                title: 'Phiên đăng nhập đã thay đổi',
                message:
                    'Lịch sử ngữ pháp của phiên cũ không được hiển thị. Hãy chờ tài khoản hiện tại sẵn sàng rồi tải lại.',
              );
            }
            return _buildGrammarSnapshot(context, snapshot);
          },
        ),
      ],
    );
  }

  Widget _buildSnapshot(
    BuildContext context,
    VocabularyQuizProgressSnapshot snapshot,
  ) {
    final progress = snapshot.progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (snapshot.contentStatus == VocabularyQuizBuildStatus.empty)
          const _ProgressNotice(
            icon: Icons.info_outline,
            title: 'Chưa có mục quiz hiện hành',
            message:
                'Nguồn từ vựng hiện tại không có mục đủ điều kiện để đối chiếu lịch sử.',
          ),
        if (snapshot.contentStatus ==
            VocabularyQuizBuildStatus.insufficientContent)
          _ProgressNotice(
            icon: Icons.info_outline,
            title: 'Chưa đủ dữ liệu câu hỏi',
            message:
                'Có ${snapshot.eligibleCount} mục đủ điều kiện, nhưng chưa có đủ bốn cách đọc phân biệt để tạo câu hỏi an toàn.',
          ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _ProgressMetric(
              label: 'Lượt quiz đã lưu',
              value: '${progress.attemptCount}',
              valueKey: 'progress-attempt-count',
            ),
            _ProgressMetric(
              label: 'Câu khớp nội dung hiện hành',
              value: '${progress.answerCount}',
              valueKey: 'progress-answer-count',
            ),
            _ProgressMetric(
              label: 'Câu đúng đã đối chiếu',
              value: '${progress.correctCount}',
              valueKey: 'progress-correct-count',
            ),
            _ProgressMetric(
              label: 'Mục đã luyện',
              value:
                  '${progress.practicedCurrentItemCount} / ${progress.eligibleCurrentItemCount}',
              valueKey: 'progress-practiced-current',
            ),
            _ProgressMetric(
              label: 'Mục chưa luyện',
              value: '${progress.unpracticedCurrentItemCount}',
              valueKey: 'progress-unpracticed-current',
            ),
            _ProgressMetric(
              label: 'Mục cần ôn',
              value: '${progress.needsReview.length}',
              valueKey: 'progress-needs-review',
            ),
            _ProgressMetric(
              label: 'Mốc nhớ lại',
              value: '${progress.recallMilestoneCurrentItemCount}',
              valueKey: 'progress-recall-milestones',
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (progress.attemptCount == 0)
          _ProgressNotice(
            icon: Icons.quiz_outlined,
            title: 'Chưa có lượt quiz được máy chủ xác nhận',
            message:
                'Khi có lượt N5 đã lưu, các câu trả lời sẽ được đối chiếu với đúng phiên bản nội dung hiện hành.',
            action: _level == 'N5'
                ? FilledButton.icon(
                    key: const Key('progress-quiz-cta'),
                    onPressed: () => context.go('/quiz'),
                    icon: const Icon(Icons.quiz_outlined),
                    label: const Text('Làm bài kiểm tra N5'),
                  )
                : null,
          )
        else if (progress.needsReview.isEmpty)
          const Text(
            'Chưa có mục nào cần ôn theo câu trả lời hiện hành gần nhất.',
          )
        else ...[
          Text('Các mục cần ôn', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final item in progress.needsReview.take(5))
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    title: Text(item.question.expression),
                    subtitle: Text(
                      '${item.question.reading} · ${item.question.meaningVi} · ${item.incorrectCount} lỗi',
                    ),
                    leading: const Icon(Icons.replay_outlined),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        key: Key('progress-review-${item.itemId}'),
                        onPressed: () => context.go(
                          '/quiz',
                          extra: CapturedVocabularyQuizTarget(
                            ownerId: snapshot.ownerId,
                            generation: snapshot.generation,
                            level: _level,
                            itemId: item.itemId,
                            isCurrent: () => snapshot.isCurrent,
                          ),
                        ),
                        icon: const Icon(Icons.replay_outlined),
                        label: const Text('Ôn mục này'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (progress.needsReview.length > 5)
            Text('Còn ${progress.needsReview.length - 5} mục cần ôn khác.'),
        ],
        const SizedBox(height: 16),
        const Text(
          'Mốc nhớ lại dùng quy tắc nd-quiz-recall-1 (ba lần đúng cách nhau ít nhất 24 giờ). Đây chỉ là bằng chứng nhớ lại minh bạch, không phải mastery và không cấp điểm SRS, thời gian học hay tiến độ Daily Plan.',
        ),
      ],
    );
  }

  Widget _buildGrammarSnapshot(
    BuildContext context,
    GrammarQuizProgressSnapshot snapshot,
  ) {
    final progress = snapshot.progress;
    final metrics = <Widget>[
      _ProgressMetric(
        label: 'Lượt ngữ pháp đã lưu',
        value: '${progress.attemptCount}',
        valueKey: 'progress-grammar-attempt-count',
      ),
      if (snapshot.contentAvailable) ...[
        _ProgressMetric(
          label: 'Câu khớp nội dung hiện hành',
          value: '${progress.currentAnswerCount}',
          valueKey: 'progress-grammar-current-answer-count',
        ),
        _ProgressMetric(
          label: 'Câu đúng đã đối chiếu',
          value: '${progress.currentCorrectCount}',
          valueKey: 'progress-grammar-current-correct-count',
        ),
        _ProgressMetric(
          label: 'Mẫu đã luyện',
          value:
              '${progress.practicedCurrentItemCount} / ${progress.eligibleCurrentItemCount}',
          valueKey: 'progress-grammar-practiced-current',
        ),
        _ProgressMetric(
          label: 'Mẫu chưa luyện',
          value: '${progress.unpracticedCurrentItemCount}',
          valueKey: 'progress-grammar-unpracticed-current',
        ),
        _ProgressMetric(
          label: 'Mẫu cần ôn',
          value: '${progress.needsReview.length}',
          valueKey: 'progress-grammar-needs-review-count',
        ),
        _ProgressMetric(
          label: 'Mốc nhớ lại',
          value: '${progress.recallMilestoneCurrentItemCount}',
          valueKey: 'progress-grammar-recall-milestones',
        ),
      ] else ...[
        _ProgressMetric(
          label: 'Câu trả lời máy chủ xác nhận',
          value: '${progress.serverAnswerCount}',
          valueKey: 'progress-grammar-server-answer-count',
        ),
        _ProgressMetric(
          label: 'Câu đúng theo máy chủ',
          value: '${progress.serverCorrectCount}',
          valueKey: 'progress-grammar-server-correct-count',
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!snapshot.contentAvailable)
          const _ProgressNotice(
            key: Key('progress-grammar-content-unavailable'),
            icon: Icons.menu_book_outlined,
            title: 'Chưa có nội dung ngữ pháp N4 trong bản core',
            message:
                'Lịch sử N4 vẫn được đọc từ máy chủ. Bản này chỉ hiển thị tổng số đã xác nhận; chưa đối chiếu phiên bản nội dung, chưa đề xuất mẫu cần ôn và không thay thế nội dung do người phụ trách N4 quản lý.',
          ),
        Wrap(spacing: 12, runSpacing: 12, children: metrics),
        const SizedBox(height: 16),
        if (progress.attemptCount == 0)
          _ProgressNotice(
            key: const Key('progress-grammar-empty'),
            icon: Icons.menu_book_outlined,
            title: 'Chưa có lượt quiz ngữ pháp được máy chủ xác nhận',
            message: snapshot.contentAvailable
                ? 'Khi có lượt N5 đã lưu, câu trả lời sẽ được đối chiếu với đúng phiên bản mẫu ngữ pháp hiện hành.'
                : 'Chưa có lịch sử ngữ pháp N4 cho tài khoản hiện tại.',
            action: snapshot.contentAvailable && _level == 'N5'
                ? FilledButton.icon(
                    key: const Key('progress-grammar-cta'),
                    onPressed: () => context.go('/grammar'),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Làm bài ngữ pháp N5'),
                  )
                : null,
          )
        else if (!snapshot.contentAvailable)
          const Text(
            'Tổng số trên đây là lịch sử do máy chủ xác nhận, không phải đối chiếu nội dung hiện hành hay bằng chứng mastery.',
          )
        else if (progress.needsReview.isEmpty)
          const Text(
            'Chưa có mẫu ngữ pháp hiện hành nào cần ôn theo câu trả lời gần nhất.',
          )
        else ...[
          Text(
            'Các mẫu ngữ pháp cần ôn',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final item in progress.needsReview.take(5))
            Card(
              child: ListTile(
                key: Key('progress-grammar-review-${item.itemId}'),
                leading: const Icon(Icons.replay_outlined),
                title: Text(item.question.pattern),
                subtitle: Text(
                  '${item.question.meaningVi} · ${item.incorrectCount} lỗi',
                ),
              ),
            ),
          if (progress.needsReview.length > 5)
            Text(
              'Còn ${progress.needsReview.length - 5} mẫu ngữ pháp cần ôn khác.',
            ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Mốc nhớ lại ngữ pháp dùng nd-quiz-recall-1: ba lần đúng cách nhau ít nhất 24 giờ. Đây chỉ là bằng chứng nhớ lại minh bạch, không phải mastery và không cấp điểm SRS, thời gian học hay tiến độ Daily Plan.',
        ),
      ],
    );
  }
}

String _safeErrorMessage(Object error) {
  if (error is QuizContentUnavailable) {
    return 'N4 chưa có bộ câu hỏi được đóng gói trong bản core hiện tại. Chưa tải lịch sử N4.';
  }
  if (error is VocabularyQuizSessionChanged) {
    return 'Phiên đăng nhập đã thay đổi trong lúc tải. Dữ liệu cũ không được hiển thị.';
  }
  if (error is VocabularyQuizSessionUnavailable) {
    return 'Chưa có phiên đăng nhập hợp lệ để tải lịch sử quiz.';
  }
  if (error is VocabularyQuizHistoryTooLarge) {
    return 'Lịch sử quá lớn để tải an toàn trong một lần.';
  }
  if (error is VocabularyQuizRepositoryFailure) {
    return error.messageVi;
  }
  return 'Không thể tải tiến độ quiz. Hãy thử lại sau.';
}

bool _canRetry(Object error) =>
    error is VocabularyQuizRepositoryFailure && error.retryable;

String _safeGrammarErrorMessage(Object error) {
  if (error is GrammarQuizHistorySessionChanged) {
    return 'Phiên đăng nhập đã thay đổi trong lúc tải lịch sử ngữ pháp. Dữ liệu cũ không được hiển thị.';
  }
  if (error is GrammarQuizHistorySessionUnavailable) {
    return 'Chưa có phiên đăng nhập hợp lệ để tải lịch sử ngữ pháp.';
  }
  if (error is GrammarQuizHistoryTooLarge) {
    return 'Lịch sử ngữ pháp quá lớn để tải an toàn trong một lần.';
  }
  if (error is GrammarQuizHistoryRepositoryFailure) {
    return error.messageVi;
  }
  return 'Không thể tải lịch sử ngữ pháp. Hãy thử lại sau.';
}

bool _canRetryGrammar(Object error) =>
    error is GrammarQuizHistoryRepositoryFailure && error.retryable;

class _ProgressLoading extends StatelessWidget {
  const _ProgressLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Expanded(child: Text('Đang tải lịch sử quiz của tài khoản...')),
          ],
        ),
      ),
    );
  }
}

class _ProgressNotice extends StatelessWidget {
  const _ProgressNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final String valueKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              const SizedBox(height: 8),
              Text(
                value,
                key: Key(valueKey),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
