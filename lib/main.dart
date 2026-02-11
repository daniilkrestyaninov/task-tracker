import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart'; // Красивые шрифты
import 'package:intl/intl.dart'; // Для форматирования дат

// ИМПОРТ ВАШИХ ЭКРАНОВ
import 'ui/focus_screen.dart'; 
import 'ui/shop_screen.dart';

// =====================================================
// НАСТРОЙКИ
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
      scaffoldBackgroundColor: const Color(0xFF0F0F13), // Очень темный фон
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1A1A24),
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        color: const Color(0xFF1E1E2C),
        surfaceTintColor: Colors.transparent,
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
// AUTH SCREEN (Красивый вход)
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
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF450a8c), Color(0xFF000000)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.1),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Icon(Icons.shield_moon, size: 60, color: Colors.amberAccent),
                ),
                const SizedBox(height: 24),
                Text(
                  'RPG TRACKER',
                  style: GoogleFonts.outfit(fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: 3, color: Colors.white),
                ),
                Text(
                  'Преврати дела в игру',
                  style: GoogleFonts.outfit(fontSize: 16, color: Colors.white54),
                ),
                const SizedBox(height: 48),
                _buildTextField(_emailCtrl, 'Email', Icons.email_outlined),
                const SizedBox(height: 16),
                _buildTextField(_passCtrl, 'Пароль', Icons.lock_outline, isObscure: true),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 8,
                      shadowColor: const Color(0xFF6C63FF).withOpacity(0.5),
                    ),
                    child: _isLoading 
                      ? const CircularProgressIndicator(color: Colors.white) 
                      : Text(_isLogin ? 'НАЧАТЬ ИГРУ' : 'СОЗДАТЬ ГЕРОЯ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => setState(() => _isLogin = !_isLogin),
                  child: Text(
                    _isLogin ? 'Нет аккаунта? Создать' : 'Есть аккаунт? Войти',
                    style: const TextStyle(color: Colors.white70),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool isObscure = false}) {
    return TextField(
      controller: controller,
      obscureText: isObscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        prefixIcon: Icon(icon, color: Colors.white60),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2)),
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
      setState(() {
        task['is_completed'] = true;
      });

      await supabase.from('tasks').update({'is_completed': true}).eq('id', task['id']);

      final diff = task['difficulty'] ?? 'easy';
      int xpReward = diff == 'hard' ? 50 : (diff == 'medium' ? 25 : 10);
      int goldReward = diff == 'hard' ? 30 : (diff == 'medium' ? 15 : 5);

      final currentXp = (_profile!['xp'] as int) + xpReward;
      int currentLevel = _profile!['level'] as int;
      int currentGold = (_profile!['gold'] as int) + goldReward;
      bool leveledUp = false;

      int finalXp = currentXp;
      while (finalXp >= 100) {
        finalXp -= 100;
        currentLevel++;
        leveledUp = true;
      }

      await supabase.from('profiles').update({
        'xp': finalXp,
        'level': currentLevel,
        'gold': currentGold
      }).eq('id', supabase.auth.currentUser!.id);

      setState(() {
        _profile!['xp'] = finalXp;
        _profile!['level'] = currentLevel;
        _profile!['gold'] = currentGold;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(leveledUp ? '🎉 LEVEL UP! Вы достигли уровня $currentLevel' : '✅ Квест завершен! +$xpReward XP'),
            backgroundColor: leveledUp ? Colors.amber[700] : const Color(0xFF00C853),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      _loadData();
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
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('RPG TRACKER', style: GoogleFonts.outfit(fontWeight: FontWeight.w900, letterSpacing: 1, color: Colors.white)),
          ],
        ),
        actions: [
          _buildActionButton(Icons.timer_outlined, Colors.deepPurpleAccent, () async {
             // 1. Добавили async, чтобы использовать await
             // 2. Ждем, пока экран закроется
             await Navigator.push(context, MaterialPageRoute(builder: (_) => const FocusScreen()));
             // 3. Сразу после возвращения обновляем данные с сервера
             _loadData(); 
          }),
          _buildActionButton(Icons.storefront, Colors.amber, () async {
             await Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen()));
             _loadData();
          }),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: () => supabase.auth.signOut(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : RefreshIndicator(
              onRefresh: _loadData,
              color: Colors.deepPurpleAccent,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                children: [
                  if (_profile != null) HeroCard(profile: _profile!),
                  const SizedBox(height: 30),
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 10),
                    child: Text(
                      'ЖУРНАЛ КВЕСТОВ',
                      style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white38, letterSpacing: 1.5),
                    ),
                  ),
                  if (_tasks.isEmpty)
                    _buildEmptyState()
                  else
                    ..._tasks.map((t) => TaskItem(task: t, onComplete: () => _completeTask(t))),
                  const SizedBox(height: 80), // Отступ под кнопку
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        backgroundColor: const Color(0xFF6C63FF),
        elevation: 10,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Новый квест', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        icon: Icon(icon, color: color),
        onPressed: onTap,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            Icon(Icons.assignment_late_outlined, size: 64, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 16),
            Text(
              'Заданий нет',
              style: GoogleFonts.outfit(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Самое время взять новый квест!',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// HERO CARD (ОБНОВЛЕННАЯ С HP)
// =====================================================
class HeroCard extends StatelessWidget {
  final Map<String, dynamic> profile;
  const HeroCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final level = profile['level'] ?? 1;
    final xp = profile['xp'] ?? 0;
    final hp = profile['hp'] ?? 100; // Добавили HP
    final gold = profile['gold'] ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF232334),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          // ВЕРХНЯЯ ЧАСТЬ: Аватар, Имя, Золото
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Аватар
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF3D3D5C),
                  border: Border.all(color: Colors.amber, width: 2),
                  boxShadow: [
                    BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 15),
                  ],
                ),
                child: Center(
                  child: Text('$level', style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amber)),
                ),
              ),
              const SizedBox(width: 20),
              // Инфо
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Герой', style: GoogleFonts.outfit(color: Colors.white54, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('Уровень $level', style: GoogleFonts.outfit(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              // Золото
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.monetization_on, color: Colors.amber, size: 20),
                    const SizedBox(width: 6),
                    Text('$gold', style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 24),
          
          // СТАТИСТИКА: HP
          _buildStatBar(
            label: "Здоровье",
            value: hp,
            max: 100,
            color: Colors.redAccent,
            icon: Icons.favorite,
          ),
          const SizedBox(height: 16),
          // СТАТИСТИКА: XP
          _buildStatBar(
            label: "Опыт",
            value: xp,
            max: 100,
            color: Colors.blueAccent,
            icon: Icons.bolt,
          ),
        ],
      ),
    );
  }

  Widget _buildStatBar({
    required String label, 
    required int value, 
    required int max, 
    required Color color, 
    required IconData icon
  }) {
    double progress = (value / max).clamp(0.0, 1.0);
    
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color.withOpacity(0.8)),
                const SizedBox(width: 6),
                Text(label, style: GoogleFonts.outfit(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
            Text('$value / $max', style: GoogleFonts.outfit(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            // Фон бара
            Container(
              height: 12,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF161621),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            // Заполнение
            LayoutBuilder(
              builder: (context, constraints) {
                return Container(
                  height: 12,
                  width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(color: color.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 2)),
                    ],
                  ),
                );
              }
            ),
          ],
        ),
      ],
    );
  }
}

