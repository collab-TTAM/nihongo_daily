import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/grammar_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/application/vocabulary_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_repository.dart';
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';
import 'package:nihongo_daily/features/quiz/presentation/progress_screen.dart';
import 'package:nihongo_daily/features/quiz/presentation/vocabulary_quiz_screen.dart';

const _owner = '11111111-1111-4111-8111-111111111111';

class _MemoryJournal implements VocabularyQuizAttemptJournal {
  @override
  Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt) async {}

  @override
  Future<List<VocabularyQuizAttempt>> loadPending(String ownerId) async =>
      const [];

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {}

  @override
  Future<void> close() async {}
}

class _TestQuizRepository implements VocabularyQuizRepository {
  _TestQuizRepository(this.loader);

  final Future<List<VocabularyQuizEntry>> Function(String level) loader;
  final requestedLevels = <String>[];

  @override
  Future<List<VocabularyQuizEntry>> load(String level) {
    requestedLevels.add(level);
    return loader(level);
  }
}

class _TestGrammarRepository implements GrammarQuizRepository {
  _TestGrammarRepository(this.loader);

  final Future<List<GrammarQuizEntry>> Function(String level) loader;

  @override
  Future<List<GrammarQuizEntry>> load(String level) => loader(level);
}

List<GrammarQuizEntry> _grammarEntries([int count = 4]) => List.generate(
  count,
  (index) => GrammarQuizEntry(
    id: '40000000-0000-4000-8000-${(index + 1).toString().padLeft(12, '0')}',
    jlptLevel: 'N5',
    contentVersion: 1,
    title: 'Mẫu ngữ pháp $index',
    pattern: '～です$index',
    meaningVi: 'Nghĩa $index',
    explanationVi: 'Giải thích mẫu $index',
    usageNotesVi: const [],
    commonMistakes: const [],
    examples: const [],
    isActive: true,
  ),
);

Map<String, Object?> _grammarHistoryItem(
  GrammarQuizQuestion question, {
  required int event,
  required bool correct,
  String level = 'N5',
  String completedAt = '2026-12-02T05:00:00.000000Z',
}) {
  final selectedOptionId = correct
      ? question.correctOptionId
      : question.options
            .firstWhere((option) => option.id != question.correctOptionId)
            .id;
  return {
    'event_id': _eventId(50 + event),
    'level': level,
    'completed_at': completedAt,
    'answer_count': 1,
    'correct_count': correct ? 1 : 0,
    'answer_results': [
      {
        'item_id': question.sourceId,
        'content_version': question.contentVersion,
        'choice_ids': question.options.map((option) => option.id).toList(),
        'choice_versions': question.options
            .map((option) => option.contentVersion)
            .toList(),
        'selected_option_id': selectedOptionId,
        'correct_option_id': question.correctOptionId,
        'is_correct': correct,
      },
    ],
  };
}

Map<String, Object?> _grammarHistoryPage(
  List<Map<String, Object?>> items, {
  String level = 'N5',
}) => {
  'format_version': 'nd-grammar-quiz-attempt-history-1',
  'level': level,
  'items': items,
  'has_more': false,
  'next_cursor': null,
};

List<VocabularyQuizEntry> _entries([int count = 12]) => List.generate(
  count,
  (index) => VocabularyQuizEntry(
    id: '00000000-0000-4000-8000-${(index + 1).toString().padLeft(12, '0')}',
    jlptLevel: 'N5',
    contentVersion: 1,
    expression: '学生$index',
    reading: 'がくせい$index',
    meaningVi: 'học sinh $index',
    isActive: true,
  ),
);

String _eventId(int value) =>
    '00000000-0000-4000-8000-${value.toString().padLeft(12, '0')}';

Map<String, Object?> _historyItem(
  VocabularyQuizQuestion question, {
  required bool correct,
}) {
  final selectedOptionId = correct
      ? question.correctOptionId
      : question.options
            .firstWhere((option) => option.id != question.correctOptionId)
            .id;
  return {
    'event_id': _eventId(1),
    'level': 'N5',
    'completed_at': '2026-11-29T05:00:00.000000Z',
    'answer_count': 1,
    'correct_count': correct ? 1 : 0,
    'answer_results': [
      {
        'item_id': question.sourceId,
        'content_version': question.contentVersion,
        'choice_ids': question.options.map((option) => option.id).toList(),
        'selected_option_id': selectedOptionId,
        'correct_option_id': question.correctOptionId,
        'is_correct': correct,
      },
    ],
  };
}

Map<String, Object?> _historyPage(
  List<Map<String, Object?>> items, {
  String level = 'N5',
}) => {
  'format_version': 'nd-quiz-attempt-history-1',
  'level': level,
  'items': items,
  'has_more': false,
  'next_cursor': null,
};

