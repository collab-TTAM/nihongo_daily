import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_history_repository.dart';
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz.dart';
import 'package:nihongo_daily/features/quiz/domain/grammar_quiz_progress.dart';

String _uuid(String prefix, int value) =>
    '$prefix-0000-4000-8000-' + value.toString().padLeft(12, '0');

GrammarQuizQuestion _question({int version = 1}) {
  final itemId = _uuid('20000000', 1);
  final choices = [
    itemId,
    _uuid('30000000', 1),
    _uuid('30000000', 2),
    _uuid('30000000', 3),
  ];
  return GrammarQuizQuestion(
    questionId: 'N5:$itemId:v$version',
    sourceId: itemId,
    contentVersion: version,
    title: 'Mẫu ngữ pháp',
    pattern: '～です',
    meaningVi: 'là',
    explanationVi: 'Giải thích',
    usageNotesVi: const [],
    commonMistakes: const [],
    examples: const [],
    options: [
      for (var index = 0; index < choices.length; index++)
        GrammarQuizOption(
          id: choices[index],
          label: 'Lựa chọn $index',
          contentVersion: index == 0 ? version : 1,
        ),
    ],
    correctOptionId: itemId,
    correctOptionIndex: 0,
  );
}

GrammarQuizHistoryRecord _record({
  required GrammarQuizQuestion question,
  required int event,
  required DateTime completedAt,
  bool correct = true,
  int? contentVersion,
  List<String>? choiceIds,
}) {
  final ids = choiceIds ?? question.options.map((option) => option.id).toList();
  final version = contentVersion ?? question.contentVersion;
  final versions = [
    for (final id in ids)
      id == question.correctOptionId
          ? version
          : question.options
                .firstWhere((option) => option.id == id)
                .contentVersion,
  ];
  final selected = correct
      ? question.correctOptionId
      : ids.firstWhere((id) => id != question.correctOptionId);
  return GrammarQuizHistoryRecord(
    eventId: _uuid('10000000', event),
    level: 'N5',
    completedAt: completedAt.toUtc(),
    completedAtWire: completedAt.toUtc().toIso8601String(),
    answerCount: 1,
    correctCount: correct ? 1 : 0,
    answers: [
      GrammarQuizHistoryAnswer(
        itemId: question.sourceId,
        contentVersion: version,
        choiceIds: ids,
        choiceVersions: versions,
        selectedOptionId: selected,
        correctOptionId: question.correctOptionId,
        isCorrect: correct,
      ),
    ],
  );
}

void main() {
  test('current grammar answers produce transparent recall evidence', () {
    final question = _question();
    final history = [
      _record(
        question: question,
        event: 1,
        completedAt: DateTime.utc(2026, 1, 1),
      ),
      _record(
        question: question,
        event: 2,
        completedAt: DateTime.utc(2026, 1, 2),
      ),
      _record(
        question: question,
        event: 3,
        completedAt: DateTime.utc(2026, 1, 3),
      ),
    ];

    final progress = deriveGrammarQuizProgress(
      level: 'N5',
      currentQuestions: [question],
      history: history.reversed,
    );

    expect(progress.attemptCount, 3);
    expect(progress.serverAnswerCount, 3);
    expect(progress.serverCorrectCount, 3);
    expect(progress.currentAnswerCount, 3);
    expect(progress.currentCorrectCount, 3);
    expect(progress.practicedCurrentItemCount, 1);
    expect(progress.unpracticedCurrentItemCount, 0);
    expect(progress.recallMilestoneCurrentItemCount, 1);
    expect(progress.needsReview, isEmpty);
  });

  test('a later wrong answer resets recall and marks the current item', () {
    final question = _question();
    final progress = deriveGrammarQuizProgress(
      level: 'N5',
      currentQuestions: [question],
      history: [
        _record(
          question: question,
          event: 1,
          completedAt: DateTime.utc(2026, 1, 1),
        ),
        _record(
          question: question,
          event: 2,
          completedAt: DateTime.utc(2026, 1, 2),
        ),
        _record(
          question: question,
          event: 3,
          completedAt: DateTime.utc(2026, 1, 3),
          correct: false,
        ),
      ],
    );

    expect(progress.currentCorrectCount, 2);
    expect(progress.needsReview, hasLength(1));
    expect(progress.needsReview.single.itemId, question.sourceId);
    expect(progress.needsReview.single.incorrectCount, 1);
    expect(progress.recallMilestoneCurrentItemCount, 0);
  });

  test('changed content version or option order is not current practice', () {
    final question = _question();
    final reordered = [
      question.options[1].id,
      question.options[0].id,
      question.options[2].id,
      question.options[3].id,
    ];
    final progress = deriveGrammarQuizProgress(
      level: 'N5',
      currentQuestions: [question],
      history: [
        _record(
          question: question,
          event: 1,
          completedAt: DateTime.utc(2026, 1, 1),
          contentVersion: 2,
        ),
        _record(
          question: question,
          event: 2,
          completedAt: DateTime.utc(2026, 1, 2),
          choiceIds: reordered,
        ),
      ],
    );

    expect(progress.attemptCount, 2);
    expect(progress.serverAnswerCount, 2);
    expect(progress.currentAnswerCount, 0);
    expect(progress.currentCorrectCount, 0);
    expect(progress.practicedCurrentItemCount, 0);
    expect(progress.unpracticedCurrentItemCount, 1);
  });

  test('N4 history without bundled content keeps server totals only', () {
    final question = _question();
    final n4 = GrammarQuizHistoryRecord(
      eventId: _uuid('10000000', 9),
      level: 'N4',
      completedAt: DateTime.utc(2026, 1, 1),
      completedAtWire: '2026-01-01T00:00:00.000000Z',
      answerCount: 1,
      correctCount: 1,
      answers: [
        GrammarQuizHistoryAnswer(
          itemId: question.sourceId,
          contentVersion: 1,
          choiceIds: question.options.map((option) => option.id).toList(),
          choiceVersions: question.options
              .map((option) => option.contentVersion)
              .toList(),
          selectedOptionId: question.correctOptionId,
          correctOptionId: question.correctOptionId,
          isCorrect: true,
        ),
      ],
    );

    final progress = deriveGrammarQuizProgress(
      level: 'N4',
      currentQuestions: const [],
      history: [n4],
    );

    expect(progress.attemptCount, 1);
    expect(progress.serverAnswerCount, 1);
    expect(progress.serverCorrectCount, 1);
    expect(progress.currentAnswerCount, 0);
    expect(progress.eligibleCurrentItemCount, 0);
    expect(progress.recallMilestoneCurrentItemCount, 0);
  });

  test('duplicate event IDs fail closed instead of double counting', () {
    final question = _question();
    final record = _record(
      question: question,
      event: 1,
      completedAt: DateTime.utc(2026, 1, 1),
    );

    expect(
      () => deriveGrammarQuizProgress(
        level: 'N5',
        currentQuestions: [question],
        history: [record, record],
      ),
      throwsFormatException,
    );
  });

  test('record totals and selected answer consistency are revalidated', () {
    final question = _question();
    final record = _record(
      question: question,
      event: 1,
      completedAt: DateTime.utc(2026, 1, 1),
    );
    final malformed = GrammarQuizHistoryRecord(
      eventId: record.eventId,
      level: record.level,
      completedAt: record.completedAt,
      completedAtWire: record.completedAtWire,
      answerCount: 1,
      correctCount: 0,
      answers: record.answers,
    );

    expect(
      () => deriveGrammarQuizProgress(
        level: 'N5',
        currentQuestions: [question],
        history: [malformed],
      ),
      throwsFormatException,
    );
  });
}
