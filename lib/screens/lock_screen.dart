import 'package:flutter/material.dart';
import '../services/diary_encryption_manager.dart';
import 'diary_home_screen.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _manager = DiaryEncryptionManager();
  final _pinController = TextEditingController();
  bool _isPinSet = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _checkPinStatus();
  }

  Future<void> _checkPinStatus() async {
    final exists = await _manager.hasPin();
    setState(() {
      _isPinSet = exists;
      _loading = false;
    });
  }

  Future<void> _submitPin() async {
    final pin = _pinController.text.trim();
    if (pin.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN-код має містити щонайменше 4 цифри')),
      );
      return;
    }

    if (!_isPinSet) {
      await _manager.savePin(pin);
    } else {
      final valid = await _manager.verifyPin(pin);
      if (!valid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Невірний PIN-код')),
        );
        return;
      }
    }

    await _manager.openEncryptedBox();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DiaryHomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text(
                _isPinSet ? 'Введіть PIN-код' : 'Створіть PIN-код для щоденника',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Дані захищено шифруванням Hive AES-256',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, letterSpacing: 6),
                decoration: const InputDecoration(
                  hintText: '••••',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _submitPin(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitPin,
                  icon: const Icon(Icons.vpn_key),
                  label: Text(_isPinSet ? 'Розблокувати' : 'Зберегти та увійти'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