CapturedReadyQuizSession _session({
  required CapturedQuizRpc rpc,
  bool Function(String ownerId, int generation)? isCurrent,
}) => CapturedReadyQuizSession(
  ownerId: _owner,
  generation: 7,
  isCurrent: isCurrent ?? (ownerId, generation) => true,
  rpc: rpc,
);

Future<void> _mount(
  WidgetTester tester, {
  CapturedReadyQuizSession? session,
  _TestQuizRepository? repository,
  _TestGrammarRepository? grammarRepository,
  bool includeGrammarProgress = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (session != null)
          capturedReadyQuizSessionProvider.overrideWithValue(session),
        grammarQuizRepositoryProvider.overrideWithValue(
          grammarRepository ??
              _TestGrammarRepository((level) async {
                if (level != 'N5') throw GrammarQuizContentUnavailable(level);
                return _grammarEntries();
              }),
        ),
        if (!includeGrammarProgress)
          grammarQuizProgressProvider.overrideWith((ref, level) async => null),
        vocabularyQuizRepositoryProvider.overrideWithValue(
          repository ??
              _TestQuizRepository((level) async {
                if (level != 'N5') throw QuizContentUnavailable(level);
                return _entries();
              }),
        ),
        vocabularyQuizAttemptJournalProvider.overrideWithValue(
          _MemoryJournal(),
        ),
      ],
      child: const MaterialApp(home: ProgressScreen()),
    ),
  );
}

