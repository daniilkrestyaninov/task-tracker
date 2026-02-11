import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart'; // Красивые шрифты
import 'package:intl/intl.dart'; // Для форматирования дат

// ИМПОРТ ВАШЕГО ЭКРАНА ФОКУСА
// Если IDE подчеркивает красным, проверьте путь к файлу
import 'ui/focus_screen.dart'; 

// =====================================================
// НАСТРОЙКИ (Вставь свои ключи сюда)
// =====================================================
const String supabaseUrl = 'https://irjwemssyigrdxswiqhl.supabase.co';
const String supabaseAnonKey = 'sb_publishable_lEVC9vjLmuh9DtEHrQaegA_HWi0PrUu';

// =====================================================
// MAIN
// =====================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  } catch (e) {
    debugPrint('Supabase init error: $e');
  }

  runApp(const MyApp());
}

final supabase = Supabase.instance.client;

// =====================================================
// MY APP & THEME
// =====================================================
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RPG Task Tracker',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.dark),
      home: const AuthGate(),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    var baseTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorSchemeSeed: Colors.deepPurple,
    );

    return baseTheme.copyWith(
      textTheme: GoogleFonts.outfitTextTheme(baseTheme.textTheme),
      scaffoldBackgroundColor: const Color(0xFF121212),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E1E1E),
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: const Color(0xFF1E1E1E),
        surfaceTintColor: Colors.deepPurple,
      ),
    );
  }
}

// =====================================================
// AUTH GATE
// =====================================================
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final session = snapshot.data?.session;
        if (session != null) {
          return const HomeScreen();
        }
        return const AuthScreen();
      },
    );
  }
}

