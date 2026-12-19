import 'package:hive/hive.dart';

part 'diary_entry.g.dart';

@HiveType(typeId: 2)
class DiaryEntry extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  String content;

  @HiveField(2)
  DateTime date;

  @HiveField(3)
  String mood; // 'happy', 'sad', 'neutral', 'excited'

  @HiveField(4)
  List<String> tags;

  DiaryEntry({
    required this.title,
    required this.content,
    required this.date,
    required this.mood,
    required this.tags,
  });
}