void main() {
  testWidgets(
    'without a captured session progress does not load personal history',
    (tester) async {
      await _mount(tester);

      expect(find.byKey(const Key('progress-no-session')), findsOneWidget);
      expect(find.byKey(const Key('progress-attempt-count')), findsNothing);
    },
  );

  testWidgets(
    'captured N5 history projects current questions across every batch',
    (tester) async {
      final entries = _entries(12);
      final lastQuestion = const VocabularyQuizBuilder()
          .build(level: 'N5', entries: entries, batchIndex: 1)
          .questions
          .last;
      var rpcCalls = 0;
      final session = _session(
        rpc: (name, parameters) async {
          rpcCalls++;
          expect(name, 'get_vocabulary_quiz_attempt_history');
          expect(parameters.keys.toSet(), {
            'p_level',
            'p_before_completed_at',
            'p_before_event_id',
            'p_limit',
          });
          expect(parameters['p_level'], 'N5');
          expect(parameters.containsKey('user_id'), isFalse);
          expect(parameters.containsKey('owner_id'), isFalse);
          return _historyPage([_historyItem(lastQuestion, correct: false)]);
        },
      );
      await _mount(
        tester,
        session: session,
        repository: _TestQuizRepository((level) async => entries),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(rpcCalls, 1);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-practiced-current')))
            .data,
        '1 / 12',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('progress-attempt-count')))
            .data,
        '1',
      );
      expect(find.text('学生11'), findsOneWidget);
      expect(find.textContaining('1 lỗi'), findsOneWidget);
    },
  );

  testWidgets('N4 content unavailability never triggers an N4 history read', (
    tester,
  ) async {
    final entries = _entries(4);
    var rpcCalls = 0;
    final repository = _TestQuizRepository((level) async {
      if (level == 'N4') throw QuizContentUnavailable(level);
      return entries;
    });
    final session = _session(
      rpc: (name, parameters) async {
        rpcCalls++;
        return _historyPage(const []);
      },
    );
    await _mount(tester, session: session, repository: repository);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(rpcCalls, 1);

    await tester.tap(find.byKey(const Key('progress-level-N4')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(repository.requestedLevels.last, 'N4');
    expect(find.byKey(const Key('progress-n4-unavailable')), findsOneWidget);
    expect(rpcCalls, 1);
  });

  testWidgets('a retryable history failure is redacted and can be retried', (
    tester,
  ) async {
    var rpcCalls = 0;
    final session = _session(
      rpc: (name, parameters) async {
        rpcCalls++;
        if (rpcCalls == 1) throw StateError('private-token-detail');
        return _historyPage(const []);
      },
    );
    await _mount(tester, session: session);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('Không thể kết nối để đồng bộ kết quả kiểm tra.'),
      findsOneWidget,
    );
    expect(find.textContaining('private-token-detail'), findsNothing);

    await tester.tap(find.byKey(const Key('progress-retry')));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(rpcCalls, 2);
    expect(
      find.text('Chưa có lượt quiz được máy chủ xác nhận'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a late response after account change never renders captured history',
    (tester) async {
      final response = Completer<Object?>();
      var current = true;
      final session = _session(
        isCurrent: (ownerId, generation) => current,
        rpc: (name, parameters) => response.future,
      );
      final entries = _entries(12);
      final question = const VocabularyQuizBuilder()
          .build(level: 'N5', entries: entries, batchIndex: 1)
          .questions
          .last;
      await _mount(
        tester,
        session: session,
        repository: _TestQuizRepository((level) async => entries),
      );
      await tester.pump();
      expect(find.byKey(const Key('progress-loading')), findsOneWidget);

      current = false;
      response.complete(_historyPage([_historyItem(question, correct: true)]));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(const Key('progress-no-session')), findsOneWidget);
      expect(find.text('学生11'), findsNothing);
      expect(find.byKey(const Key('progress-attempt-count')), findsNothing);
    },
  );
  testWidgets(
    'weak-point recommendation opens a targeted quiz under the captured session',
    (tester) async {
      final entries = _entries(4);
      final targetQuestion = const VocabularyQuizBuilder()
          .build(level: 'N5', entries: entries)
          .questions
          .first;
      final session = _session(
        rpc: (name, parameters) async {
          expect(name, 'get_vocabulary_quiz_attempt_history');
          return _historyPage([_historyItem(targetQuestion, correct: false)]);
        },
      );
      final router = GoRouter(
        initialLocation: '/progress',
        routes: [
          GoRoute(
            path: '/progress',
            builder: (context, state) => const ProgressScreen(),
          ),
          GoRoute(
            path: '/quiz',
            builder: (context, state) {
              final extra = state.extra;
              return VocabularyQuizScreen(
                target: extra is CapturedVocabularyQuizTarget ? extra : null,
                invalidTarget:
                    extra != null && extra is! CapturedVocabularyQuizTarget,
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            capturedReadyQuizSessionProvider.overrideWithValue(session),
            grammarQuizProgressProvider.overrideWith(
              (ref, level) async => null,
            ),
            vocabularyQuizRepositoryProvider.overrideWithValue(
              _TestQuizRepository((level) async => entries),
            ),
            vocabularyQuizAttemptJournalProvider.overrideWithValue(
              _MemoryJournal(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      final reviewButton = find.byKey(
        Key('progress-review-${targetQuestion.sourceId}'),
      );
      expect(reviewButton, findsOneWidget);
      await tester.ensureVisible(reviewButton);
      await tester.tap(reviewButton);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Ôn lại mục cần ôn'), findsOneWidget);
      expect(find.byKey(const Key('quiz-target-level')), findsOneWidget);
      expect(find.text('学生0'), findsOneWidget);
      expect(find.text('学生1'), findsNothing);
      expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
    },
  );

  testWidgets(
    'weak-point target is rejected when the captured account changes before navigation',
    (tester) async {
      var current = true;
      final entries = _entries(4);
      final targetQuestion = const VocabularyQuizBuilder()
          .build(level: 'N5', entries: entries)
          .questions
          .first;
      final session = _session(
        isCurrent: (ownerId, generation) => current,
        rpc: (name, parameters) async {
          expect(name, 'get_vocabulary_quiz_attempt_history');
          return _historyPage([_historyItem(targetQuestion, correct: false)]);
        },
      );
      final router = GoRouter(
        initialLocation: '/progress',
        routes: [
          GoRoute(
            path: '/progress',
            builder: (context, state) => const ProgressScreen(),
          ),
          GoRoute(
            path: '/quiz',
            builder: (context, state) {
              final extra = state.extra;
              return VocabularyQuizScreen(
                target: extra is CapturedVocabularyQuizTarget ? extra : null,
                invalidTarget:
                    extra != null && extra is! CapturedVocabularyQuizTarget,
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            capturedReadyQuizSessionProvider.overrideWithValue(session),
            vocabularyQuizRepositoryProvider.overrideWithValue(
              _TestQuizRepository((level) async => entries),
            ),
            vocabularyQuizAttemptJournalProvider.overrideWithValue(
              _MemoryJournal(),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      final reviewButton = find.byKey(
        Key('progress-review-${targetQuestion.sourceId}'),
      );
      expect(reviewButton, findsOneWidget);
      await tester.ensureVisible(reviewButton);
      await tester.pumpAndSettle();
      current = false;
      await tester.tap(reviewButton);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('quiz-target-session-changed')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('quiz-question-expression')), findsNothing);
    },
  );

  testWidgets(
    'captured N5 grammar history projects current items and weak points',
    (tester) async {
      final entries = _grammarEntries();
      final question = const GrammarQuizBuilder()
          .build(level: 'N5', entries: entries)
          .questions
          .first;
      final session = _session(
        rpc: (name, parameters) async {
          if (name == 'get_grammar_quiz_attempt_history') {
            expect(parameters['p_level'], 'N5');
            expect(parameters.containsKey('user_id'), isFalse);
            expect(parameters.containsKey('owner_id'), isFalse);
            return _grammarHistoryPage([
              _grammarHistoryItem(question, event: 1, correct: false),
            ]);
          }
          expect(name, 'get_vocabulary_quiz_attempt_history');
          return _historyPage(const []);
        },
      );

      await _mount(
        tester,
        session: session,
        includeGrammarProgress: true,
        grammarRepository: _TestGrammarRepository((level) async => entries),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('progress-grammar-attempt-count')),
            )
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('progress-grammar-current-answer-count')),
            )
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('progress-grammar-needs-review-count')),
            )
            .data,
        '1',
      );
      expect(find.text(question.pattern), findsOneWidget);
      expect(
        find.textContaining(RegExp('Mốc nhớ lại ngữ pháp.*không phải mastery')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('progress-grammar-content-unavailable')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'N4 grammar history totals remain visible without bundled N4 content',
    (tester) async {
      final n4Question = const GrammarQuizBuilder()
          .build(level: 'N5', entries: _grammarEntries())
          .questions
          .first;
      var vocabularyHistoryCalls = 0;
      var grammarHistoryCalls = 0;
      final session = _session(
        rpc: (name, parameters) async {
          if (name == 'get_vocabulary_quiz_attempt_history') {
            vocabularyHistoryCalls++;
            return _historyPage(const []);
          }
          expect(name, 'get_grammar_quiz_attempt_history');
          grammarHistoryCalls++;
          expect(parameters['p_level'], 'N4');
          return _grammarHistoryPage([
            _grammarHistoryItem(
              n4Question,
              event: 1,
              correct: true,
              level: 'N4',
            ),
          ], level: 'N4');
        },
      );

      await _mount(
        tester,
        session: session,
        includeGrammarProgress: true,
        repository: _TestQuizRepository((level) async {
          if (level == 'N4') throw QuizContentUnavailable(level);
          return _entries();
        }),
        grammarRepository: _TestGrammarRepository((level) async {
          if (level == 'N4') throw GrammarQuizContentUnavailable(level);
          return _grammarEntries();
        }),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('progress-level-N4')));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('progress-n4-unavailable')), findsOneWidget);
      expect(
        find.byKey(const Key('progress-grammar-content-unavailable')),
        findsOneWidget,
      );
      expect(vocabularyHistoryCalls, 1);
      expect(grammarHistoryCalls, 2);
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('progress-grammar-server-answer-count')),
            )
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('progress-grammar-server-correct-count')),
            )
            .data,
        '1',
      );
      expect(find.text(n4Question.pattern), findsNothing);
    },
  );

  testWidgets(
    'grammar history errors are redacted and retry reloads the captured read',
    (tester) async {
      final entries = _grammarEntries();
      var grammarCalls = 0;
      final session = _session(
        rpc: (name, parameters) async {
          if (name == 'get_grammar_quiz_attempt_history') {
            grammarCalls++;
            if (grammarCalls == 1) {
              throw StateError('refresh_token=private-grammar-secret');
            }
            return _grammarHistoryPage(const []);
          }
          return _historyPage(const []);
        },
      );

      await _mount(
        tester,
        session: session,
        includeGrammarProgress: true,
        grammarRepository: _TestGrammarRepository((level) async => entries),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('progress-grammar-load-error')),
        findsOneWidget,
      );
      expect(find.textContaining('private-grammar-secret'), findsNothing);
      final retry = find.byKey(const Key('progress-grammar-retry'));
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pump();
      await tester.pumpAndSettle();

      expect(grammarCalls, 2);
      expect(find.byKey(const Key('progress-grammar-empty')), findsOneWidget);
    },
  );

  testWidgets(
    'late grammar history response after account change is never rendered',
    (tester) async {
      final response = Completer<Object?>();
      final started = Completer<void>();
      var current = true;
      final entries = _grammarEntries();
      final question = const GrammarQuizBuilder()
          .build(level: 'N5', entries: entries)
          .questions
          .first;
      final session = _session(
        isCurrent: (ownerId, generation) => current,
        rpc: (name, parameters) {
          if (name == 'get_grammar_quiz_attempt_history') {
            if (!started.isCompleted) started.complete();
            return response.future;
          }
          return Future.value(_historyPage(const []));
        },
      );

      await _mount(
        tester,
        session: session,
        includeGrammarProgress: true,
        grammarRepository: _TestGrammarRepository((level) async => entries),
      );
      await tester.pump();
      await started.future;
      current = false;
      response.complete(
        _grammarHistoryPage([
          _grammarHistoryItem(question, event: 1, correct: true),
        ]),
      );
      await tester.pump();
      await tester.pump();

      expect(
        find.byKey(const Key('progress-grammar-attempt-count')),
        findsNothing,
      );
      expect(find.byKey(const Key('progress-no-session')), findsOneWidget);
      expect(find.text(question.pattern), findsNothing);
    },
  );
}