// =====================================================
// AUTH SCREEN
// =====================================================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;
  bool _isLogin = true;

  Future<void> _submit() async {
    setState(() => _isLoading = true);
    try {
      if (_isLogin) {
        await supabase.auth.signInWithPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        await supabase.auth.signUp(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ошибка сети'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2E0249), Color(0xFF000000)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.shield, size: 80, color: Colors.deepPurpleAccent),
                const SizedBox(height: 20),
                Text(
                  'RPG TRACKER',
                  style: GoogleFonts.outfit(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _emailCtrl,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Пароль',
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurpleAccent,
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : Text(_isLogin ? 'ВОЙТИ' : 'РЕГИСТРАЦИЯ', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _isLogin = !_isLogin),
                  child: Text(_isLogin ? 'Нет аккаунта? Создать' : 'Есть аккаунт? Войти'),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// HOME SCREEN
// =====================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // 1. Загрузка профиля
      var profileData = await supabase.from('profiles').select().eq('id', userId).maybeSingle();
      
      // Если профиля нет (триггер не сработал), создадим его
      if (profileData == null) {
        await supabase.from('profiles').insert({'id': userId});
        profileData = await supabase.from('profiles').select().eq('id', userId).single();
      }

      // 2. Загрузка задач
      final tasksData = await supabase
          .from('tasks')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          _profile = profileData;
          _tasks = List<Map<String, dynamic>>.from(tasksData);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _completeTask(Map<String, dynamic> task) async {
    if (task['is_completed'] == true) return;

    try {
      // Оптимистичное обновление UI
      setState(() {
        task['is_completed'] = true;
      });

      // Обновляем в БД
      await supabase.from('tasks').update({'is_completed': true}).eq('id', task['id']);

      // Логика награды
      final diff = task['difficulty'] ?? 'easy';
      int xpReward = diff == 'hard' ? 50 : (diff == 'medium' ? 25 : 10);
      int goldReward = diff == 'hard' ? 30 : (diff == 'medium' ? 15 : 5);

      final currentXp = (_profile!['xp'] as int) + xpReward;
      int currentLevel = _profile!['level'] as int;
      int currentGold = (_profile!['gold'] as int) + goldReward;
      bool leveledUp = false;

      // Level Up Logic
      int finalXp = currentXp;
      if (currentXp >= 100) {
        finalXp = currentXp - 100;
        currentLevel++;
        leveledUp = true;
      }

      // Обновляем профиль в БД
      await supabase.from('profiles').update({
        'xp': finalXp,
        'level': currentLevel,
        'gold': currentGold
      }).eq('id', supabase.auth.currentUser!.id);

      // Обновляем локальный стейт
      setState(() {
        _profile!['xp'] = finalXp;
        _profile!['level'] = currentLevel;
        _profile!['gold'] = currentGold;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(leveledUp ? '🎉 НОВЫЙ УРОВЕНЬ! +$xpReward XP' : '✅ Задача выполнена! +$xpReward XP'),
            backgroundColor: leveledUp ? Colors.amber : Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      _loadData(); // Откат при ошибке
    }
  }

  Future<void> _addTask() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const AddTaskDialog(),
    );

    if (result != null) {
      await supabase.from('tasks').insert({
        'user_id': supabase.auth.currentUser!.id,
        'title': result['title'],
        'difficulty': result['difficulty'],
      });
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // === APP BAR С КНОПКОЙ ФОКУСА ===
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shield_moon, color: Colors.deepPurpleAccent),
            const SizedBox(width: 8),
            Text('RPG Tracker', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          // КНОПКА ФОКУСА
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(Icons.timer_outlined, color: Colors.deepPurpleAccent),
              tooltip: 'Режим Фокуса',
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const FocusScreen()));
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => supabase.auth.signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_profile != null) HeroCard(profile: _profile!),
                  const SizedBox(height: 24),
                  Text(
                    'АКТИВНЫЕ КВЕСТЫ',
                    style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  if (_tasks.isEmpty)
                    _buildEmptyState()
                  else
                    ..._tasks.map((t) => TaskItem(task: t, onComplete: () => _completeTask(t))),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        backgroundColor: Colors.deepPurpleAccent,
        icon: const Icon(Icons.add_task, color: Colors.white),
        label: const Text('Новый квест', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        children: [
          const SizedBox(height: 40),
          Icon(Icons.bedtime_outlined, size: 64, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          Text(
            'Журнал заданий пуст',
            style: GoogleFonts.outfit(fontSize: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// HERO CARD (КРАСИВАЯ)
// =====================================================
class HeroCard extends StatelessWidget {
  final Map<String, dynamic> profile;
  const HeroCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final level = profile['level'] ?? 1;
    final xp = profile['xp'] ?? 0;
    final gold = profile['gold'] ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6200EA), Color(0xFFB388FF)], // Красивый фиолетовый градиент
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.deepPurple.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Аватар уровня
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text('$level', style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Искатель Приключений', style: GoogleFonts.outfit(color: Colors.white70, fontSize: 14)),
                  Text('Уровень $level', style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                ],
              ),
              const Spacer(),
              Column(
                children: [
                  const Icon(Icons.monetization_on, color: Colors.amber, size: 28),
                  Text('$gold', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                ],
              )
            ],
          ),
          const SizedBox(height: 20),
          // XP Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('XP Прогресс', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              Text('$xp / 100', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: xp / 100,
              minHeight: 10,
              backgroundColor: Colors.black26,
              valueColor: const AlwaysStoppedAnimation(Colors.amberAccent),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// TASK ITEM
// =====================================================
class TaskItem extends StatelessWidget {
  final Map<String, dynamic> task;
  final VoidCallback onComplete;

  const TaskItem({super.key, required this.task, required this.onComplete});

  @override
  Widget build(BuildContext context) {
    final isDone = task['is_completed'] == true;
    final difficulty = task['difficulty'] ?? 'easy';
    
    Color diffColor;
    String diffText;
    switch(difficulty) {
      case 'hard': diffColor = Colors.redAccent; diffText = 'СЛОЖНО'; break;
      case 'medium': diffColor = Colors.orangeAccent; diffText = 'СРЕДНЕ'; break;
      default: diffColor = Colors.greenAccent; diffText = 'ЛЕГКО'; break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: GestureDetector(
          onTap: isDone ? null : onComplete,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isDone ? Colors.green : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isDone ? Colors.green : Colors.grey, width: 2),
            ),
            child: isDone ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
          ),
        ),
        title: Text(
          task['title'] ?? '',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            decoration: isDone ? TextDecoration.lineThrough : null,
            color: isDone ? Colors.grey : Colors.white,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: diffColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  diffText,
                  style: TextStyle(color: diffColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// DIALOG ADD TASK
// =====================================================
class AddTaskDialog extends StatefulWidget {
  const AddTaskDialog({super.key});

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _controller = TextEditingController();
  String _difficulty = 'easy';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF252525),
      title: Text('Новый Квест', style: GoogleFonts.outfit(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Что нужно сделать?',
              hintStyle: TextStyle(color: Colors.grey),
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            value: _difficulty,
            dropdownColor: const Color(0xFF252525),
            style: const TextStyle(color: Colors.white),
            items: const [
              DropdownMenuItem(value: 'easy', child: Text('Легко (+10 XP)')),
              DropdownMenuItem(value: 'medium', child: Text('Средне (+25 XP)')),
              DropdownMenuItem(value: 'hard', child: Text('Сложно (+50 XP)')),
            ],
            onChanged: (v) => setState(() => _difficulty = v!),
            decoration: const InputDecoration(labelText: 'Сложность', labelStyle: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')),
        ElevatedButton(
          onPressed: () {
            if (_controller.text.isNotEmpty) {
              Navigator.pop(context, {'title': _controller.text, 'difficulty': _difficulty});
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurpleAccent),
          child: const Text('Создать', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}