// =====================================================
// TASK ITEM (КАРТОЧКА КВЕСТА)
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
      case 'hard': diffColor = const Color(0xFFFF5252); diffText = 'HARD'; break;
      case 'medium': diffColor = const Color(0xFFFFAB40); diffText = 'MEDIUM'; break;
      default: diffColor = const Color(0xFF69F0AE); diffText = 'EASY'; break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A3D),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isDone ? null : onComplete,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Чекбокс
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isDone ? Colors.green : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isDone ? Colors.green : Colors.grey.withOpacity(0.5), width: 2),
                  ),
                  child: isDone ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                ),
                const SizedBox(width: 16),
                // Текст
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task['title'] ?? '',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: isDone ? FontWeight.normal : FontWeight.w600,
                          decoration: isDone ? TextDecoration.lineThrough : null,
                          color: isDone ? Colors.white38 : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Тег сложности
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: diffColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          diffText,
                          style: TextStyle(color: diffColor, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
    return Dialog(
      backgroundColor: const Color(0xFF232334),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Новый Квест', style: GoogleFonts.outfit(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Что нужно сделать?',
                hintStyle: TextStyle(color: Colors.grey[600]),
                filled: true,
                fillColor: Colors.black12,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _difficulty,
              dropdownColor: const Color(0xFF2A2A3D),
              style: GoogleFonts.outfit(color: Colors.white),
              items: const [
                DropdownMenuItem(value: 'easy', child: Text('🟢 Легко (+10 XP)')),
                DropdownMenuItem(value: 'medium', child: Text('🟠 Средне (+25 XP)')),
                DropdownMenuItem(value: 'hard', child: Text('🔴 Сложно (+50 XP)')),
              ],
              onChanged: (v) => setState(() => _difficulty = v!),
              decoration: InputDecoration(
                labelText: 'Сложность', 
                labelStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.black12,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context), 
                    child: const Text('Отмена', style: TextStyle(color: Colors.grey)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (_controller.text.isNotEmpty) {
                        Navigator.pop(context, {'title': _controller.text, 'difficulty': _difficulty});
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Создать', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}