import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  // Настройки
  int _selectedDuration = 25; // Минуты по умолчанию
  bool _isSessionActive = false;
  int _secondsRemaining = 0;
  Timer? _timer;
  
  // Для Supabase
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // Подписываемся на события жизненного цикла (сворачивание)
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    WakelockPlus.disable(); // Выключаем "не гаснуть экран"
    super.dispose();
  }

  // Самая важная часть для диплома: ОТСЛЕЖИВАНИЕ СВОРАЧИВАНИЯ
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isSessionActive) {
      if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
        // Приложение свернули или ушли в другое окно
        _failSession("Вы свернули приложение! Фокус нарушен.");
      }
    }
  }

  void _startSession() async {
    setState(() {
      _isSessionActive = true;
      _secondsRemaining = _selectedDuration * 60;
    });

    // Включаем, чтобы экран не гас
    await WakelockPlus.enable();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        _completeSession();
      }
    });
  }

  void _failSession(String reason) async {
    _timer?.cancel();
    await WakelockPlus.disable();

    // Сохраняем провал в БД
    await _supabase.from('focus_sessions').insert({
      'user_id': _supabase.auth.currentUser!.id,
      'duration_minutes': _selectedDuration,
      'status': 'failed',
    });

    if (mounted) {
      setState(() {
        _isSessionActive = false;
      });
      
      // Показываем диалог
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Провал! ❌"),
          content: Text("$reason\n\nШтраф: -10 Здоровья"),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("ОК"))],
        ),
      );
    }
  }

  void _completeSession() async {
    _timer?.cancel();
    await WakelockPlus.disable();

    // Сохраняем успех в БД
    await _supabase.from('focus_sessions').insert({
      'user_id': _supabase.auth.currentUser!.id,
      'duration_minutes': _selectedDuration,
      'status': 'success',
    });

    // Начисляем XP (например 5 XP за минуту)
    // Тут можно вызвать RPC функцию, но пока сделаем просто insert
    // (В идеале надо делать через Postgres function, но для MVP сойдет)
    
    if (mounted) {
      setState(() {
        _isSessionActive = false;
      });

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Успех! 🎉"),
          content: Text("Вы продержались $_selectedDuration минут.\n\nНаграда: +${_selectedDuration * 5} XP"),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Круто!"))],
        ),
      );
    }
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Режим Фокуса")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isSessionActive) ...[
              const Icon(Icons.timer, size: 100, color: Colors.deepPurple),
              const SizedBox(height: 20),
              const Text("Выберите время фокуса:", style: TextStyle(fontSize: 18)),
              Slider(
                value: _selectedDuration.toDouble(),
                min: 5,
                max: 60,
                divisions: 11,
                label: "$_selectedDuration мин",
                onChanged: (val) => setState(() => _selectedDuration = val.toInt()),
              ),
              Text("$_selectedDuration минут", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _startSession,
                icon: const Icon(Icons.play_arrow),
                label: const Text("НАЧАТЬ (Не сворачивать!)"),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ] else ...[
              SizedBox(
                width: 200,
                height: 200,
                child: CircularProgressIndicator(
                  value: 1 - (_secondsRemaining / (_selectedDuration * 60)),
                  strokeWidth: 10,
                  backgroundColor: Colors.grey[300],
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(height: 30),
              Text(
                _formatTime(_secondsRemaining),
                style: const TextStyle(fontSize: 60, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              const Text("Не сворачивайте приложение!", style: TextStyle(color: Colors.red)),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => _failSession("Вы сдались."),
                child: const Text("Сдаться"),
              )
            ],
          ],
        ),
      ),
    );
  }
}