import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/presentation/home_screen.dart';
import '../features/kanji/presentation/kanji_capture_screen.dart';
import '../features/quiz/application/vocabulary_quiz_provider.dart';
import '../features/quiz/presentation/grammar_quiz_screen.dart';
import '../features/quiz/presentation/progress_screen.dart';
import '../features/quiz/presentation/vocabulary_quiz_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/study/presentation/study_screen.dart';
import '../shared/widgets/feature_preview_screen.dart';
import 'app_shell.dart';

const previewRoutes = <String, ({String title, String description})>{
  '/vocabulary': (
    title: 'Từ vựng',
    description: 'Hán tự, cách đọc và nghĩa tiếng Việt.',
  ),
  '/srs': (
    title: 'Ôn tập SRS',
    description: 'Ôn đúng thời điểm để ghi nhớ lâu hơn.',
  ),
  '/listening': (
    title: 'Nghe và đọc',
    description: 'Luyện hiểu tiếng Nhật trong ngữ cảnh.',
  ),
  '/ai': (
    title: 'Trợ lý AI',
    description: 'Giải thích và sửa câu ở trình độ N5–N4.',
  ),
  '/conversation': (
    title: 'Hội thoại AI',
    description: 'Luyện hội thoại theo tình huống.',
  ),
  '/auth': (
    title: 'Tài khoản',
    description: 'Đăng nhập và đồng bộ sẽ có khi tích hợp Supabase.',
  ),
};

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(path: state.uri.path, child: child);
        },
        routes: [
          GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          GoRoute(
            path: '/study',
            builder: (context, state) => const StudyScreen(),
          ),
          GoRoute(
            path: '/grammar',
            builder: (context, state) => const GrammarQuizScreen(),
          ),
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
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/kanji',
            builder: (context, state) => const KanjiCaptureScreen(),
          ),
          for (final entry in previewRoutes.entries)
            GoRoute(
              path: entry.key,
              builder: (context, state) => FeaturePreviewScreen(
                title: entry.value.title,
                description: entry.value.description,
              ),
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) => AppShell(
      path: state.uri.path,
      child: const FeaturePreviewScreen(
        title: 'Không tìm thấy trang',
        description: 'Đường dẫn này chưa tồn tại. Hãy quay lại các phần học.',
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});
