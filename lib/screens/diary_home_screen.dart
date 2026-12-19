import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/diary_entry.dart';
import '../repositories/diary_repository.dart';
import '../services/diary_encryption_manager.dart';
import 'analytics_screen.dart';

class DiaryHomeScreen extends StatefulWidget {
  const DiaryHomeScreen({super.key});

  @override
  State<DiaryHomeScreen> createState() => _DiaryHomeScreenState();
}

class _DiaryHomeScreenState extends State<DiaryHomeScreen> {
  final _repo = DiaryRepository();
  final _encryptionManager = DiaryEncryptionManager();

  String _searchQuery = '';
  String _periodFilter = 'all'; // 'all', 'week', 'month'

  String _moodEmoji(String mood) {
    const map = {
      'happy': '😊',
      'excited': '🤩',
      'neutral': '😐',
      'sad': '😢',
    };
    return map[mood] ?? '📝';
  }

  void _showEntryDialog({DiaryEntry? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final tagsCtrl = TextEditingController(text: existing?.tags.join(', ') ?? '');
    String mood = existing?.mood ?? 'happy';

    final moods = {
      'happy': '😊 Радість',
      'excited': '🤩 Захоплення',
      'neutral': '😐 Спокій',
      'sad': '😢 Сум',
    };

    void insertFormat(String marker) {
      contentCtrl.text = '${contentCtrl.text} $markerтекст$marker';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Новий зашифрований запис' : 'Редагувати запис'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Заголовок'),
                ),
                const SizedBox(height: 8),
                // Панель швидкого форматування тексту
                Row(
                  children: [
                    ActionChip(
                      label: const Text('B', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () => insertFormat('**'),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('I', style: TextStyle(fontStyle: FontStyle.italic)),
                      onPressed: () => insertFormat('_'),
                    ),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('• Список'),
                      onPressed: () {
                        contentCtrl.text = '${contentCtrl.text}\n• ';
                      },
                    ),
                  ],
                ),
                TextField(
                  controller: contentCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Текст запису'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: tagsCtrl,
                  decoration: const InputDecoration(labelText: 'Теги (через кому)'),
                ),
                const SizedBox(height: 12),
                const Text('Настрій:', style: TextStyle(fontWeight: FontWeight.bold)),
                Wrap(
                  spacing: 6,
                  children: moods.entries.map((m) {
                    return ChoiceChip(
                      label: Text(m.value),
                      selected: mood == m.key,
                      onSelected: (_) => setDialogState(() => mood = m.key),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final content = contentCtrl.text.trim();
                if (title.isEmpty || content.isEmpty) return;

                final tags = tagsCtrl.text
                    .split(',')
                    .map((t) => t.trim())
                    .where((t) => t.isNotEmpty)
                    .toList();

                if (existing == null) {
                  await _repo.addEntry(DiaryEntry(
                    title: title,
                    content: content,
                    date: DateTime.now(),
                    mood: mood,
                    tags: tags,
                  ));
                } else {
                  existing.title = title;
                  existing.content = content;
                  existing.mood = mood;
                  existing.tags = tags;
                  await _repo.updateEntry(existing);
                }

                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Зберегти'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$d.$m.${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box<DiaryEntry>('encrypted_diary');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Encrypted Diary'),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'Аналітика',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.key),
            tooltip: 'Змінити ключ шифрування',
            onPressed: () async {
              await _encryptionManager.changeEncryptionKey();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Базу перешифровано новим AES-ключем')),
              );
              setState(() {});
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Пошук записів...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('Усі')),
                ButtonSegment(value: 'week', label: Text('За тиждень')),
                ButtonSegment(value: 'month', label: Text('За місяць')),
              ],
              selected: {_periodFilter},
              onSelectionChanged: (sel) => setState(() => _periodFilter = sel.first),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: box.listenable(),
              builder: (context, Box<DiaryEntry> b, _) {
                final now = DateTime.now();
                List<DiaryEntry> entries;

                if (_periodFilter == 'week') {
                  entries = _repo.getEntriesForPeriod(
                    now.subtract(const Duration(days: 7)),
                    now.add(const Duration(days: 1)),
                  );
                } else if (_periodFilter == 'month') {
                  entries = _repo.getEntriesForPeriod(
                    now.subtract(const Duration(days: 30)),
                    now.add(const Duration(days: 1)),
                  );
                } else {
                  entries = _repo.getAllEntries();
                }

                if (_searchQuery.trim().isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  entries = entries
                      .where((e) =>
                          e.title.toLowerCase().contains(q) ||
                          e.content.toLowerCase().contains(q))
                      .toList();
                }

                if (entries.isEmpty) {
                  return const Center(child: Text('Записів немає. Натисніть + щоб створити.'));
                }

                return ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      child: ListTile(
                        onTap: () => _showEntryDialog(existing: entry),
                        leading: Text(_moodEmoji(entry.mood), style: const TextStyle(fontSize: 28)),
                        title: Text(entry.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(entry.content, maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(_formatDate(entry.date), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            if (entry.tags.isNotEmpty)
                              Wrap(
                                spacing: 4,
                                children: entry.tags
                                    .map((t) => Chip(
                                          label: Text('#$t', style: const TextStyle(fontSize: 11)),
                                          visualDensity: VisualDensity.compact,
                                        ))
                                    .toList(),
                              ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _repo.deleteEntry(entry),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showEntryDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
