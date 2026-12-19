import 'package:flutter/material.dart';
import '../repositories/diary_repository.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  String _moodLabel(String mood) {
    const labels = {
      'happy': '😊 Радість',
      'excited': '🤩 Захоплення',
      'neutral': '😐 Спокій',
      'sad': '😢 Сум',
    };
    return labels[mood] ?? mood;
  }

  @override
  Widget build(BuildContext context) {
    final repo = DiaryRepository();
    final total = repo.getAllEntries().length;
    final streak = repo.getCurrentStreak();
    final moodStats = repo.getMoodStatistics();
    final topTags = repo.getTopTags(5);
    final monthlyStats = repo.getMonthlyStatistics();
    final now = DateTime.now();
    final calendar = repo.getActivityCalendar(now);
    final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);

    return Scaffold(
      appBar: AppBar(title: const Text('Аналітика щоденника')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text('$total', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        const Text('Усього записів'),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text('$streak дн.', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                        const Text('Послідовних днів'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Графік настрою:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (moodStats.isEmpty)
            const Text('Немає даних для відображення')
          else
            ...moodStats.entries.map((e) {
              final ratio = total > 0 ? e.value / total : 0.0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_moodLabel(e.key)),
                        Text('${e.value} (${(ratio * 100).round()}%)'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: ratio, minHeight: 8),
                  ],
                ),
              );
            }),
          const Divider(height: 28),
          const Text('Найчастіші теги:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: topTags.entries
                .map((t) => Chip(label: Text('#${t.key} (${t.value})')))
                .toList(),
          ),
          const Divider(height: 28),
          Text('Календар активності (${now.month.toString().padLeft(2, '0')}.${now.year}):',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: daysInMonth,
            itemBuilder: (context, index) {
              final day = index + 1;
              final count = calendar[day] ?? 0;
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: count > 0 ? Colors.deepPurple.shade200 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontWeight: count > 0 ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              );
            },
          ),
          const Divider(height: 28),
          const Text('Статистика по місяцях:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...monthlyStats.entries.map((m) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(m.key),
                trailing: Text('${m.value} записів'),
              )),
        ],
      ),
    );
  }
}
