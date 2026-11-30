2026-11-30T03:21:17.5118491Z import 'dart:async';
2026-11-30T03:21:17.5119021Z 
2026-11-30T03:21:17.5119500Z import 'package:flutter/material.dart';
2026-11-30T03:21:17.5119990Z import 'package:flutter_riverpod/flutter_riverpod.dart';
2026-11-30T03:21:17.5120482Z import 'package:flutter_test/flutter_test.dart';
2026-11-30T03:21:17.5121248Z import 'package:nihongo_daily/features/quiz/application/vocabulary_quiz_provider.dart';
2026-11-30T03:21:17.5122087Z import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_journal.dart';
2026-11-30T03:21:17.5122884Z import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_attempt_repository.dart';
2026-11-30T03:21:17.5123648Z import 'package:nihongo_daily/features/quiz/data/vocabulary_quiz_repository.dart';
2026-11-30T03:21:17.5124327Z import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz.dart';
2026-11-30T03:21:17.5125025Z import 'package:nihongo_daily/features/quiz/domain/vocabulary_quiz_progress.dart';
2026-11-30T03:21:17.5125790Z import 'package:nihongo_daily/features/quiz/presentation/vocabulary_quiz_screen.dart';
2026-11-30T03:21:17.5126582Z import 'package:nihongo_daily/features/settings/application/preview_preferences.dart';
2026-11-30T03:21:17.5127045Z 
2026-11-30T03:21:17.5127231Z const _ownerId = '10000000-0000-4000-8000-000000000001';
const _otherOwner = '20000000-0000-4000-8000-000000000002';
2026-11-30T03:21:17.5127520Z 
2026-11-30T03:21:17.5127629Z const _entries = [
2026-11-30T03:21:17.5127905Z   VocabularyQuizEntry(
2026-11-30T03:21:17.5128671Z     id: '17745f5e-9f28-59ac-8e19-6935ae77363b',
2026-11-30T03:21:17.5129068Z     jlptLevel: 'N5',
2026-11-30T03:21:17.5129357Z     contentVersion: 1,
2026-11-30T03:21:17.5129912Z     expression: '私',
2026-11-30T03:21:17.5130280Z     reading: 'わたし',
2026-11-30T03:21:17.5130628Z     meaningVi: 'tôi',
2026-11-30T03:21:17.5131083Z     isActive: true,
2026-11-30T03:21:17.5131341Z   ),
2026-11-30T03:21:17.5131588Z   VocabularyQuizEntry(
2026-11-30T03:21:17.5131922Z     id: '1ca82497-f4a7-5d55-9085-b0f6bddda015',
2026-11-30T03:21:17.5132296Z     jlptLevel: 'N5',
2026-11-30T03:21:17.5132582Z     contentVersion: 1,
2026-11-30T03:21:17.5132924Z     expression: '学生',
2026-11-30T03:21:17.5133248Z     reading: 'がくせい',
2026-11-30T03:21:17.5133599Z     meaningVi: 'học sinh; sinh viên',
2026-11-30T03:21:17.5133935Z     isActive: true,
2026-11-30T03:21:17.5134172Z   ),
2026-11-30T03:21:17.5134398Z   VocabularyQuizEntry(
2026-11-30T03:21:17.5134807Z     id: 'ea196360-05d4-5be9-8aa4-1c96d9dbf4ea',
2026-11-30T03:21:17.5135160Z     jlptLevel: 'N5',
2026-11-30T03:21:17.5135340Z     contentVersion: 1,
2026-11-30T03:21:17.5135584Z     expression: '先生',
2026-11-30T03:21:17.5135787Z     reading: 'せんせい',
2026-11-30T03:21:17.5136030Z     meaningVi: 'giáo viên',
2026-11-30T03:21:17.5136335Z     isActive: true,
2026-11-30T03:21:17.5136566Z   ),
2026-11-30T03:21:17.5136783Z   VocabularyQuizEntry(
2026-11-30T03:21:17.5137103Z     id: 'ee2c390b-6b01-561a-892e-3d8c9e45c670',
2026-11-30T03:21:17.5137734Z     jlptLevel: 'N5',
2026-11-30T03:21:17.5138003Z     contentVersion: 1,
2026-11-30T03:21:17.5138243Z     expression: '友達',
2026-11-30T03:21:17.5138457Z     reading: 'ともだち',
2026-11-30T03:21:17.5138665Z     meaningVi: 'bạn bè',
2026-11-30T03:21:17.5138849Z     isActive: true,
2026-11-30T03:21:17.5139015Z   ),
2026-11-30T03:21:17.5139180Z ];
2026-11-30T03:21:17.5139266Z 
2026-11-30T03:21:17.5139474Z final class _MemoryQuizAttemptJournal implements VocabularyQuizAttemptJournal {
2026-11-30T03:21:17.5139900Z   final records = <String, Map<String, VocabularyQuizAttempt>>{};
2026-11-30T03:21:17.5140197Z   bool failLoad = false;
2026-11-30T03:21:17.5140356Z 
2026-11-30T03:21:17.5140455Z   @override
2026-11-30T03:21:17.5146501Z   Future<void> enqueue(String ownerId, VocabularyQuizAttempt attempt) async {
2026-11-30T03:21:17.5146984Z     records.putIfAbsent(ownerId, () => {})[attempt.eventId] = attempt;
2026-11-30T03:21:17.5147296Z   }
2026-11-30T03:21:17.5147397Z 
2026-11-30T03:21:17.5147483Z   @override
2026-11-30T03:21:17.5147744Z   Future<List<VocabularyQuizAttempt>> loadPending(String ownerId) async {
2026-11-30T03:21:17.5148137Z     if (failLoad) throw StateError('private-token-detail');
2026-11-30T03:21:17.5148430Z     return List.unmodifiable(
2026-11-30T03:21:17.5148704Z       records[ownerId]?.values ?? const <VocabularyQuizAttempt>[],
2026-11-30T03:21:17.5148996Z     );
2026-11-30T03:21:17.5149154Z   }
2026-11-30T03:21:17.5149243Z 
2026-11-30T03:21:17.5149310Z   @override
2026-11-30T03:21:17.5149570Z   Future<void> acknowledge(String ownerId, String eventId) async {
2026-11-30T03:21:17.5149856Z     records[ownerId]?.remove(eventId);
2026-11-30T03:21:17.5150077Z   }
2026-11-30T03:21:17.5150173Z 
2026-11-30T03:21:17.5150249Z   @override
2026-11-30T03:21:17.5150418Z   Future<void> close() async {}
2026-11-30T03:21:17.5150645Z }
2026-11-30T03:21:17.5150902Z 
2026-11-30T03:21:17.5151102Z class _MemoryQuizRepository implements VocabularyQuizRepository {
2026-11-30T03:21:17.5151445Z   _MemoryQuizRepository(this.loader);
2026-11-30T03:21:17.5151590Z 
2026-11-30T03:21:17.5151754Z   final Future<List<VocabularyQuizEntry>> Function(String) loader;
2026-11-30T03:21:17.5152050Z   final requestedLevels = <String>[];
2026-11-30T03:21:17.5152216Z 
2026-11-30T03:21:17.5152291Z   @override
2026-11-30T03:21:17.5152510Z   Future<List<VocabularyQuizEntry>> load(String level) {
2026-11-30T03:21:17.5152804Z     requestedLevels.add(level);
2026-11-30T03:21:17.5153009Z     return loader(level);
2026-11-30T03:21:17.5153191Z   }
2026-11-30T03:21:17.5153341Z }
2026-11-30T03:21:17.5153618Z 
2026-11-30T03:21:17.5153712Z String _eventId(int index) =>
2026-11-30T03:21:17.5153982Z     '00000000-0000-4000-8000-${index.toString().padLeft(12, '0')}';
2026-11-30T03:21:17.5154182Z 
2026-11-30T03:21:17.5154319Z VocabularyQuizAttempt _pendingAttempt(int event) {
2026-11-30T03:21:17.5154635Z   final round = const VocabularyQuizBuilder().build(
2026-11-30T03:21:17.5154919Z     level: 'N5',
2026-11-30T03:21:17.5155116Z     entries: _entries,
2026-11-30T03:21:17.5155334Z   );
2026-11-30T03:21:17.5155531Z   return VocabularyQuizAttempt(
2026-11-30T03:21:17.5155760Z     eventId: _eventId(event),
2026-11-30T03:21:17.5155956Z     level: 'N5',
2026-11-30T03:21:17.5156202Z     completedAt: DateTime.utc(2026, 11, 30, 2, event % 60),
2026-11-30T03:21:17.5156456Z     answers: [
2026-11-30T03:21:17.5156715Z       for (var index = 0; index < round.questions.length; index++)
2026-11-30T03:21:17.5157001Z         VocabularyQuizAttemptAnswer(
2026-11-30T03:21:17.5157246Z           itemId: round.questions[index].sourceId,
2026-11-30T03:21:17.5157564Z           contentVersion: round.questions[index].contentVersion,
2026-11-30T03:21:17.5157878Z           choiceIds: [
2026-11-30T03:21:17.5158184Z             for (final option in round.questions[index].options) option.id,
2026-11-30T03:21:17.5158500Z           ],
2026-11-30T03:21:17.5158709Z           selectedOptionId: index == 0
2026-11-30T03:21:17.5158972Z               ? round.questions[index].options
2026-11-30T03:21:17.5159334Z                     .firstWhere(
2026-11-30T03:21:17.5159565Z                       (option) =>
2026-11-30T03:21:17.5159837Z                           option.id != round.questions[index].correctOptionId,
2026-11-30T03:21:17.5160123Z                     )
2026-11-30T03:21:17.5160324Z                     .id
2026-11-30T03:21:17.5160531Z               : round.questions[index].correctOptionId,
2026-11-30T03:21:17.5160953Z         ),
2026-11-30T03:21:17.5161123Z     ],
2026-11-30T03:21:17.5161277Z   );
2026-11-30T03:21:17.5161425Z }
2026-11-30T03:21:17.5161520Z 
2026-11-30T03:21:17.5161676Z Map<String, Object?> _receiptFor(Map<String, Object?> request) => {
2026-11-30T03:21:17.5162001Z   'format_version': 'nd-quiz-attempt-result-1',
2026-11-30T03:21:17.5162260Z   'event_id': request['event_id'],
2026-11-30T03:21:17.5162476Z   'level': request['level'],
2026-11-30T03:21:17.5162729Z   'completed_at': request['completed_at'],
2026-11-30T03:21:17.5163092Z   'answer_count': (request['answers'] as List).length,
2026-11-30T03:21:17.5163340Z   'correct_count': 3,
2026-11-30T03:21:17.5163506Z };
2026-11-30T03:21:17.5163594Z 
2026-11-30T03:21:17.5163690Z Future<ProviderContainer> _mount(
2026-11-30T03:21:17.5163905Z   WidgetTester tester,
2026-11-30T03:21:17.5164111Z   _MemoryQuizRepository repository, {
2026-11-30T03:21:17.5164348Z   PreviewLevel level = PreviewLevel.n5,
2026-11-30T03:21:17.5164578Z   Size size = const Size(800, 900),
2026-11-30T03:21:17.5164815Z   CapturedReadyQuizSession? readySession,
2026-11-30T03:21:17.5165057Z   String Function()? eventIdGenerator,
2026-11-30T03:21:17.5165283Z   DateTime Function()? clock,
2026-11-30T03:21:17.5165525Z   VocabularyQuizAttemptJournal? journalOverride,
2026-11-30T03:21:17.5165765Z }) async {
2026-11-30T03:21:17.5165946Z   tester.view.physicalSize = size;
2026-11-30T03:21:17.5166170Z   tester.view.devicePixelRatio = 1;
2026-11-30T03:21:17.5166413Z   addTearDown(tester.view.resetPhysicalSize);
2026-11-30T03:21:17.5166694Z   addTearDown(tester.view.resetDevicePixelRatio);
2026-11-30T03:21:17.5166869Z 
2026-11-30T03:21:17.5167018Z   final journal = journalOverride ?? _MemoryQuizAttemptJournal();
2026-11-30T03:21:17.5167371Z   CapturedVocabularyQuizAttemptRepository attemptFactory(
2026-11-30T03:21:17.5167665Z     CapturedReadyQuizSession session,
2026-11-30T03:21:17.5167917Z   ) => CapturedVocabularyQuizAttemptRepository(
2026-11-30T03:21:17.5168184Z     captureSession: () => session,
2026-11-30T03:21:17.5168396Z     journal: journal,
2026-11-30T03:21:17.5168568Z   );
2026-11-30T03:21:17.5190347Z   final container = ProviderContainer(
2026-11-30T03:21:17.5190677Z     overrides: [
2026-11-30T03:21:17.5191272Z       vocabularyQuizRepositoryProvider.overrideWithValue(repository),
2026-11-30T03:21:17.5192010Z       vocabularyQuizAttemptRepositoryFactoryProvider.overrideWithValue(
2026-11-30T03:21:17.5192563Z         attemptFactory,
2026-11-30T03:21:17.5192850Z       ),
2026-11-30T03:21:17.5193111Z       if (readySession != null)
2026-11-30T03:21:17.5193633Z         capturedReadyQuizSessionProvider.overrideWithValue(readySession),
2026-11-30T03:21:17.5194208Z       if (eventIdGenerator != null)
2026-11-30T03:21:17.5194722Z         vocabularyQuizAttemptIdGeneratorProvider.overrideWithValue(
2026-11-30T03:21:17.5195244Z           eventIdGenerator,
2026-11-30T03:21:17.5195546Z         ),
2026-11-30T03:21:17.5195788Z       if (clock != null)
2026-11-30T03:21:17.5196237Z         vocabularyQuizAttemptClockProvider.overrideWithValue(clock),
2026-11-30T03:21:17.5196722Z     ],
2026-11-30T03:21:17.5196956Z   );
2026-11-30T03:21:17.5197344Z   container.read(previewLevelProvider.notifier).state = level;
2026-11-30T03:21:17.5197816Z   addTearDown(() async {
2026-11-30T03:21:17.5198195Z     await tester.pumpWidget(const SizedBox.shrink());
2026-11-30T03:21:17.5198626Z     container.dispose();
2026-11-30T03:21:17.5198918Z   });
2026-11-30T03:21:17.5199185Z   await tester.pumpWidget(
2026-11-30T03:21:17.5199513Z     UncontrolledProviderScope(
2026-11-30T03:21:17.5200077Z       container: container,
2026-11-30T03:21:17.5200559Z       child: const MaterialApp(home: Scaffold(body: VocabularyQuizScreen())),
2026-11-30T03:21:17.5201278Z     ),
2026-11-30T03:21:17.5201522Z   );
2026-11-30T03:21:17.5201755Z   return container;
2026-11-30T03:21:17.5202021Z }
2026-11-30T03:21:17.5202154Z 
2026-11-30T03:21:17.5202359Z Future<void> _completeRound(WidgetTester tester) async {
2026-11-30T03:21:17.5203076Z   await tester.tap(find.byKey(const Key('quiz-option-がくせい')));
2026-11-30T03:21:17.5203562Z   await tester.pumpAndSettle();
2026-11-30T03:21:17.5203976Z   await tester.tap(find.byKey(const Key('quiz-next')));
2026-11-30T03:21:17.5204389Z   await tester.pumpAndSettle();
2026-11-30T03:21:17.5204605Z 
2026-11-30T03:21:17.5204860Z   final remainingReadings = ['がくせい', 'せんせい', 'ともだち'];
2026-11-30T03:21:17.5205339Z   for (var index = 0; index < remainingReadings.length; index++) {
2026-11-30T03:21:17.5205784Z     await tester.tap(
2026-11-30T03:21:17.5206189Z       find.byKey(Key('quiz-option-${remainingReadings[index]}')),
2026-11-30T03:21:17.5206640Z     );
2026-11-30T03:21:17.5206908Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5207339Z     await tester.tap(find.byKey(const Key('quiz-next')));
2026-11-30T03:21:17.5207812Z     if (index == remainingReadings.length - 1) {
2026-11-30T03:21:17.5208221Z       await tester.pump();
2026-11-30T03:21:17.5208518Z     } else {
2026-11-30T03:21:17.5208800Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5209147Z     }
2026-11-30T03:21:17.5209377Z   }
2026-11-30T03:21:17.5209596Z }
2026-11-30T03:21:17.5209744Z 
2026-11-30T03:21:17.5209859Z void main() {
2026-11-30T03:21:17.5210112Z   testWidgets(
2026-11-30T03:21:17.5210544Z     'answers the first question and keeps the default no-session result local',
2026-11-30T03:21:17.5211203Z     (tester) async {
2026-11-30T03:21:17.5211595Z       final repository = _MemoryQuizRepository((_) async => _entries);
2026-11-30T03:21:17.5212073Z       await _mount(tester, repository);
2026-11-30T03:21:17.5212451Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5212697Z 
2026-11-30T03:21:17.5212943Z       expect(find.text('私'), findsOneWidget);
2026-11-30T03:21:17.5213512Z       await tester.tap(find.byKey(const Key('quiz-option-がくせい')));
2026-11-30T03:21:17.5213990Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5214513Z       expect(find.text('Chưa chính xác.'), findsOneWidget);
2026-11-30T03:21:17.5215164Z       expect(find.text('Cách đọc theo bài gốc: わたし'), findsOneWidget);
2026-11-30T03:21:17.5216095Z       expect(find.textContaining('Không tự thay đổi SRS'), findsOneWidget);
2026-11-30T03:21:17.5216493Z 
2026-11-30T03:21:17.5216700Z       await tester.tap(find.byKey(const Key('quiz-next')));
2026-11-30T03:21:17.5217138Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5217598Z       expect(find.text('学生'), findsOneWidget);
2026-11-30T03:21:17.5217862Z 
2026-11-30T03:21:17.5218099Z       for (final reading in ['がくせい', 'せんせい', 'ともだち']) {
2026-11-30T03:21:17.5218607Z         await tester.tap(find.byKey(Key('quiz-option-$reading')));
2026-11-30T03:21:17.5219102Z         await tester.pumpAndSettle();
2026-11-30T03:21:17.5219527Z         await tester.tap(find.byKey(const Key('quiz-next')));
2026-11-30T03:21:17.5219976Z         await tester.pumpAndSettle();
2026-11-30T03:21:17.5220305Z       }
2026-11-30T03:21:17.5220446Z 
2026-11-30T03:21:17.5220904Z       expect(find.text('Điểm tạm thời: 3/4'), findsOneWidget);
2026-11-30T03:21:17.5221483Z       expect(find.text('Cần ôn lại'), findsOneWidget);
2026-11-30T03:21:17.5222079Z       expect(find.textContaining('わたし · tôi'), findsOneWidget);
2026-11-30T03:21:17.5222643Z       expect(find.byKey(const Key('quiz-save-message')), findsOneWidget);
2026-11-30T03:21:17.5223253Z       expect(find.byKey(const Key('pending-quiz-panel')), findsNothing);
2026-11-30T03:21:17.5223851Z       expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
2026-11-30T03:21:17.5224438Z       expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
2026-11-30T03:21:17.5225122Z     },
2026-11-30T03:21:17.5225359Z   );
2026-11-30T03:21:17.5225483Z 
2026-11-30T03:21:17.5225605Z   testWidgets(
2026-11-30T03:21:17.5225980Z     'submits one complete attempt and shows only the server receipt',
2026-11-30T03:21:17.5226446Z     (tester) async {
2026-11-30T03:21:17.5226764Z       final requests = <Map<String, Object?>>[];
2026-11-30T03:21:17.5227213Z       final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5227623Z         ownerId: _ownerId,
2026-11-30T03:21:17.5227928Z         generation: 4,
2026-11-30T03:21:17.5228256Z         isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5228637Z             ownerId == _ownerId && generation == 4,
2026-11-30T03:21:17.5229047Z         rpc: (functionName, parameters) async {
2026-11-30T03:21:17.5229529Z           expect(functionName, 'submit_vocabulary_quiz_attempt');
2026-11-30T03:21:17.5230036Z           expect(parameters.keys.toSet(), {'p_request'});
2026-11-30T03:21:17.5230555Z           final request = Map<String, Object?>.from(
2026-11-30T03:21:17.5231171Z             parameters['p_request']! as Map,
2026-11-30T03:21:17.5231526Z           );
2026-11-30T03:21:17.5231802Z           requests.add(request);
2026-11-30T03:21:17.5232123Z           return _receiptFor(request);
2026-11-30T03:21:17.5232406Z         },
2026-11-30T03:21:17.5232623Z       );
2026-11-30T03:21:17.5232844Z       await _mount(
2026-11-30T03:21:17.5233104Z         tester,
2026-11-30T03:21:17.5233399Z         _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5233801Z         readySession: readySession,
2026-11-30T03:21:17.5234165Z         eventIdGenerator: () => _eventId(90),
2026-11-30T03:21:17.5234560Z         clock: () => DateTime.utc(2026, 11, 29, 16),
2026-11-30T03:21:17.5234914Z       );
2026-11-30T03:21:17.5235176Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5235391Z 
2026-11-30T03:21:17.5235506Z       await _completeRound(tester);
2026-11-30T03:21:17.5235856Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5236078Z 
2026-11-30T03:21:17.5236208Z       expect(requests, hasLength(1));
2026-11-30T03:21:17.5236557Z       final request = requests.single;
2026-11-30T03:21:17.5236915Z       expect(request.keys.toSet(), {
2026-11-30T03:21:17.5237242Z         'format_version',
2026-11-30T03:21:17.5237523Z         'event_id',
2026-11-30T03:21:17.5237778Z         'level',
2026-11-30T03:21:17.5238034Z         'completed_at',
2026-11-30T03:21:17.5238612Z         'answers',
2026-11-30T03:21:17.5238885Z       });
2026-11-30T03:21:17.5239378Z       expect(request['event_id'], _eventId(90));
2026-11-30T03:21:17.5239794Z       expect(request['level'], 'N5');
2026-11-30T03:21:17.5240232Z       expect(request['completed_at'], '2026-11-29T16:00:00.000Z');
2026-11-30T03:21:17.5240888Z       expect(request.containsKey('user_id'), isFalse);
2026-11-30T03:21:17.5241329Z       expect(request.containsKey('score'), isFalse);
2026-11-30T03:21:17.5242013Z       expect(find.text('Đã lưu vào tài khoản: 3/4 câu đúng.'), findsOneWidget);
2026-11-30T03:21:17.5242661Z       expect(find.byKey(const Key('quiz-saved-receipt')), findsOneWidget);
2026-11-30T03:21:17.5243249Z       expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
2026-11-30T03:21:17.5243695Z     },
2026-11-30T03:21:17.5243932Z   );
2026-11-30T03:21:17.5244068Z 
2026-11-30T03:21:17.5244355Z   testWidgets('explicit retry reuses the exact event ID and request payload', (
2026-11-30T03:21:17.5244864Z     tester,
2026-11-30T03:21:17.5245105Z   ) async {
2026-11-30T03:21:17.5245391Z     final requests = <Map<String, Object?>>[];
2026-11-30T03:21:17.5245850Z     final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5246248Z       ownerId: _ownerId,
2026-11-30T03:21:17.5246549Z       generation: 5,
2026-11-30T03:21:17.5246847Z       isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5247232Z           ownerId == _ownerId && generation == 5,
2026-11-30T03:21:17.5247653Z       rpc: (functionName, parameters) async {
2026-11-30T03:21:17.5248054Z         final request = Map<String, Object?>.from(
2026-11-30T03:21:17.5248740Z           parameters['p_request']! as Map,
2026-11-30T03:21:17.5249099Z         );
2026-11-30T03:21:17.5249352Z         requests.add(request);
2026-11-30T03:21:17.5249688Z         if (requests.length == 1) {
2026-11-30T03:21:17.5250066Z           throw StateError('private-token-detail');
2026-11-30T03:21:17.5250437Z         }
2026-11-30T03:21:17.5250706Z         return _receiptFor(request);
2026-11-30T03:21:17.5251188Z       },
2026-11-30T03:21:17.5251412Z     );
2026-11-30T03:21:17.5251666Z     await _mount(
2026-11-30T03:21:17.5251918Z       tester,
2026-11-30T03:21:17.5252223Z       _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5252643Z       readySession: readySession,
2026-11-30T03:21:17.5252997Z       eventIdGenerator: () => _eventId(91),
2026-11-30T03:21:17.5253397Z       clock: () => DateTime.utc(2026, 11, 29, 16, 1),
2026-11-30T03:21:17.5253765Z     );
2026-11-30T03:21:17.5254027Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5254262Z 
2026-11-30T03:21:17.5254396Z     await _completeRound(tester);
2026-11-30T03:21:17.5254725Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5254954Z 
2026-11-30T03:21:17.5255090Z     expect(requests, hasLength(1));
2026-11-30T03:21:17.5255703Z     expect(find.textContaining('Không thể kết nối'), findsOneWidget);
2026-11-30T03:21:17.5256319Z     expect(find.textContaining('private-token-detail'), findsNothing);
2026-11-30T03:21:17.5256925Z     expect(find.byKey(const Key('quiz-save-retry')), findsOneWidget);
2026-11-30T03:21:17.5257274Z 
2026-11-30T03:21:17.5257507Z     await tester.tap(find.byKey(const Key('quiz-save-retry')));
2026-11-30T03:21:17.5257980Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5258198Z 
2026-11-30T03:21:17.5258332Z     expect(requests, hasLength(2));
2026-11-30T03:21:17.5258694Z     expect(requests[1], equals(requests[0]));
2026-11-30T03:21:17.5259111Z     expect(requests[1]['event_id'], _eventId(91));
2026-11-30T03:21:17.5259622Z     expect(find.byKey(const Key('quiz-saved-receipt')), findsOneWidget);
2026-11-30T03:21:17.5260111Z   });
2026-11-30T03:21:17.5260242Z 
2026-11-30T03:21:17.5260530Z   testWidgets('late receipt after account generation change is discarded', (
2026-11-30T03:21:17.5261264Z     tester,
2026-11-30T03:21:17.5261515Z   ) async {
2026-11-30T03:21:17.5261790Z     final response = Completer<Object?>();
2026-11-30T03:21:17.5262158Z     var current = true;
2026-11-30T03:21:17.5262483Z     Map<String, Object?>? capturedRequest;
2026-11-30T03:21:17.5263120Z     final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5263552Z       ownerId: _ownerId,
2026-11-30T03:21:17.5263843Z       generation: 6,
2026-11-30T03:21:17.5264137Z       isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5264566Z           current && ownerId == _ownerId && generation == 6,
2026-11-30T03:21:17.5264986Z       rpc: (functionName, parameters) {
2026-11-30T03:21:17.5265376Z         capturedRequest = Map<String, Object?>.from(
2026-11-30T03:21:17.5265783Z           parameters['p_request']! as Map,
2026-11-30T03:21:17.5266064Z         );
2026-11-30T03:21:17.5266294Z         return response.future;
2026-11-30T03:21:17.5266495Z       },
2026-11-30T03:21:17.5266664Z     );
2026-11-30T03:21:17.5266830Z     await _mount(
2026-11-30T03:21:17.5267014Z       tester,
2026-11-30T03:21:17.5267213Z       _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5267489Z       readySession: readySession,
2026-11-30T03:21:17.5267719Z       eventIdGenerator: () => _eventId(92),
2026-11-30T03:21:17.5268008Z       clock: () => DateTime.utc(2026, 11, 29, 16, 2),
2026-11-30T03:21:17.5268253Z     );
2026-11-30T03:21:17.5268425Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5268572Z 
2026-11-30T03:21:17.5268672Z     await _completeRound(tester);
2026-11-30T03:21:17.5268881Z     await tester.pump();
2026-11-30T03:21:17.5269012Z 
2026-11-30T03:21:17.5269185Z     expect(find.byKey(const Key('quiz-save-progress')), findsOneWidget);
2026-11-30T03:21:17.5270000Z     current = false;
2026-11-30T03:21:17.5270389Z     response.complete(_receiptFor(capturedRequest!));
2026-11-30T03:21:17.5270981Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5271186Z 
2026-11-30T03:21:17.5271411Z     expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
2026-11-30T03:21:17.5272179Z     expect(find.textContaining('Phiên đăng nhập đã thay đổi'), findsOneWidget);
2026-11-30T03:21:17.5272905Z     expect(find.byKey(const Key('quiz-save-retry')), findsNothing);
2026-11-30T03:21:17.5273388Z   });
2026-11-30T03:21:17.5273526Z 
2026-11-30T03:21:17.5273774Z   testWidgets('shows a loading state while bundled content is resolving', (
2026-11-30T03:21:17.5274093Z     tester,
2026-11-30T03:21:17.5274264Z   ) async {
2026-11-30T03:21:17.5274516Z     final completer = Completer<List<VocabularyQuizEntry>>();
2026-11-30T03:21:17.5274886Z     final repository = _MemoryQuizRepository((_) => completer.future);
2026-11-30T03:21:17.5275309Z     await _mount(tester, repository);
2026-11-30T03:21:17.5275637Z     await tester.pump();
2026-11-30T03:21:17.5275922Z     expect(find.byType(LinearProgressIndicator), findsOneWidget);
2026-11-30T03:21:17.5276371Z     expect(find.text('Đang tải câu hỏi…'), findsOneWidget);
2026-11-30T03:21:17.5276757Z     expect(find.byKey(const Key('quiz-question-expression')), findsNothing);
2026-11-30T03:21:17.5277016Z 
2026-11-30T03:21:17.5277115Z     completer.complete(_entries);
2026-11-30T03:21:17.5277353Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5277677Z     expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
2026-11-30T03:21:17.5278000Z   });
2026-11-30T03:21:17.5278088Z 
2026-11-30T03:21:17.5278261Z   testWidgets('redacts load failures and retries the same selected level', (
2026-11-30T03:21:17.5278590Z     tester,
2026-11-30T03:21:17.5278749Z   ) async {
2026-11-30T03:21:17.5278923Z     var attempts = 0;
2026-11-30T03:21:17.5279163Z     final repository = _MemoryQuizRepository((_) async {
2026-11-30T03:21:17.5279441Z       attempts++;
2026-11-30T03:21:17.5279698Z       if (attempts == 1) throw StateError('private-token-detail');
2026-11-30T03:21:17.5279996Z       return _entries;
2026-11-30T03:21:17.5280175Z     });
2026-11-30T03:21:17.5280364Z     await _mount(tester, repository);
2026-11-30T03:21:17.5280618Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5280926Z 
2026-11-30T03:21:17.5281209Z     expect(find.textContaining('Không tải được câu hỏi'), findsOneWidget);
2026-11-30T03:21:17.5281623Z     expect(find.textContaining('private-token-detail'), findsNothing);
2026-11-30T03:21:17.5282157Z     await tester.tap(find.byKey(const Key('quiz-retry')));
2026-11-30T03:21:17.5282451Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5282690Z     expect(attempts, 2);
2026-11-30T03:21:17.5282989Z     expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
2026-11-30T03:21:17.5283360Z     expect(repository.requestedLevels, ['N5', 'N5']);
2026-11-30T03:21:17.5283607Z   });
2026-11-30T03:21:17.5283704Z 
2026-11-30T03:21:17.5283868Z   testWidgets('shows N4 unavailable without falling back to N5', (
2026-11-30T03:21:17.5284176Z     tester,
2026-11-30T03:21:17.5284336Z   ) async {
2026-11-30T03:21:17.5284568Z     final repository = _MemoryQuizRepository((level) async {
2026-11-30T03:21:17.5284880Z       if (level == 'N4') throw QuizContentUnavailable(level);
2026-11-30T03:21:17.5285151Z       return _entries;
2026-11-30T03:21:17.5285348Z     });
2026-11-30T03:21:17.5285550Z     final container = await _mount(tester, repository);
2026-11-30T03:21:17.5285833Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5285990Z 
2026-11-30T03:21:17.5286168Z     container.read(previewLevelProvider.notifier).state = PreviewLevel.n4;
2026-11-30T03:21:17.5286509Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5286647Z 
2026-11-30T03:21:17.5286894Z     expect(find.textContaining('N4 chưa được tích hợp'), findsOneWidget);
2026-11-30T03:21:17.5287244Z     expect(repository.requestedLevels, ['N5', 'N4']);
2026-11-30T03:21:17.5287629Z   });
2026-11-30T03:21:17.5287724Z 
2026-11-30T03:21:17.5287883Z   testWidgets('shows an empty state when no Kanji prompt is eligible', (
2026-11-30T03:21:17.5288190Z     tester,
2026-11-30T03:21:17.5288368Z   ) async {
2026-11-30T03:21:17.5288553Z     final repository = _MemoryQuizRepository(
2026-11-30T03:21:17.5288802Z       (_) async => [
2026-11-30T03:21:17.5289000Z         const VocabularyQuizEntry(
2026-11-30T03:21:17.5289253Z           id: '17745f5e-9f28-59ac-8e19-6935ae77363b',
2026-11-30T03:21:17.5289503Z           jlptLevel: 'N5',
2026-11-30T03:21:17.5289715Z           contentVersion: 1,
2026-11-30T03:21:17.5289966Z           expression: 'かな',
2026-11-30T03:21:17.5290200Z           reading: 'かな',
2026-11-30T03:21:17.5290393Z           meaningVi: 'kana',
2026-11-30T03:21:17.5290597Z           isActive: true,
2026-11-30T03:21:17.5290933Z         ),
2026-11-30T03:21:17.5291092Z       ],
2026-11-30T03:21:17.5291261Z     );
2026-11-30T03:21:17.5291447Z     await _mount(tester, repository);
2026-11-30T03:21:17.5291705Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5291996Z     expect(find.byKey(const Key('quiz-empty')), findsOneWidget);
2026-11-30T03:21:17.5292261Z   });
2026-11-30T03:21:17.5292365Z 
2026-11-30T03:21:17.5292435Z   testWidgets(
2026-11-30T03:21:17.5292703Z     'shows insufficient content when fewer than four readings exist',
2026-11-30T03:21:17.5292990Z     (tester) async {
2026-11-30T03:21:17.5293207Z       final repository = _MemoryQuizRepository(
2026-11-30T03:21:17.5293468Z         (_) async => [
2026-11-30T03:21:17.5293652Z           _entries[0],
2026-11-30T03:21:17.5293849Z           _entries[1],
2026-11-30T03:21:17.5294025Z           _entries[2],
2026-11-30T03:21:17.5294226Z           const VocabularyQuizEntry(
2026-11-30T03:21:17.5294482Z             id: 'b1f64e62-8d5b-4b4a-a4d4-77f7e16d3d61',
2026-11-30T03:21:17.5294739Z             jlptLevel: 'N5',
2026-11-30T03:21:17.5294941Z             contentVersion: 1,
2026-11-30T03:21:17.5295232Z             expression: '友達',
2026-11-30T03:21:17.5295480Z             reading: 'がくせい',
2026-11-30T03:21:17.5295715Z             meaningVi: 'bạn bè',
2026-11-30T03:21:17.5295933Z             isActive: true,
2026-11-30T03:21:17.5296117Z           ),
2026-11-30T03:21:17.5296296Z         ],
2026-11-30T03:21:17.5296451Z       );
2026-11-30T03:21:17.5296631Z       await _mount(tester, repository);
2026-11-30T03:21:17.5296873Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5297193Z       expect(find.byKey(const Key('quiz-insufficient')), findsOneWidget);
2026-11-30T03:21:17.5297496Z     },
2026-11-30T03:21:17.5297786Z   );
2026-11-30T03:21:17.5297893Z 
2026-11-30T03:21:17.5298044Z   testWidgets('keeps the quiz usable at 320px and 200 percent text', (
2026-11-30T03:21:17.5298352Z     tester,
2026-11-30T03:21:17.5298525Z   ) async {
2026-11-30T03:21:17.5298758Z     tester.platformDispatcher.textScaleFactorTestValue = 2;
2026-11-30T03:21:17.5299182Z     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
2026-11-30T03:21:17.5299596Z     final repository = _MemoryQuizRepository((_) async => _entries);
2026-11-30T03:21:17.5299956Z     await _mount(tester, repository, size: const Size(320, 640));
2026-11-30T03:21:17.5300252Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5300610Z     expect(find.byKey(const Key('quiz-question-expression')), findsOneWidget);
2026-11-30T03:21:17.5301247Z     expect(tester.takeException(), isNull);
2026-11-30T03:21:17.5301530Z   });
2026-11-30T03:21:17.5301633Z 
2026-11-30T03:21:17.5301710Z   testWidgets(
2026-11-30T03:21:17.5302053Z     'shows only the captured owner pending attempts and acknowledges a validated retry',
2026-11-30T03:21:17.5302423Z     (tester) async {
2026-11-30T03:21:17.5302705Z       final journal = _MemoryQuizAttemptJournal();
2026-11-30T03:21:17.5303025Z       final ownerAttempt = _pendingAttempt(101);
2026-11-30T03:21:17.5303319Z       final otherAttempt = _pendingAttempt(102);
2026-11-30T03:21:17.5303668Z       journal.records[_ownerId] = {ownerAttempt.eventId: ownerAttempt};
2026-11-30T03:21:17.5304263Z       journal.records[_otherOwner] = {otherAttempt.eventId: otherAttempt};
2026-11-30T03:21:17.5304537Z 
2026-11-30T03:21:17.5304673Z       final requests = <Map<String, Object?>>[];
2026-11-30T03:21:17.5304958Z       final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5305265Z         ownerId: _ownerId,
2026-11-30T03:21:17.5305482Z         generation: 8,
2026-11-30T03:21:17.5305731Z         isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5306052Z             ownerId == _ownerId && generation == 8,
2026-11-30T03:21:17.5306335Z         rpc: (functionName, parameters) async {
2026-11-30T03:21:17.5306670Z           expect(functionName, 'submit_vocabulary_quiz_attempt');
2026-11-30T03:21:17.5307016Z           final request = Map<String, Object?>.from(
2026-11-30T03:21:17.5307321Z             parameters['p_request']! as Map,
2026-11-30T03:21:17.5307564Z           );
2026-11-30T03:21:17.5307805Z           requests.add(request);
2026-11-30T03:21:17.5308043Z           return _receiptFor(request);
2026-11-30T03:21:17.5308312Z         },
2026-11-30T03:21:17.5308495Z       );
2026-11-30T03:21:17.5308666Z       await _mount(
2026-11-30T03:21:17.5308898Z         tester,
2026-11-30T03:21:17.5309164Z         _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5309432Z         readySession: readySession,
2026-11-30T03:21:17.5309723Z         journalOverride: journal,
2026-11-30T03:21:17.5309928Z       );
2026-11-30T03:21:17.5310150Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5310322Z 
2026-11-30T03:21:17.5310511Z       expect(find.byKey(const Key('pending-quiz-panel')), findsOneWidget);
2026-11-30T03:21:17.5311312Z       expect(find.text('1 lượt kiểm tra đang chờ đồng bộ'), findsOneWidget);
2026-11-30T03:21:17.5311680Z       expect(
2026-11-30T03:21:17.5311945Z         find.byKey(Key('pending-quiz-retry-${ownerAttempt.eventId}')),
2026-11-30T03:21:17.5312310Z         findsOneWidget,
2026-11-30T03:21:17.5312542Z       );
2026-11-30T03:21:17.5312707Z       expect(
2026-11-30T03:21:17.5312995Z         find.byKey(Key('pending-quiz-retry-${otherAttempt.eventId}')),
2026-11-30T03:21:17.5313301Z         findsNothing,
2026-11-30T03:21:17.5313534Z       );
2026-11-30T03:21:17.5313637Z 
2026-11-30T03:21:17.5313741Z       await tester.tap(
2026-11-30T03:21:17.5313999Z         find.byKey(Key('pending-quiz-retry-${ownerAttempt.eventId}')),
2026-11-30T03:21:17.5314340Z       );
2026-11-30T03:21:17.5314510Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5314679Z 
2026-11-30T03:21:17.5314958Z       expect(requests, hasLength(1));
2026-11-30T03:21:17.5315259Z       expect(requests.single, equals(ownerAttempt.toJson()));
2026-11-30T03:21:17.5315638Z       expect(journal.records[_ownerId], isEmpty);
2026-11-30T03:21:17.5315886Z       expect(
2026-11-30T03:21:17.5316159Z         journal.records[_otherOwner]?[otherAttempt.eventId],
2026-11-30T03:21:17.5316448Z         same(otherAttempt),
2026-11-30T03:21:17.5316712Z       );
2026-11-30T03:21:17.5317062Z       expect(find.text('Đã đồng bộ N5: 3/4 câu đúng.'), findsOneWidget);
2026-11-30T03:21:17.5317516Z       expect(find.byKey(const Key('pending-quiz-empty')), findsOneWidget);
2026-11-30T03:21:17.5317883Z       expect(tester.takeException(), isNull);
2026-11-30T03:21:17.5318164Z     },
2026-11-30T03:21:17.5318334Z   );
2026-11-30T03:21:17.5318449Z 
2026-11-30T03:21:17.5329671Z   testWidgets(
2026-11-30T03:21:17.5330032Z     'transient pending retry preserves the exact event and request payload',
2026-11-30T03:21:17.5330456Z     (tester) async {
2026-11-30T03:21:17.5330906Z       final journal = _MemoryQuizAttemptJournal();
2026-11-30T03:21:17.5331212Z       final attempt = _pendingAttempt(103);
2026-11-30T03:21:17.5331549Z       journal.records[_ownerId] = {attempt.eventId: attempt};
2026-11-30T03:21:17.5331926Z       final requests = <Map<String, Object?>>[];
2026-11-30T03:21:17.5332206Z       final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5332471Z         ownerId: _ownerId,
2026-11-30T03:21:17.5332849Z         generation: 9,
2026-11-30T03:21:17.5333047Z         isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5333309Z             ownerId == _ownerId && generation == 9,
2026-11-30T03:21:17.5333570Z         rpc: (functionName, parameters) async {
2026-11-30T03:21:17.5333840Z           final request = Map<String, Object?>.from(
2026-11-30T03:21:17.5334091Z             parameters['p_request']! as Map,
2026-11-30T03:21:17.5334317Z           );
2026-11-30T03:21:17.5334492Z           requests.add(request);
2026-11-30T03:21:17.5334718Z           if (requests.length == 1) {
2026-11-30T03:21:17.5334974Z             throw StateError('private-token-detail');
2026-11-30T03:21:17.5335207Z           }
2026-11-30T03:21:17.5335380Z           return _receiptFor(request);
2026-11-30T03:21:17.5335597Z         },
2026-11-30T03:21:17.5335752Z       );
2026-11-30T03:21:17.5335915Z       await _mount(
2026-11-30T03:21:17.5336089Z         tester,
2026-11-30T03:21:17.5336291Z         _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5336539Z         readySession: readySession,
2026-11-30T03:21:17.5336764Z         journalOverride: journal,
2026-11-30T03:21:17.5336965Z       );
2026-11-30T03:21:17.5337138Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5337275Z 
2026-11-30T03:21:17.5337441Z       final retry = find.byKey(Key('pending-quiz-retry-${attempt.eventId}'));
2026-11-30T03:21:17.5337756Z       await tester.tap(retry);
2026-11-30T03:21:17.5337970Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5338114Z 
2026-11-30T03:21:17.5338228Z       expect(requests, hasLength(1));
2026-11-30T03:21:17.5338448Z       expect(
2026-11-30T03:21:17.5338791Z         find.text('Không thể kết nối để đồng bộ kết quả kiểm tra.'),
2026-11-30T03:21:17.5339103Z         findsOneWidget,
2026-11-30T03:21:17.5339295Z       );
2026-11-30T03:21:17.5339540Z       expect(find.textContaining('private-token-detail'), findsNothing);
2026-11-30T03:21:17.5339922Z       expect(journal.records[_ownerId]?[attempt.eventId], same(attempt));
2026-11-30T03:21:17.5340274Z       expect(retry, findsOneWidget);
2026-11-30T03:21:17.5340492Z 
2026-11-30T03:21:17.5340598Z       await tester.tap(retry);
2026-11-30T03:21:17.5341017Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5341224Z 
2026-11-30T03:21:17.5341348Z       expect(requests, hasLength(2));
2026-11-30T03:21:17.5341695Z       expect(requests[1], equals(requests[0]));
2026-11-30T03:21:17.5342095Z       expect(requests[1]['event_id'], attempt.eventId);
2026-11-30T03:21:17.5342668Z       expect(journal.records[_ownerId], isEmpty);
2026-11-30T03:21:17.5343220Z       expect(find.byKey(const Key('pending-quiz-success')), findsOneWidget);
2026-11-30T03:21:17.5343672Z     },
2026-11-30T03:21:17.5343885Z   );
2026-11-30T03:21:17.5344012Z 
2026-11-30T03:21:17.5344125Z   testWidgets(
2026-11-30T03:21:17.5344495Z     'late pending response after session change is not acknowledged',
2026-11-30T03:21:17.5344987Z     (tester) async {
2026-11-30T03:21:17.5345479Z       final journal = _MemoryQuizAttemptJournal();
2026-11-30T03:21:17.5345864Z       final attempt = _pendingAttempt(104);
2026-11-30T03:21:17.5346243Z       journal.records[_ownerId] = {attempt.eventId: attempt};
2026-11-30T03:21:17.5346537Z       final response = Completer<Object?>();
2026-11-30T03:21:17.5346778Z       var current = true;
2026-11-30T03:21:17.5346987Z       Map<String, Object?>? capturedRequest;
2026-11-30T03:21:17.5347249Z       final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5347498Z         ownerId: _ownerId,
2026-11-30T03:21:17.5347695Z         generation: 10,
2026-11-30T03:21:17.5347904Z         isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5348170Z             current && ownerId == _ownerId && generation == 10,
2026-11-30T03:21:17.5348446Z         rpc: (functionName, parameters) {
2026-11-30T03:21:17.5348711Z           capturedRequest = Map<String, Object?>.from(
2026-11-30T03:21:17.5348978Z             parameters['p_request']! as Map,
2026-11-30T03:21:17.5349201Z           );
2026-11-30T03:21:17.5349521Z           return response.future;
2026-11-30T03:21:17.5349725Z         },
2026-11-30T03:21:17.5349891Z       );
2026-11-30T03:21:17.5350052Z       await _mount(
2026-11-30T03:21:17.5350223Z         tester,
2026-11-30T03:21:17.5350435Z         _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5350688Z         readySession: readySession,
2026-11-30T03:21:17.5351137Z         journalOverride: journal,
2026-11-30T03:21:17.5351338Z       );
2026-11-30T03:21:17.5351510Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5351661Z 
2026-11-30T03:21:17.5351742Z       await tester.tap(
2026-11-30T03:21:17.5351985Z         find.byKey(Key('pending-quiz-retry-${attempt.eventId}')),
2026-11-30T03:21:17.5352251Z       );
2026-11-30T03:21:17.5352419Z       await tester.pump();
2026-11-30T03:21:17.5352710Z       expect(find.byKey(Key('pending-quiz-retry-progress')), findsOneWidget);
2026-11-30T03:21:17.5352947Z 
2026-11-30T03:21:17.5353022Z       current = false;
2026-11-30T03:21:17.5353246Z       response.complete(_receiptFor(capturedRequest!));
2026-11-30T03:21:17.5353517Z       await tester.pumpAndSettle();
2026-11-30T03:21:17.5353653Z 
2026-11-30T03:21:17.5353809Z       expect(journal.records[_ownerId]?[attempt.eventId], same(attempt));
2026-11-30T03:21:17.5354175Z       expect(find.byKey(const Key('pending-quiz-success')), findsNothing);
2026-11-30T03:21:17.5354542Z       expect(find.byKey(const Key('quiz-saved-receipt')), findsNothing);
2026-11-30T03:21:17.5354819Z     },
2026-11-30T03:21:17.5354968Z   );
2026-11-30T03:21:17.5355061Z 
2026-11-30T03:21:17.5355238Z   testWidgets('pending journal read failure is redacted and can be retried', (
2026-11-30T03:21:17.5355540Z     tester,
2026-11-30T03:21:17.5355691Z   ) async {
2026-11-30T03:21:17.5355911Z     final journal = _MemoryQuizAttemptJournal()..failLoad = true;
2026-11-30T03:21:17.5356215Z     final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5356465Z       ownerId: _ownerId,
2026-11-30T03:21:17.5356658Z       generation: 11,
2026-11-30T03:21:17.5356851Z       isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5357099Z           ownerId == _ownerId && generation == 11,
2026-11-30T03:21:17.5357379Z       rpc: (_, _) async => throw StateError('unexpected-rpc'),
2026-11-30T03:21:17.5357643Z     );
2026-11-30T03:21:17.5357800Z     await _mount(
2026-11-30T03:21:17.5357965Z       tester,
2026-11-30T03:21:17.5358168Z       _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5358418Z       readySession: readySession,
2026-11-30T03:21:17.5358753Z       journalOverride: journal,
2026-11-30T03:21:17.5358959Z     );
2026-11-30T03:21:17.5359132Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5359270Z 
2026-11-30T03:21:17.5359439Z     expect(find.byKey(const Key('pending-quiz-load-error')), findsOneWidget);
2026-11-30T03:21:17.5359821Z     expect(find.textContaining('private-token-detail'), findsNothing);
2026-11-30T03:21:17.5360185Z     expect(find.byKey(const Key('pending-quiz-load-retry')), findsOneWidget);
2026-11-30T03:21:17.5360415Z 
2026-11-30T03:21:17.5360502Z     journal.failLoad = false;
2026-11-30T03:21:17.5360936Z     await tester.tap(find.byKey(const Key('pending-quiz-load-retry')));
2026-11-30T03:21:17.5361252Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5361391Z 
2026-11-30T03:21:17.5361548Z     expect(find.byKey(const Key('pending-quiz-empty')), findsOneWidget);
2026-11-30T03:21:17.5361856Z     expect(tester.takeException(), isNull);
2026-11-30T03:21:17.5362080Z   });
2026-11-30T03:21:17.5362164Z 
2026-11-30T03:21:17.5362332Z   testWidgets('pending recovery panel fits 320px at 200 percent text', (
2026-11-30T03:21:17.5362627Z     tester,
2026-11-30T03:21:17.5362795Z   ) async {
2026-11-30T03:21:17.5363038Z     tester.platformDispatcher.textScaleFactorTestValue = 2;
2026-11-30T03:21:17.5363435Z     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
2026-11-30T03:21:17.5363802Z     final journal = _MemoryQuizAttemptJournal();
2026-11-30T03:21:17.5364171Z     final attempt = _pendingAttempt(105);
2026-11-30T03:21:17.5364444Z     journal.records[_ownerId] = {attempt.eventId: attempt};
2026-11-30T03:21:17.5364738Z     final readySession = CapturedReadyQuizSession(
2026-11-30T03:21:17.5364991Z       ownerId: _ownerId,
2026-11-30T03:21:17.5365185Z       generation: 12,
2026-11-30T03:21:17.5365380Z       isCurrent: (ownerId, generation) =>
2026-11-30T03:21:17.5365627Z           ownerId == _ownerId && generation == 12,
2026-11-30T03:21:17.5365907Z       rpc: (_, _) async => throw StateError('unexpected-rpc'),
2026-11-30T03:21:17.5366163Z     );
2026-11-30T03:21:17.5366322Z     await _mount(
2026-11-30T03:21:17.5366489Z       tester,
2026-11-30T03:21:17.5366694Z       _MemoryQuizRepository((_) async => _entries),
2026-11-30T03:21:17.5366944Z       readySession: readySession,
2026-11-30T03:21:17.5367159Z       journalOverride: journal,
2026-11-30T03:21:17.5367371Z       size: const Size(320, 640),
2026-11-30T03:21:17.5367561Z     );
2026-11-30T03:21:17.5367741Z     await tester.pumpAndSettle();
2026-11-30T03:21:17.5367881Z 
2026-11-30T03:21:17.5367955Z     expect(
2026-11-30T03:21:17.5368172Z       find.byKey(Key('pending-quiz-retry-${attempt.eventId}')),
2026-11-30T03:21:17.5368448Z       findsOneWidget,
2026-11-30T03:21:17.5368621Z     );
2026-11-30T03:21:17.5368788Z     expect(tester.takeException(), isNull);
2026-11-30T03:21:17.5369014Z   });
2026-11-30T03:21:17.5369168Z }
2026-11-30T03:21:17.5369346Z Formatted 1 file (1 changed) in 0.29 seconds.
2026-11-30T03:21:17.5369714Z 