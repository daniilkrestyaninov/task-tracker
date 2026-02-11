import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:google_fonts/google_fonts.dart';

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

  // --- ИСПРАВЛЕННАЯ ФУНКЦИЯ ПРОВАЛА ---
  void _failSession(String reason) async {
    _timer?.cancel();
    await WakelockPlus.disable();

    final userId = _supabase.auth.currentUser!.id;

    try {
      // 1. Сохраняем провал в историю
      await _supabase.from('focus_sessions').insert({
        'user_id': userId,
        'duration_minutes': _selectedDuration,
        'status': 'failed',
      });

      // 2. СПИСЫВАЕМ ЗДОРОВЬЕ (FIX)
      // Сначала получаем текущее HP
      final profileData = await _supabase.from('profiles').select('hp').eq('id', userId).single();
      final currentHp = profileData['hp'] as int;
      
      // Вычитаем 10, но не меньше 0
      final newHp = (currentHp - 10).clamp(0, 100);

      // Обновляем в базе
      await _supabase.from('profiles').update({'hp': newHp}).eq('id', userId);

    } catch (e) {
      debugPrint('Ошибка при списании HP: $e');
    }

    if (mounted) {
      setState(() {
        _isSessionActive = false;
      });
      
      // Показываем диалог
      showDialog(
        context: context,
        barrierDismissible: false, // Нельзя закрыть, нажав мимо
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF2A2A3D),
          title: Text("Провал! ❌", style: GoogleFonts.outfit(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          content: Text("$reason\n\nШтраф: -10 Здоровья", style: GoogleFonts.outfit(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text("Принять удар", style: TextStyle(color: Colors.white))
            )
          ],
        ),
      );
    }
  }

  void _completeSession() async {
    _timer?.cancel();
    await WakelockPlus.disable();

    final userId = _supabase.auth.currentUser!.id;

    try {
      // Сохраняем успех
      await _supabase.from('focus_sessions').insert({
        'user_id': userId,
        'duration_minutes': _selectedDuration,
        'status': 'success',
      });

      // Начисляем XP (5 XP за минуту)
      final xpReward = _selectedDuration * 5;
      
      // Получаем текущие данные
      final profile = await _supabase.from('profiles').select().eq('id', userId).single();
      final currentXp = profile['xp'] as int;
      final currentLevel = profile['level'] as int;
      final currentGold = profile['gold'] as int;

      // Рассчитываем новые (упрощенно, без повышения уровня в этом окне, чтобы не усложнять)
      // Если хочешь, можно добавить логику левел-апа и сюда
      await _supabase.from('profiles').update({
        'xp': (currentXp + xpReward).clamp(0, 100), // Просто добавляем, сброс уровня будет на главном экране
        'gold': currentGold + (_selectedDuration * 2), // +2 золота за минуту
      }).eq('id', userId);

      if (mounted) {
        setState(() {
          _isSessionActive = false;
        });

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF2A2A3D),
            title: Text("Успех! 🎉", style: GoogleFonts.outfit(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
            content: Text(
              "Вы продержались $_selectedDuration минут.\n\nНаграда:\n+$xpReward XP\n+${_selectedDuration * 2} Gold", 
              style: GoogleFonts.outfit(color: Colors.white70)
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Забрать награду"))],
          ),
        );
      }
    } catch (e) {
      debugPrint('Ошибка завершения сессии: $e');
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
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        title: Text("Режим Фокуса", style: GoogleFonts.outfit(color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isSessionActive) ...[
              const Icon(Icons.self_improvement, size: 120, color: Colors.deepPurpleAccent),
              const SizedBox(height: 30),
              Text("Выберите время", style: GoogleFonts.outfit(fontSize: 20, color: Colors.white54)),
              
              // Слайдер выбора времени
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.deepPurpleAccent,
                  inactiveTrackColor: Colors.white10,
                  thumbColor: Colors.white,
                  overlayColor: Colors.deepPurpleAccent.withOpacity(0.2),
                ),
                child: Slider(
                  value: _selectedDuration.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  label: "$_selectedDuration мин",
                  onChanged: (val) => setState(() => _selectedDuration = val.toInt()),
                ),
              ),
              
              Text(
                "$_selectedDuration мин", 
                style: GoogleFonts.outfit(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.white)
              ),
              const SizedBox(height: 40),
              
              ElevatedButton.icon(
                onPressed: _startSession,
                icon: const Icon(Icons.play_arrow),
                label: const Text("НАЧАТЬ ФОКУС"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurpleAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Не сворачивайте приложение,\nиначе получите урон!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.redAccent),
              ),
            ] else ...[
              // Анимация таймера
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 250,
                    height: 250,
                    child: CircularProgressIndicator(
                      value: 1 - (_secondsRemaining / (_selectedDuration * 60)),
                      strokeWidth: 15,
                      backgroundColor: Colors.white10,
                      color: Colors.deepPurpleAccent,
                    ),
                  ),
                  Text(
                    _formatTime(_secondsRemaining),
                    style: GoogleFonts.outfit(fontSize: 64, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 50),
              Text(
                "Фокусируйся...",
                style: GoogleFonts.outfit(fontSize: 24, color: Colors.white54, letterSpacing: 2),
              ),
              const SizedBox(height: 30),
              TextButton(
                onPressed: () => _failSession("Вы сдались."),
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                child: const Text("Сдаться (-10 HP)", style: TextStyle(fontSize: 16)),
              )
            ],
          ],
        ),
      ),
    );
  }
}