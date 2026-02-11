import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _supabase = Supabase.instance.client;
  
  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadShop();
  }

  Future<void> _loadShop() async {
    final userId = _supabase.auth.currentUser!.id;
    
    // Загружаем товары и профиль (чтобы знать баланс и текущее HP)
    final itemsData = await _supabase.from('shop_items').select().order('cost', ascending: true);
    final profileData = await _supabase.from('profiles').select().eq('id', userId).single();

    if (mounted) {
      setState(() {
        _items = List<Map<String, dynamic>>.from(itemsData);
        _profile = profileData;
        _isLoading = false;
      });
    }
  }

  Future<void> _buyItem(Map<String, dynamic> item) async {
    final cost = item['cost'] as int;
    final currentGold = _profile!['gold'] as int;
    final userId = _supabase.auth.currentUser!.id;
    final type = item['type'] as String;

    // 1. Проверка денег
    if (currentGold < cost) {
      Navigator.pop(context); // Закрываем карточку товара
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Недостаточно золота! Выполняйте квесты!'), 
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      // 2. Логика эффекта (САМОЕ ВАЖНОЕ)
      Map<String, dynamic> updates = {
        'gold': currentGold - cost, // Списываем деньги
      };
      
      String successMessage = "Предмет куплен!";

      // Если это зелье — лечим героя
      if (type == 'potion') {
        final currentHp = _profile!['hp'] as int;
        // Лечим на 20, но не больше 100
        final newHp = (currentHp + 20).clamp(0, 100);
        
        if (currentHp >= 100) {
           Navigator.pop(context);
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Здоровье и так полное!')));
           return;
        }

        updates['hp'] = newHp;
        successMessage = "Здоровье восстановлено (+20 HP)!";
      }

      // 3. Обновляем базу (Профиль)
      await _supabase.from('profiles').update(updates).eq('id', userId);

      // 4. Добавляем в инвентарь (история покупок)
      await _supabase.from('inventory').insert({
        'user_id': userId,
        'item_id': item['id'],
      });

      // 5. Обновляем локальный стейт
      setState(() {
        _profile!['gold'] = updates['gold'];
        if (updates.containsKey('hp')) {
          _profile!['hp'] = updates['hp'];
        }
      });

      if (mounted) {
        Navigator.pop(context); // Закрываем карточку
        _showSuccessDialog(item, successMessage);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  void _showSuccessDialog(Map<String, dynamic> item, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF232334),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_getIconData(item['icon_name']), size: 50, color: Colors.greenAccent),
            ),
            const SizedBox(height: 20),
            Text('Успешно!', style: GoogleFonts.outfit(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: GoogleFonts.outfit(color: Colors.white70)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6C63FF)),
              child: const Text('Отлично', style: TextStyle(color: Colors.white)),
            )
          ],
        ),
      ),
    );
  }

  // Показывает "Личное дело" товара снизу
  void _showItemDetails(Map<String, dynamic> item) {
    final cost = item['cost'] as int;
    final currentGold = _profile!['gold'] as int;
    final canBuy = currentGold >= cost;
    final type = item['type'];

    String effectText = "Предмет для коллекции";
    if (type == 'potion') effectText = "Эффект: Восстанавливает 20 Здоровья";
    if (type == 'weapon') effectText = "Эффект: +5 к Урону (в разработке)";

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E2C),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Иконка
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.deepPurpleAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.deepPurpleAccent.withOpacity(0.3)),
                ),
                child: Icon(_getIconData(item['icon_name']), size: 40, color: Colors.deepPurpleAccent),
              ),
              const SizedBox(height: 16),
              // Название
              Text(item['name'], style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 8),
              // Тип
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
                child: Text(type.toString().toUpperCase(), style: GoogleFonts.outfit(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              // Описание
              Text(
                item['description'] ?? 'Нет описания',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 16),
              // Эффект
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, color: Colors.greenAccent, size: 16),
                    const SizedBox(width: 8),
                    Text(effectText, style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              // Кнопка Купить
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: canBuy ? () => _buyItem(item) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    disabledBackgroundColor: Colors.grey[800],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(canBuy ? 'КУПИТЬ ЗА' : 'НЕДОСТАТОЧНО ЗОЛОТА', style: TextStyle(color: canBuy ? Colors.white : Colors.white38, fontWeight: FontWeight.bold, fontSize: 16)),
                      if (canBuy) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.monetization_on, color: Colors.white, size: 20),
                        const SizedBox(width: 4),
                        Text('$cost', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                      ]
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  IconData _getIconData(String name) {
    switch (name) {
      case 'local_drink': return Icons.local_drink; // Зелье
      case 'hardware': return Icons.gavel; // Меч
      case 'shield': return Icons.shield; // Броня
      case 'emoji_events': return Icons.emoji_events; // Кубок
      case 'coffee': return Icons.coffee; // Кофе
      default: return Icons.shopping_bag;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        title: Text('Торговая Лавка', style: GoogleFonts.outfit(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1A1A24),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_profile != null)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.amber.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                  const SizedBox(width: 6),
                  Text('${_profile!['gold']}', style: GoogleFonts.outfit(color: Colors.amber, fontWeight: FontWeight.bold)),
                ],
              ),
            )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.8,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index];
                return _buildShopCard(item);
              },
            ),
    );
  }

  Widget _buildShopCard(Map<String, dynamic> item) {
    final cost = item['cost'] as int;
    final canBuy = (_profile!['gold'] as int) >= cost;

    return GestureDetector(
      onTap: () => _showItemDetails(item),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2C),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_getIconData(item['icon_name']), size: 30, color: Colors.white70),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                item['name'],
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item['type'].toString().toUpperCase(),
              style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: canBuy ? Colors.amber.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$cost',
                    style: GoogleFonts.outfit(
                      color: canBuy ? Colors.amber : Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.monetization_on, size: 16, color: canBuy ? Colors.amber : Colors.red),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}