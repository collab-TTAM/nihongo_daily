import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/grammar_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/application/vocabulary_quiz_provider.dart'
    show
        capturedReadyQuizSessionProvider,
        vocabularyQuizAttemptClockProvider,
        vocabularyQuizAttemptIdGeneratorProvider;
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_journal.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession;
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';
import 'package:nihongo_daily/features/quiz/presentation/grammar_quiz_screen.dart';
import 'package:nihongo_daily/features/settings/application/preview_preferences.dart';

const _ids = [
  '919dfd9c-6a4c-543c-b48a-6056585c3d73',
  'b370afd6-bf38-5d57-824a-6a61a2683c1b',
  'e6012900-b5a3-5ac5-a4a3-203ba63dd6ab',
  'f4c053ef-0248-58c7-8465-f41abd76b379',
  'a9104c3d-474e-5882-8e63-4a5c3b7559be',
];

const _patterns = [
  'N1 は N2 です',
  'N1 は N2 ではありません',
  'N1 は N2 ですか',
  'N1 の N2',
  'N を Vます',
];

const _meanings = [
  'N1 là N2',
  'N1 không phải là N2',
  'N1 có phải là N2 không?',
  'N2 của N1',
  'làm hành động V với N',
];

GrammarQuizEntry _entry(
  int index, {
  String? id,
  String? pattern,
  String? meaning,
  bool isActive = true,
}) {
  return GrammarQuizEntry(
    id: id ?? _ids[index],
    jlptLevel: 'N5',
    contentVersion: 1,
    title: 'Mẫu câu $index',
    pattern: pattern ?? _patterns[index],
    meaningVi: meaning ?? _meanings[index],
    explanationVi: 'Giải thích gốc $index',
    usageNotesVi: ['Lưu ý $index'],
    commonMistakes: ['Lỗi thường gặp $index'],
    examples: [
      GrammarQuizExample(
        sentenceJa: '例文$index。',
        readingJa: 'れいぶん$index',
        translationVi: 'Ví dụ $index',
      ),
    ],
    isActive: isActive,
  );
}

List<GrammarQuizEntry> _entries() => [
  for (var index = 0; index < _ids.length; index++) _entry(index),
];

final class _MemoryGrammarQuizRepository implements GrammarQuizRepository {
  _MemoryGrammarQuizRepository(this.loader);

  final Future<List<GrammarQuizEntry>> Function(String level) loader;
  final requestedLevels = <String>[];

  @override
  Future<List<GrammarQuizEntry>> load(String level) {
    requestedLevels.add(level);
    return loader(level);
  }
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _MemoryGrammarQuizRepository repository, {
  PreviewLevel level = PreviewLevel.n5,
  Size size = const Size(800, 900),
  CapturedReadyQuizSession? capturedSession,
  GrammarQuizAttemptRepository? attemptRepository,
  String Function()? eventIdGenerator,
  DateTime Function()? clock,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [
      grammarQuizRepositoryProvider.overrideWithValue(repository),
      if (capturedSession != null)
        capturedReadyQuizSessionProvider.overrideWithValue(capturedSession),
      if (attemptRepository != null)
        grammarQuizAttemptRepositoryProvider.overrideWithValue(
          attemptRepository,
        ),
      if (eventIdGenerator != null)
        vocabularyQuizAttemptIdGeneratorProvider.overrideWithValue(
          eventIdGenerator,
        ),
      if (clock != null)
        vocabularyQuizAttemptClockProvider.overrideWithValue(clock),
    ],
  );
  container.read(previewLevelProvider.notifier).state = level;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await attemptRepository?.close();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: GrammarQuizScreen())),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _owner = '11111111-1111-4111-8111-111111111111';

