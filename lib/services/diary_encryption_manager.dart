import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';

class DiaryEncryptionManager {
  static const String _keyName = 'diary_encryption_key';
  static const String _pinKey = 'diary_user_pin';
  static const String _boxName = 'encrypted_diary';

  // Отримати або створити ключ шифрування
  Future<List<int>> _getOrCreateKey() async {
    final prefs = await SharedPreferences.getInstance();
    final keyString = prefs.getString(_keyName);

    if (keyString != null) {
      return base64Decode(keyString);
    }

    final key = Hive.generateSecureKey();
    await prefs.setString(_keyName, base64Encode(key));
    return key;
  }

  // Ініціалізація та відкриття зашифрованого box
  Future<Box<DiaryEntry>> openEncryptedBox() async {
    try {
      if (Hive.isBoxOpen(_boxName)) {
        return Hive.box<DiaryEntry>(_boxName);
      }
      final encryptionKey = await _getOrCreateKey();
      return await Hive.openBox<DiaryEntry>(
        _boxName,
        encryptionCipher: HiveAesCipher(encryptionKey),
      );
    } catch (e) {
      print('Помилка відкриття зашифрованого сховища: $e');
      rethrow;
    }
  }

  // Зміна ключа шифрування (re-encrypt)
  Future<void> changeEncryptionKey() async {
    try {
      final box = await openEncryptedBox();
      final allEntries = box.values.toList();

      final newKey = Hive.generateSecureKey();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyName, base64Encode(newKey));

      await box.close();
      await Hive.deleteBoxFromDisk(_boxName);

      final newBox = await Hive.openBox<DiaryEntry>(
        _boxName,
        encryptionCipher: HiveAesCipher(newKey),
      );
      await newBox.addAll(allEntries);
    } catch (e) {
      print('Помилка перешифрування: $e');
    }
  }

  // Перевірка та збереження PIN-коду для входу
  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_pinKey);
  }

  Future<void> savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pin);
  }

  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) == pin;
  }

  // Видалення всіх даних та ключа
  Future<void> deleteAllData() async {
    if (Hive.isBoxOpen(_boxName)) {
      await Hive.box<DiaryEntry>(_boxName).clear();
      await Hive.box<DiaryEntry>(_boxName).close();
    }
    await Hive.deleteBoxFromDisk(_boxName);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyName);
  }
}
