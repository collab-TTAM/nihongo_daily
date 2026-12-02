import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/grammar_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_attempt_repository.dart';
import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart'
    show CapturedReadyQuizSession, CapturedQuizRpc;
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';

const _owner = '11111111-1111-4111-8111-111111111111';
const _ids = [
  '22222222-2222-4222-8222-222222222201',
  '22222222-2222-4222-8222-222222222202',
  '22222222-2222-4222-8222-222222222203',
  '22222222-2222-4222-8222-222222222204',
];

GrammarQuizRound _round() => const GrammarQuizBuilder().build(
  level: 'N5',
  entries: [
    GrammarQuizEntry(
      id: _ids[0],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 1',
      pattern: 'N1 は N2 です',
      meaningVi: 'N1 là N2',
      explanationVi: 'Giải thích 1',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[1],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 2',
      pattern: 'N1 は N2 ではありません',
      meaningVi: 'N1 không phải N2',
      explanationVi: 'Giải thích 2',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[2],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 3',
      pattern: 'N1 は N2 ですか',
      meaningVi: 'N1 có phải N2 không',
      explanationVi: 'Giải thích 3',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
    GrammarQuizEntry(
      id: _ids[3],
      jlptLevel: 'N5',
      contentVersion: 1,
      title: 'Mẫu câu 4',
      pattern: 'N1 の N2',
      meaningVi: 'N2 của N1',
      explanationVi: 'Giải thích 4',
      usageNotesVi: [],
      commonMistakes: [],
      examples: [],
      isActive: true,
    ),
  ],
);

GrammarQuizAttempt _attempt() {
  final round = _round();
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
    completedAt: DateTime.utc(2026, 12, 2, 5),
    session: session,
  );
}

CapturedReadyQuizSession _captured({
  required CapturedQuizRpc rpc,
  bool Function(String ownerId, int generation)? isCurrent,
  int generation = 7,
}) => CapturedReadyQuizSession(
  ownerId: _owner,
  generation: generation,
  isCurrent: isCurrent ?? (ownerId, capturedGeneration) => true,
  rpc: rpc,
);

Map<String, Object?> _receipt(GrammarQuizAttempt attempt) => {
  'format_version': 'nd-grammar-quiz-attempt-result-1',
  'event_id': attempt.eventId,
  'level': attempt.level,
  'completed_at': attempt.toJson()['completed_at'],
  'answer_count': attempt.answers.length,
  'correct_count': attempt.answers.length,
};

void main() {
  test('submit uses the captured RPC and sends no client owner ID', () async {
    final attempt = _attempt();
    final calls = <({String name, Map<String, Object?> parameters})>[];
    final repository = CapturedGrammarQuizAttemptRepository(
      captureSession: () => _captured(
        rpc: (name, parameters) async {
          calls.add((name: name, parameters: parameters));
          return _receipt(attempt);
        },
      ),
    );

    final saved = await repository.submit(attempt);

    expect(calls, hasLength(1));
    expect(calls.single.name, 'submit_grammar_quiz_attempt');
    expect(calls.single.parameters.keys.toSet(), {'p_request'});
    final request = calls.single.parameters['p_request']! as Map;
    expect(request, attempt.toJson());
    expect(request.containsKey('user_id'), isFalse);
    expect(request.containsKey('owner_id'), isFalse);
    expect(saved.ownerId, _owner);
    expect(saved.generation, 7);
    expect(saved.receipt.answerCount, attempt.answers.length);
    expect(saved.receipt.correctCount, attempt.answers.length);
    expect(saved.isCurrent, isTrue);
  });

  test('a stale captured session is rejected before RPC dispatch', () async {
    var calls = 0;
    final repository = CapturedGrammarQuizAttemptRepository(
      captureSession: () => _captured(
        isCurrent: (_, __) => false,
        rpc: (_, __) async {
          calls++;
          return _receipt(_attempt());
        },
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(isA<GrammarQuizAttemptSessionUnavailable>()),
    );
    expect(calls, 0);
  });

  test('a late receipt after account replacement is discarded', () async {
    final attempt = _attempt();
    final response = Completer<Object?>();
    var current = true;
    final repository = CapturedGrammarQuizAttemptRepository(
      captureSession: () => _captured(
        isCurrent: (_, __) => current,
        rpc: (_, __) => response.future,
      ),
    );

    final pending = repository.submit(attempt);
    await Future<void>.delayed(Duration.zero);
    current = false;
    response.complete(_receipt(attempt));

    await expectLater(
      pending,
      throwsA(isA<GrammarQuizAttemptSessionChanged>()),
    );
  });

  test('server receipt must match the immutable attempt exactly', () async {
    final attempt = _attempt();
    final repository = CapturedGrammarQuizAttemptRepository(
      captureSession: () => _captured(
        rpc: (_, __) async => {
          ..._receipt(attempt),
          'correct_count': attempt.answers.length + 1,
        },
      ),
    );

    await expectLater(
      repository.submit(attempt),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'server errors map to fixed messages without echoing raw details',
    () async {
      final repository = CapturedGrammarQuizAttemptRepository(
        captureSession: () => _captured(
          rpc: (_, __) async => {
            'code': 'SYNC_CONFLICT',
            'message_vi': 'refresh_token=must-not-escape',
            'retryable': false,
          },
        ),
      );

      await expectLater(
        repository.submit(_attempt()),
        throwsA(
          isA<GrammarQuizAttemptRepositoryFailure>()
              .having((error) => error.code, 'code', 'SYNC_CONFLICT')
              .having(
                (error) => error.messageVi,
                'messageVi',
                'Lượt luyện ngữ pháp đã được gửi với dữ liệu khác.',
              )
              .having(
                (error) => error.toString().contains('refresh_token'),
                'redacted',
                isFalse,
              ),
        ),
      );
    },
  );

  test('transport exceptions are redacted and retryable', () async {
    final repository = CapturedGrammarQuizAttemptRepository(
      captureSession: () => _captured(
        rpc: (_, __) async => throw StateError('refresh_token=private-value'),
      ),
    );

    await expectLater(
      repository.submit(_attempt()),
      throwsA(
        isA<GrammarQuizAttemptRepositoryFailure>()
            .having((error) => error.code, 'code', 'NETWORK_UNAVAILABLE')
            .having((error) => error.retryable, 'retryable', isTrue)
            .having(
              (error) => error.toString().contains('private-value'),
              'redacted',
              isFalse,
            ),
      ),
    );
  });

  test('the default grammar attempt repository remains unavailable', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(grammarQuizAttemptRepositoryProvider), isNull);
  });
}