final class _MemoryGrammarQuizAttemptJournal
    implements GrammarQuizAttemptJournal {
  final Map<String, Map<String, GrammarQuizAttempt>> _records = {};
  bool failEnqueue = false;
  bool failAcknowledge = false;
  bool closed = false;

  void seed(String ownerId, GrammarQuizAttempt attempt) {
    final ownerRecords = _records[ownerId] ?? <String, GrammarQuizAttempt>{};
    _records[ownerId] = ownerRecords;
    ownerRecords[attempt.eventId] = GrammarQuizAttempt.fromJson(
      attempt.toJson(),
    );
  }

  List<GrammarQuizAttempt> pendingFor(String ownerId) {
    final records = _records[ownerId];
    return List.unmodifiable(
      records == null ? <GrammarQuizAttempt>[] : records.values,
    );
  }

  @override
  Future<void> enqueue(String ownerId, GrammarQuizAttempt attempt) async {
    if (closed || failEnqueue) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    final records = _records.putIfAbsent(ownerId, () => {});
    final existing = records[attempt.eventId];
    if (existing != null &&
        jsonEncode(existing.toJson()) != jsonEncode(attempt.toJson())) {
      throw const GrammarQuizJournalFailure(GrammarQuizJournalError.conflict);
    }
    records[attempt.eventId] = GrammarQuizAttempt.fromJson(attempt.toJson());
  }

  @override
  Future<List<GrammarQuizAttempt>> loadPending(String ownerId) async {
    if (closed) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    final attempts = pendingFor(ownerId).toList()
      ..sort((left, right) {
        final time = left.completedAt.compareTo(right.completedAt);
        return time == 0 ? left.eventId.compareTo(right.eventId) : time;
      });
    return List.unmodifiable(attempts);
  }

  @override
  Future<void> acknowledge(String ownerId, String eventId) async {
    if (closed || failAcknowledge) {
      throw const GrammarQuizJournalFailure(
        GrammarQuizJournalError.unavailable,
      );
    }
    _records[ownerId]?.remove(eventId);
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

final class _SessionHarness {
  _SessionHarness(this.onRpc);

  final Future<Object?> Function(String, Map<String, Object?>) onRpc;
  final requests = <Map<String, Object?>>[];
  bool current = true;

  late final CapturedReadyQuizSession session = CapturedReadyQuizSession(
    ownerId: _owner,
    generation: 7,
    isCurrent: (ownerId, generation) =>
        current && ownerId == _owner && generation == 7,
    rpc: (name, parameters) async {
      requests.add(Map<String, Object?>.from(parameters));
      return onRpc(name, parameters);
    },
  );
}

Map<String, Object?> _grammarReceipt(Map<String, Object?> parameters) {
  final request = parameters['p_request']! as Map<String, Object?>;
  final answers = request['answers']! as List<Object?>;
  return {
    'format_version': 'nd-grammar-quiz-attempt-result-1',
    'event_id': request['event_id'],
    'level': request['level'],
    'completed_at': request['completed_at'],
    'answer_count': answers.length,
    'correct_count': answers.length,
  };
}

GrammarQuizAttempt _completedAttempt() {
  final round = const GrammarQuizBuilder().build(
    level: 'N5',
    entries: _entries(),
  );
  var session = GrammarQuizSession(round);
  for (final question in round.questions) {
    session = session.answer(
      questionId: question.questionId,
      optionId: question.correctOptionId,
    );
    session = session.next(question.questionId);
  }
  return GrammarQuizAttempt.fromSession(
    eventId: '33333333-3333-4333-8333-333333333301',
    completedAt: DateTime.utc(2026, 12, 2, 8),
    session: session,
  );
}

Future<void> _completeRound(
  WidgetTester tester, {
  bool settleFinal = true,
}) async {
  final round = const GrammarQuizBuilder().build(
    level: 'N5',
    entries: _entries(),
  );
  for (var index = 0; index < round.questions.length; index++) {
    final question = round.questions[index];
    await _tapVisible(
      tester,
      find.byKey(Key('grammar-option-' + question.correctOptionId)),
    );
    final next = find.byKey(const Key('grammar-next'));
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    if (index == round.questions.length - 1 && !settleFinal) {
      await tester.pump();
    } else {
      await tester.pumpAndSettle();
    }
  }
}

void main() {
  group('GrammarQuizBuilder', () {
    test('preserves source order and uses only original patterns', () {
      final round = const GrammarQuizBuilder().build(
        level: 'N5',
        entries: _entries(),
      );

      expect(round.status, GrammarQuizBuildStatus.ready);
      expect(round.questions, hasLength(_ids.length));
      for (var index = 0; index < round.questions.length; index++) {
        final question = round.questions[index];
        expect(question.sourceId, _ids[index]);
        expect(question.options, hasLength(4));
        expect(
          question.options.map((option) => option.label).toSet(),
          hasLength(4),
        );
        expect(question.correctOptionIndex, index % 4);
        expect(
          question.options[question.correctOptionIndex].id,
          question.correctOptionId,
        );
        expect(
          question.options.every((option) => _ids.contains(option.id)),
          isTrue,
        );
      }
    });

    test('grammar quiz rejects duplicate active patterns and meanings', () {
      final duplicatePattern = _entries();
      duplicatePattern[1] = _entry(1, pattern: _patterns.first);
      expect(
        () => const GrammarQuizBuilder().build(
          level: 'N5',
          entries: duplicatePattern,
        ),
        throwsFormatException,
      );

      final duplicateMeaning = _entries();
      duplicateMeaning[1] = _entry(1, meaning: _meanings.first);
      expect(
        () => const GrammarQuizBuilder().build(
          level: 'N5',
          entries: duplicateMeaning,
        ),
        throwsFormatException,
      );
    });

    test('does not invent distractors when fewer than four patterns exist', () {
      final round = const GrammarQuizBuilder().build(
        level: 'N5',
        entries: _entries().take(3).toList(),
      );
      expect(round.status, GrammarQuizBuildStatus.insufficientContent);
      expect(round.questions, isEmpty);
    });

    test('inactive entries do not become prompts or distractors', () {
      final entries = _entries();
      entries[4] = _entry(4, isActive: false);
      final round = const GrammarQuizBuilder().build(
        level: 'N5',
        entries: entries,
      );
      expect(round.status, GrammarQuizBuildStatus.ready);
      expect(round.eligibleCount, 4);
      expect(
        round.questions
            .expand((question) => question.options)
            .any((option) => option.id == _ids[4]),
        isFalse,
      );
    });

    test(
      'grammar quiz session accepts one answer and advances only after it',
      () {
        final round = const GrammarQuizBuilder().build(
          level: 'N5',
          entries: _entries().take(4).toList(),
        );
        final session = GrammarQuizSession(round);
        final question = round.questions.first;
        final wrong = question.options.firstWhere(
          (option) => option.id != question.correctOptionId,
        );

        expect(identical(session.next(question.questionId), session), isTrue);
        final answered = session.answer(
          questionId: question.questionId,
          optionId: wrong.id,
        );
        expect(answered.answers, hasLength(1));
        expect(answered.correctCount, 0);
        expect(
          identical(
            answered.answer(
              questionId: question.questionId,
              optionId: question.correctOptionId,
            ),
            answered,
          ),
          isTrue,
        );
        expect(answered.next(question.questionId).currentIndex, 1);
        expect(identical(answered.next('stale-question'), answered), isTrue);
      },
    );
  });

  group('BundledGrammarQuizRepository', () {
    test('bundled N5 grammar asset matches the canonical export', () async {
      final asset = await rootBundle.loadString(
        'assets/curriculum/n5/grammar.json',
      );
      final canonical = await File('../../data/n5/grammar.json').readAsString();
      expect(asset, canonical);
      expect(
        decodeGrammarQuizEntries(asset, expectedLevel: 'N5'),
        hasLength(10),
      );
    });

    test('strict decoder rejects unknown fields', () async {
      final asset = await rootBundle.loadString(
        'assets/curriculum/n5/grammar.json',
      );
      final decoded = jsonDecode(asset) as List<dynamic>;
      (decoded.first as Map<String, dynamic>)['client_score'] = 100;
      expect(
        () =>
            decodeGrammarQuizEntries(jsonEncode(decoded), expectedLevel: 'N5'),
        throwsFormatException,
      );
    });

    test('N4 is unavailable without attempting an N5 fallback', () async {
      var reads = 0;
      final repository = BundledGrammarQuizRepository(
        read: (_) async {
          reads++;
          return '[]';
        },
      );
      await expectLater(
        repository.load('N4'),
        throwsA(isA<GrammarQuizContentUnavailable>()),
      );
      expect(reads, 0);
    });
  });

  group('GrammarQuizScreen', () {
    testWidgets('shows source explanation and examples after an answer', (
      tester,
    ) async {
      final repository = _MemoryGrammarQuizRepository((_) async => _entries());
      await _mount(tester, repository);

      expect(
        find.text('Chọn mẫu câu phù hợp với nghĩa tiếng Việt:'),
        findsOneWidget,
      );
      expect(find.text(_meanings.first), findsOneWidget);
      await _tapVisible(tester, find.byKey(Key('grammar-option-${_ids[1]}')));

      expect(find.text('Chưa chính xác.'), findsOneWidget);
      expect(find.text('Mẫu câu: ${_patterns.first}'), findsOneWidget);
      expect(find.text('Giải thích: Giải thích gốc 0'), findsOneWidget);
      expect(find.text('例文0。'), findsOneWidget);
      expect(
        find.textContaining('Kết quả chỉ được xác nhận đã lưu'),
        findsOneWidget,
      );
    });

    testWidgets('N4 stays explicitly unavailable', (tester) async {
      final repository = _MemoryGrammarQuizRepository((level) async {
        if (level == 'N4') throw GrammarQuizContentUnavailable(level);
        return _entries();
      });
      await _mount(tester, repository, level: PreviewLevel.n4);

      expect(find.byKey(const Key('grammar-n4-unavailable')), findsOneWidget);
      expect(repository.requestedLevels, ['N4']);
    });

    testWidgets('manual retry recovers a transient load failure', (
      tester,
    ) async {
      var calls = 0;
      final repository = _MemoryGrammarQuizRepository((_) async {
        calls++;
        if (calls == 1) throw StateError('private detail');
        return _entries();
      });
      await _mount(tester, repository);

      expect(find.text('Không tải được mẫu câu'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('grammar-retry')));
      expect(find.text(_meanings.first), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets(
      'completed round stays local when no captured session is injected',
      (tester) async {
        final repository = _MemoryGrammarQuizRepository(
          (_) async => _entries().take(4).toList(),
        );
        await _mount(tester, repository);

        for (var index = 0; index < 4; index++) {
          final question = const GrammarQuizBuilder()
              .build(level: 'N5', entries: _entries().take(4).toList())
              .questions[index];
          await _tapVisible(
            tester,
            find.byKey(Key('grammar-option-${question.correctOptionId}')),
          );
          await _tapVisible(tester, find.byKey(const Key('grammar-next')));
        }

        expect(find.text('Hoàn thành lượt luyện'), findsOneWidget);
        expect(find.text('Điểm tạm thời: 4 / 4'), findsOneWidget);
        expect(
          find.textContaining('Chưa có phiên đăng nhập sẵn sàng.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('grammar-saved-receipt')), findsNothing);
        await _tapVisible(tester, find.byKey(const Key('grammar-restart')));
        expect(find.text(_meanings.first), findsOneWidget);
      },
    );

    testWidgets(
      'completed grammar round submits only with a captured session',
      (tester) async {
        final journal = _MemoryGrammarQuizAttemptJournal();
        final harness = _SessionHarness(
          (_, parameters) async => _grammarReceipt(parameters),
        );
        final repository = CapturedGrammarQuizAttemptRepository(
          captureSession: () => harness.session,
          journal: journal,
        );
        await _mount(
          tester,
          _MemoryGrammarQuizRepository((_) async => _entries()),
          capturedSession: harness.session,
          attemptRepository: repository,
          eventIdGenerator: () => '33333333-3333-4333-8333-333333333302',
          clock: () => DateTime.utc(2026, 12, 2, 8),
        );

        await _completeRound(tester);

        expect(find.byKey(const Key('grammar-saved-receipt')), findsOneWidget);
        expect(harness.requests, hasLength(1));
        expect(
          (harness.requests.single['p_request']! as Map)['event_id'],
          '33333333-3333-4333-8333-333333333302',
        );
        expect(journal.pendingFor(_owner), isEmpty);
      },
    );

    testWidgets('retry preserves the exact immutable grammar attempt', (
      tester,
    ) async {
      final journal = _MemoryGrammarQuizAttemptJournal();
      var calls = 0;
      final harness = _SessionHarness((_, parameters) async {
        calls++;
        if (calls == 1) throw StateError('private transport detail');
        return _grammarReceipt(parameters);
      });
      final repository = CapturedGrammarQuizAttemptRepository(
        captureSession: () => harness.session,
        journal: journal,
      );
      await _mount(
        tester,
        _MemoryGrammarQuizRepository((_) async => _entries()),
        capturedSession: harness.session,
        attemptRepository: repository,
        eventIdGenerator: () => '33333333-3333-4333-8333-333333333303',
        clock: () => DateTime.utc(2026, 12, 2, 8),
      );

      await _completeRound(tester);

      expect(find.byKey(const Key('grammar-save-retry')), findsOneWidget);
      expect(find.text('private transport detail'), findsNothing);
      final originalRequest = jsonEncode(harness.requests.single);
      await _tapVisible(tester, find.byKey(const Key('grammar-save-retry')));

      expect(find.byKey(const Key('grammar-saved-receipt')), findsOneWidget);
      expect(harness.requests, hasLength(2));
      expect(jsonEncode(harness.requests[1]), originalRequest);
      expect(journal.pendingFor(_owner), isEmpty);
    });

    testWidgets(
      'pending grammar attempts survive remount and retry the original event',
      (tester) async {
        final journal = _MemoryGrammarQuizAttemptJournal();
        final attempt = _completedAttempt();
        journal.seed(_owner, attempt);
        final harness = _SessionHarness(
          (_, parameters) async => _grammarReceipt(parameters),
        );
        final repository = CapturedGrammarQuizAttemptRepository(
          captureSession: () => harness.session,
          journal: journal,
        );
        await _mount(
          tester,
          _MemoryGrammarQuizRepository((_) async => _entries()),
          capturedSession: harness.session,
          attemptRepository: repository,
        );

        expect(
          find.byKey(const Key('pending-grammar-quiz-count')),
          findsOneWidget,
        );
        await _tapVisible(
          tester,
          find.byKey(Key('pending-grammar-quiz-retry-' + attempt.eventId)),
        );

        expect(
          find.byKey(const Key('pending-grammar-quiz-success')),
          findsOneWidget,
        );
        expect(harness.requests, hasLength(1));
        expect(
          (harness.requests.single['p_request']! as Map)['event_id'],
          attempt.eventId,
        );
        expect(journal.pendingFor(_owner), isEmpty);
      },
    );

    testWidgets(
      'late grammar receipt after session change is not shown as saved',
      (tester) async {
        final journal = _MemoryGrammarQuizAttemptJournal();
        final response = Completer<Object?>();
        final harness = _SessionHarness((_, __) => response.future);
        final repository = CapturedGrammarQuizAttemptRepository(
          captureSession: () => harness.session,
          journal: journal,
        );
        await _mount(
          tester,
          _MemoryGrammarQuizRepository((_) async => _entries()),
          capturedSession: harness.session,
          attemptRepository: repository,
          eventIdGenerator: () => '33333333-3333-4333-8333-333333333304',
          clock: () => DateTime.utc(2026, 12, 2, 8),
        );

        await _completeRound(tester, settleFinal: false);
        await tester.pump();
        expect(harness.requests, hasLength(1));
        expect(find.byKey(const Key('grammar-save-progress')), findsOneWidget);
        harness.current = false;
        response.complete(_grammarReceipt(harness.requests.single));
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byKey(const Key('grammar-saved-receipt')), findsNothing);
      },
    );

    testWidgets('fits a narrow 320px viewport', (tester) async {
      final repository = _MemoryGrammarQuizRepository((_) async => _entries());
      await _mount(tester, repository, size: const Size(320, 900));
      expect(find.text(_meanings.first), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('GrammarQuizAttempt', () {
    GrammarQuizSession completedSession() {
      final round = const GrammarQuizBuilder().build(
        level: 'N5',
        entries: _entries(),
      );
      var session = GrammarQuizSession(round);
      for (final question in round.questions) {
        session = session.answer(
          questionId: question.questionId,
          optionId: question.correctOptionId,
        );
        session = session.next(question.questionId);
      }
      return session;
    }

    test('captures a complete immutable owner-free snapshot', () {
      final attempt = GrammarQuizAttempt.fromSession(
        eventId: '123e4567-e89b-42d3-a456-426614174000',
        completedAt: DateTime.utc(2026, 12, 2, 3, 0, 0, 123, 456),
        session: completedSession(),
      );
      final payload = attempt.toJson();
      expect(payload['format_version'], 'nd-grammar-quiz-attempt-1');
      expect(payload.containsKey('owner_id'), isFalse);
      expect(payload.containsKey('score'), isFalse);
      expect(payload.containsKey('is_correct'), isFalse);
      expect(attempt.answers, hasLength(5));
      expect(attempt.answers.first.choiceVersions, [1, 1, 1, 1]);
      expect(GrammarQuizAttempt.fromJson(payload).toJson(), payload);
      expect(
        () => attempt.answers.add(attempt.answers.first),
        throwsUnsupportedError,
      );
      expect(
        () => attempt.answers.first.choiceIds.add(_ids.first),
        throwsUnsupportedError,
      );
      expect(
        () => attempt.answers.first.choiceVersions.add(2),
        throwsUnsupportedError,
      );
    });

    test('rejects incomplete rounds and altered snapshot fields', () {
      final round = const GrammarQuizBuilder().build(
        level: 'N5',
        entries: _entries(),
      );
      var incomplete = GrammarQuizSession(round);
      final first = round.questions.first;
      incomplete = incomplete.answer(
        questionId: first.questionId,
        optionId: first.correctOptionId,
      );
      expect(
        () => GrammarQuizAttempt.fromSession(
          eventId: '123e4567-e89b-42d3-a456-426614174000',
          completedAt: DateTime.utc(2026, 12, 2),
          session: incomplete,
        ),
        throwsFormatException,
      );

      final attempt = GrammarQuizAttempt.fromSession(
        eventId: '123e4567-e89b-42d3-a456-426614174000',
        completedAt: DateTime.utc(2026, 12, 2),
        session: completedSession(),
      );
      final extra = Map<String, Object>.of(attempt.toJson())..['score'] = 100;
      expect(() => GrammarQuizAttempt.fromJson(extra), throwsFormatException);

      final duplicateChoice =
          jsonDecode(jsonEncode(attempt.toJson())) as Map<String, dynamic>;
      final firstAnswer =
          (duplicateChoice['answers'] as List<dynamic>).first
              as Map<String, dynamic>;
      final choices = firstAnswer['choice_ids'] as List<dynamic>;
      choices[3] = choices[0];
      expect(
        () => GrammarQuizAttempt.fromJson(duplicateChoice),
        throwsFormatException,
      );

      final staleVersion =
          jsonDecode(jsonEncode(attempt.toJson())) as Map<String, dynamic>;
      final staleAnswer =
          (staleVersion['answers'] as List<dynamic>).first
              as Map<String, dynamic>;
      (staleAnswer['choice_versions'] as List<dynamic>)[0] = 2;
      expect(
        () => GrammarQuizAttempt.fromJson(staleVersion),
        throwsFormatException,
      );
    });

    test('requires canonical UTC and a selected original option', () {
      final payload =
          jsonDecode(
                jsonEncode(
                  GrammarQuizAttempt.fromSession(
                    eventId: '123e4567-e89b-42d3-a456-426614174000',
                    completedAt: DateTime.utc(2026, 12, 2),
                    session: completedSession(),
                  ).toJson(),
                ),
              )
              as Map<String, dynamic>;
      payload['completed_at'] = '2026-12-02T03:00:00+00:00';
      expect(() => GrammarQuizAttempt.fromJson(payload), throwsFormatException);

      final invalidSelection =
          jsonDecode(
                jsonEncode(
                  GrammarQuizAttempt.fromSession(
                    eventId: '123e4567-e89b-42d3-a456-426614174000',
                    completedAt: DateTime.utc(2026, 12, 2),
                    session: completedSession(),
                  ).toJson(),
                ),
              )
              as Map<String, dynamic>;
      final answer =
          (invalidSelection['answers'] as List<dynamic>).first
              as Map<String, dynamic>;
      answer['selected_option_id'] = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
      expect(
        () => GrammarQuizAttempt.fromJson(invalidSelection),
        throwsFormatException,
      );
    });
  });
}

