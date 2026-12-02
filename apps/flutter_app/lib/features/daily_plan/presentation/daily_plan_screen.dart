import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/page_body.dart';
import '../application/daily_plan_provider.dart';
import '../data/daily_plan_repository.dart';
import '../domain/daily_plan.dart';
import 'study_session_recorder.dart';

class DailyPlanScreen extends ConsumerWidget {
  const DailyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(dailyPlanRepositoryProvider);
    final date = ref.watch(profileDailyPlanDateProvider);
    final content = repository == null
        ? const _DailyPlanState(
            icon: Icons.lock_outline,
            title: 'Chưa kết nối tài khoản học tập',
            message:
                'Kế hoạch cá nhân chỉ xuất hiện sau khi kết nối phiên đăng nhập '
                'được xác minh. Bản xem trước không tạo dữ liệu học.',
          )
        : !repository.isCurrent
        ? const _DailyPlanState(
            icon: Icons.lock_outline,
            title: 'Phiên đăng nhập đã thay đổi',
            message:
                'Dữ liệu kế hoạch của phiên cũ không còn được hiển thị. '
                'Hãy kết nối lại phiên đã xác minh.',
          )
        : date == null
        ? const _DailyPlanState(
            icon: Icons.calendar_today_outlined,
            title: 'Chưa có ngày kế hoạch từ hồ sơ',
            message:
                'Ngày kế hoạch phải do hồ sơ cung cấp. Ứng dụng không tự lấy '
                'ngày hoặc múi giờ của thiết bị để thay thế.',
          )
        : ref
              .watch(dailyPlanProvider)
              .when(
                loading: () => const _DailyPlanLoading(),
                error: (error, stackTrace) => _DailyPlanError(
                  error: error,
                  onRetry: () => ref.invalidate(dailyPlanProvider),
                ),
                data: (plan) => _DailyPlanContent(
                  plan: plan,
                  repository: repository,
                  date: date,
                ),
              );

    return PageBody(
      children: [
        const PageHeading(
          title: 'Kế hoạch hằng ngày',
          subtitle: 'Bảy phần học theo ngày địa phương trong hồ sơ của bạn.',
        ),
        content,
      ],
    );
  }
}

class _DailyPlanLoading extends StatelessWidget {
  const _DailyPlanLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: CircularProgressIndicator(
          semanticsLabel: 'Đang tải kế hoạch học tập',
        ),
      ),
    );
  }
}

class _DailyPlanError extends StatelessWidget {
  const _DailyPlanError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final capturedError = error;
    DailyPlanFailure? failure;
    if (capturedError is DailyPlanFailure) {
      failure = capturedError;
    }
    if (failure?.code == DailyPlanErrorCode.notFound) {
      return _DailyPlanState(
        icon: Icons.event_busy_outlined,
        title: 'Chưa có kế hoạch cho ngày này',
        message:
            'Hồ sơ chưa sẵn sàng để tạo kế hoạch. Hãy kiểm tra lại phiên và thử tải thủ công.',
        onRetry: onRetry,
      );
    }
    final unauthorized = failure?.code == DailyPlanErrorCode.unauthorized;
    final retryable = failure == null || failure.retryable;
    return _DailyPlanState(
      icon: unauthorized ? Icons.lock_outline : Icons.cloud_off_outlined,
      title: unauthorized
          ? 'Phiên đăng nhập không còn hợp lệ'
          : 'Không tải được kế hoạch',
      message:
          failure?.messageVi ??
          'Chưa thể tải kế hoạch học tập. Vui lòng thử lại sau.',
      onRetry: retryable ? onRetry : null,
    );
  }
}

class _DailyPlanState extends StatelessWidget {
  const _DailyPlanState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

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
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(message),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyPlanContent extends StatelessWidget {
  const _DailyPlanContent({
    required this.plan,
    required this.repository,
    required this.date,
  });

  final DailyPlan plan;
  final DailyPlanRepository repository;
  final DailyPlanDate date;

  @override
  Widget build(BuildContext context) {
    final ratio = (plan.completedMinutes / plan.targetMinutes)
        .clamp(0.0, 1.0)
        .toDouble();
    final overTarget = plan.completedMinutes > plan.targetMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ngày ${plan.date.value}'),
                const SizedBox(height: 8),
                Text(
                  '${plan.completedMinutes} / ${plan.targetMinutes} phút đã hoàn thành',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Semantics(
                  label: 'Tiến độ kế hoạch học tập',
                  value:
                      '${plan.completedMinutes} trên ${plan.targetMinutes} phút',
                  child: LinearProgressIndicator(value: ratio),
                ),
                if (overTarget) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Đã vượt mục tiêu ${plan.completedMinutes - plan.targetMinutes} phút. '
                    'Số liệu máy chủ được giữ nguyên.',
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Tiến độ lấy từ máy chủ. Buổi học chỉ được ghi nhận sau khi '
                  'người dùng kết thúc và máy chủ xác nhận.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        DailyPlanSessionRecorder(
          repository: repository,
          date: date,
          availableAreas: [
            for (final block in plan.blocks)
              if (block.status != DailyPlanStatus.blocked) block.area,
          ],
        ),
        const SizedBox(height: 16),
        Text('Bảy phần học', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final block in plan.blocks) _DailyPlanBlockCard(block: block),
      ],
    );
  }
}

class _DailyPlanBlockCard extends StatelessWidget {
  const _DailyPlanBlockCard({required this.block});

  final DailyPlanBlock block;

  @override
  Widget build(BuildContext context) {
    final status = _statusLabel(block.status);
    final items = block.itemCount == 0
        ? 'Chưa có mục khả dụng'
        : '${block.itemCount} mục';
    return Semantics(
      label:
          '${_areaLabel(block.area)}, ${block.plannedMinutes} phút, $status, $items',
      child: Card(
        child: ListTile(
          leading: Icon(_areaIcon(block.area)),
          title: Text(_areaLabel(block.area)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${block.plannedMinutes} phút · $items'),
              Text('Trạng thái: $status'),
            ],
          ),
        ),
      ),
    );
  }
}

String _areaLabel(DailyPlanArea area) => switch (area) {
  DailyPlanArea.srs => 'Ôn tập SRS',
  DailyPlanArea.vocabulary => 'Từ vựng',
  DailyPlanArea.kanji => 'Kanji',
  DailyPlanArea.grammar => 'Ngữ pháp',
  DailyPlanArea.listeningReading => 'Nghe và đọc',
  DailyPlanArea.aiConversation => 'Hội thoại AI',
  DailyPlanArea.quizReview => 'Ôn tập kiểm tra',
};

IconData _areaIcon(DailyPlanArea area) => switch (area) {
  DailyPlanArea.srs => Icons.repeat,
  DailyPlanArea.vocabulary => Icons.translate,
  DailyPlanArea.kanji => Icons.draw_outlined,
  DailyPlanArea.grammar => Icons.menu_book_outlined,
  DailyPlanArea.listeningReading => Icons.headphones,
  DailyPlanArea.aiConversation => Icons.chat_bubble_outline,
  DailyPlanArea.quizReview => Icons.quiz,
};

String _statusLabel(DailyPlanStatus status) => switch (status) {
  DailyPlanStatus.ready => 'Sẵn sàng',
  DailyPlanStatus.inProgress => 'Đang học',
  DailyPlanStatus.done => 'Hoàn thành',
  DailyPlanStatus.blocked => 'Chưa khả dụng',
};
