import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/page_body.dart';
import '../../settings/application/preview_preferences.dart';
import '../application/grammar_quiz_provider.dart';
import '../data/grammar_quiz_repository.dart';
import '../domain/grammar_quiz.dart';

class GrammarQuizScreen extends ConsumerWidget {
  const GrammarQuizScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(previewLevelProvider);
    return PageBody(
      children: [
        const PageHeading(
          title: 'Luyện ngữ pháp',
          subtitle: 'Chọn mẫu câu tiếng Nhật theo nghĩa tiếng Việt.',
        ),
        DropdownButton<PreviewLevel>(
          key: const Key('grammar-level'),
          value: level,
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
        const SizedBox(height: 8),
        const Text(
          'Bài luyện tại thiết bị. Câu trả lời chưa được lưu lên máy chủ và '
          'không thay đổi SRS, mốc nhớ lại hoặc thời gian học.',
        ),
        const SizedBox(height: 16),
        _GrammarQuizRound(
          key: ValueKey(level),
          level: level.name.toUpperCase(),
        ),
      ],
    );
  }
}

class _GrammarQuizRound extends ConsumerStatefulWidget {
  const _GrammarQuizRound({super.key, required this.level});

  final String level;

  @override
  ConsumerState<_GrammarQuizRound> createState() => _GrammarQuizRoundState();
}

class _GrammarQuizRoundState extends ConsumerState<_GrammarQuizRound> {
  GrammarQuizSession? _session;

  @override
  Widget build(BuildContext context) {
    final provider = grammarQuizRoundProvider(widget.level);
    ref.listen(provider, (_, next) {
      next.whenData((round) {
        if (mounted && !identical(_session?.round, round)) {
          setState(() => _session = GrammarQuizSession(round));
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
          Text('Đang tải mẫu câu…'),
        ],
      ),
      error: (error, _) => _error(error, () => ref.invalidate(provider)),
      data: (round) {
        if (!identical(_session?.round, round)) {
          _session = GrammarQuizSession(round);
        }
        return _buildRound(context, round, _session!);
      },
    );
  }

  Widget _error(Object error, VoidCallback retry) {
    if (error is GrammarQuizContentUnavailable) {
      return const _GrammarNotice(
        key: Key('grammar-n4-unavailable'),
        title: 'Nội dung N4 chưa khả dụng',
        message:
            'Bản này chỉ tích hợp bài luyện ngữ pháp N5. Không thay thế N4 '
            'bằng dữ liệu N5; nội dung N4 đang chờ rà soát riêng.',
      );
    }
    return _GrammarNotice(
      title: 'Không tải được mẫu câu',
      message: 'Dữ liệu không thay đổi. Hãy thử tải lại.',
      action: OutlinedButton(
        key: const Key('grammar-retry'),
        onPressed: retry,
        child: const Text('Thử lại'),
      ),
    );
  }

  Widget _buildRound(
    BuildContext context,
    GrammarQuizRound round,
    GrammarQuizSession session,
  ) {
    if (round.status == GrammarQuizBuildStatus.empty) {
      return const _GrammarNotice(
        title: 'Chưa có mẫu câu phù hợp',
        message: 'Nguồn ngữ pháp hiện tại không có mục đang hoạt động.',
      );
    }
    if (round.status == GrammarQuizBuildStatus.insufficientContent) {
      return _GrammarNotice(
        title: 'Chưa đủ dữ liệu lựa chọn',
        message:
            'Có ${round.eligibleCount} mẫu câu đang hoạt động; cần ít nhất '
            '${GrammarQuizBuilder.optionCount} mẫu phân biệt để tạo câu hỏi.',
      );
    }
    if (session.isComplete) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hoàn thành lượt luyện',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Số câu đúng: ${session.correctCount} / '
                    '${round.questions.length}',
                    key: const Key('grammar-quiz-score'),
                  ),
                ],
              ),
            ),
          ),
          FilledButton(
            key: const Key('grammar-restart'),
            onPressed: () => setState(
              () => _session = GrammarQuizSession(round),
            ),
            child: const Text('Luyện lại'),
          ),
        ],
      );
    }

    final question = session.currentQuestion!;
    final answer = session.answers[question.questionId];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Câu ${session.currentIndex + 1} / ${round.questions.length}',
          key: const Key('grammar-question-count'),
        ),
        const SizedBox(height: 8),
        Text(
          'Chọn mẫu câu phù hợp với nghĩa tiếng Việt:',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              question.meaningVi,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              key: Key('grammar-option-${option.id}'),
              onPressed: answer == null
                  ? () => _answer(session, question, option)
                  : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
              child: Text(option.label, textAlign: TextAlign.start),
            ),
          ),
        if (answer != null) ...[
          Card(
            key: const Key('grammar-answer-feedback'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(answer.isCorrect ? 'Chính xác!' : 'Chưa chính xác.'),
                  const SizedBox(height: 4),
                  Text('Mẫu câu: ${question.pattern}'),
                  Text('Giải thích: ${question.explanationVi}'),
                  if (question.usageNotesVi.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Lưu ý sử dụng'),
                    for (final note in question.usageNotesVi)
                      Text('• $note'),
                  ],
                  if (question.commonMistakes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Lỗi thường gặp'),
                    for (final mistake in question.commonMistakes)
                      Text('• $mistake'),
                  ],
                  if (question.examples.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Ví dụ gốc'),
                    for (final example in question.examples)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(example.sentenceJa),
                            Text(example.readingJa),
                            Text(example.translationVi),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('grammar-next'),
            onPressed: () => _advance(session, question.questionId),
            child: Text(
              session.currentIndex + 1 == round.questions.length
                  ? 'Xem kết quả'
                  : 'Câu tiếp theo',
            ),
          ),
        ],
      ],
    );
  }

  void _answer(
    GrammarQuizSession session,
    GrammarQuizQuestion question,
    GrammarQuizOption option,
  ) {
    final next = session.answer(
      questionId: question.questionId,
      optionId: option.id,
    );
    if (identical(next, session)) return;
    setState(() => _session = next);
  }

  void _advance(GrammarQuizSession session, String questionId) {
    final next = session.next(questionId);
    if (identical(next, session)) return;
    setState(() => _session = next);
  }
}

class _GrammarNotice extends StatelessWidget {
  const _GrammarNotice({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final actionWidget = action;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message),
            if (actionWidget != null) ...[
              const SizedBox(height: 12),
              actionWidget,
            ],
          ],
        ),
      ),
    );
  }
}
