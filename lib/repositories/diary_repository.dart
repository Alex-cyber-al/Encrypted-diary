import 'package:hive_flutter/hive_flutter.dart';
import '../models/diary_entry.dart';

class DiaryRepository {
  Box<DiaryEntry> _getBox() => Hive.box<DiaryEntry>('encrypted_diary');

  // CREATE
  Future<void> addEntry(DiaryEntry entry) async {
    try {
      await _getBox().add(entry);
    } catch (e) {
      print('Помилка додавання запису: $e');
    }
  }

  // READ
  List<DiaryEntry> getAllEntries() {
    return _getBox().values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  // Фільтр за період (тиждень / місяць / усе)
  List<DiaryEntry> getEntriesForPeriod(DateTime start, DateTime end) {
    return _getBox()
        .values
        .where((e) => e.date.isAfter(start) && e.date.isBefore(end))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  // UPDATE
  Future<void> updateEntry(DiaryEntry entry) async {
    try {
      await entry.save();
    } catch (e) {
      print('Помилка оновлення запису: $e');
    }
  }

  // DELETE
  Future<void> deleteEntry(DiaryEntry entry) async {
    try {
      await entry.delete();
    } catch (e) {
      print('Помилка видалення запису: $e');
    }
  }

  // АНАЛІТИКА: Підрахунок за настроєм
  Map<String, int> getMoodStatistics() {
    final entries = getAllEntries();
    final moodCount = <String, int>{};
    for (final entry in entries) {
      moodCount[entry.mood] = (moodCount[entry.mood] ?? 0) + 1;
    }
    return moodCount;
  }

  // АНАЛІТИКА: Найчастіші теги
  Map<String, int> getTopTags(int limit) {
    final entries = getAllEntries();
    final tagCount = <String, int>{};
    for (final entry in entries) {
      for (final tag in entry.tags) {
        tagCount[tag] = (tagCount[tag] ?? 0) + 1;
      }
    }
    final sorted = tagCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(limit));
  }

  // АНАЛІТИКА: Календар активності за поточний місяць
  Map<int, int> getActivityCalendar(DateTime month) {
    final entries = getAllEntries();
    final calendar = <int, int>{};
    for (final entry in entries) {
      if (entry.date.month == month.month && entry.date.year == month.year) {
        calendar[entry.date.day] = (calendar[entry.date.day] ?? 0) + 1;
      }
    }
    return calendar;
  }

  // АНАЛІТИКА: Статистика по місяцях
  Map<String, int> getMonthlyStatistics() {
    final entries = getAllEntries();
    final monthly = <String, int>{};
    for (final entry in entries) {
      final key = '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}';
      monthly[key] = (monthly[key] ?? 0) + 1;
    }
    return monthly;
  }

  // АНАЛІТИКА: Послідовні дні (Streak)
  int getCurrentStreak() {
    final entries = getAllEntries();
    if (entries.isEmpty) return 0;

    int streak = 0;
    DateTime checkDate = DateTime.now();

    for (final entry in entries) {
      final entryDay = DateTime(entry.date.year, entry.date.month, entry.date.day);
      final targetDay = DateTime(checkDate.year, checkDate.month, checkDate.day);

      if (entryDay == targetDay) {
        if (streak == 0) streak = 1;
      } else if (entryDay == targetDay.subtract(const Duration(days: 1))) {
        streak++;
        checkDate = entryDay;
      } else if (entryDay.isBefore(targetDay.subtract(const Duration(days: 1)))) {
        break;
      }
    }
    return streak;
  }
}
