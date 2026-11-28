import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_body.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        const PageHeading(
          title: 'Tiến độ học tập',
          subtitle:
              'Lịch sử và điểm cần ôn sẽ xuất hiện khi dữ liệu được lưu theo tài khoản.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.insights_outlined, size: 36),
                const SizedBox(height: 12),
                Text(
                  'Chưa có lịch sử học tập được lưu',
                  key: const Key('progress-no-history'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bài kiểm tra từ vựng hiện chỉ giữ câu trả lời trong bộ nhớ '
                  'của lượt đang mở. Rời trang hoặc khởi động lại sẽ mất kết quả.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Vì chưa có dữ liệu được lưu, trang này không hiển thị '
                  'điểm số, số câu đã luyện, điểm yếu hay trạng thái mastery '
                  'giả lập.',
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('progress-quiz-cta'),
                  onPressed: () => context.go('/quiz'),
                  icon: const Icon(Icons.quiz_outlined),
                  label: const Text('Làm bài kiểm tra từ vựng'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Lịch sử quiz chỉ được hiển thị sau khi kho attempt bền vững và '
          'quyền sở hữu theo phiên đăng nhập được tích hợp.',
        ),
      ],
    );
  }
}
