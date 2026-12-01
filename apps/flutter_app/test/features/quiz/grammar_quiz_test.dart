import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nihongo_daily/features/quiz/application/grammar_quiz_provider.dart';
import 'package:nihongo_daily/features/quiz/data/grammar_quiz_repository.dart';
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
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer(
    overrides: [grammarQuizRepositoryProvider.overrideWithValue(repository)],
  );
  container.read(previewLevelProvider.notifier).state = level;
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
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
      expect(find.textContaining('Bài luyện tại thiết bị.'), findsOneWidget);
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

    testWidgets('finishes and restarts a local round without saving it', (
      tester,
    ) async {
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
      expect(find.text('Số câu đúng: 4 / 4'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('grammar-restart')));
      expect(find.text(_meanings.first), findsOneWidget);
    });

    testWidgets('fits a narrow 320px viewport', (tester) async {
      final repository = _MemoryGrammarQuizRepository((_) async => _entries());
      await _mount(tester, repository, size: const Size(320, 900));
      expect(find.text(_meanings.first), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
