import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'product_list.dart';
import 'dart:async';

class SelectProduct extends StatefulWidget {
  final Function(Product) onProductAdded;
  const SelectProduct({Key? key, required this.onProductAdded})
      : super(key: key);

  @override
  _SelectProductState createState() => _SelectProductState();
}

class _SelectProductState extends State<SelectProduct> {
  List<dynamic> results = [];
  bool loading = false;
  Timer? _timer;

  // Популярные категории для быстрого поиска (ТЗ: поиск по категориям)
  final List<String> categories = [
    'молоко',
    'йогурт',
    'сыр',
    'творог',
    'курица',
    'говядина',
    'рыба',
    'колбаса',
    'хлеб',
    'шоколад',
    'чипсы',
    'печенье',
    'вода',
    'сок',
    'кола',
    'яблоко',
    'банан'
  ];

  // Диалог с категориями — требование ТЗ
  void _showCategories() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Категории'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: categories.length,
            itemBuilder: (_, i) => ListTile(
              title: Text(
                  categories[i][0].toUpperCase() + categories[i].substring(1)),
              onTap: () {
                Navigator.pop(context);
                _search(categories[i]);
              },
            ),
          ),
        ),
      ),
    );
  }

  // Поиск с задержкой, чтобы не спамить API
  void _search(String text) {
    _timer?.cancel();
    if (text.isEmpty) {
      setState(() => results.clear());
      return;
    }
    _timer = Timer(Duration(milliseconds: 600), () => _fetch(text));
  }

  // Запрос к OpenFoodFacts
  Future<void> _fetch(String query) async {
    setState(() => loading = true);
    try {
      final url =
          'https://world.openfoodfacts.org/cgi/search.pl?search_terms=$query&json=true&page_size=30';
      final resp =
          await http.get(Uri.parse(url), headers: {'User-Agent': 'MyApp/1.0'});
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        setState(() {
          results = (data['products'] as List?)
                  ?.where((p) =>
                      p['product_name'] != null &&
                      RegExp(r'[а-яА-Я]').hasMatch(p['product_name']))
                  .toList() ??
              [];
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка сети')));
    }
    setState(() => loading = false);
  }

  String _num(dynamic v) => v is num
      ? (v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1))
      : '—';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Поиск продуктов'),
        backgroundColor: Colors.teal,
        actions: [
          // Кнопка категорий — ТЗ выполнен!
          IconButton(
              icon: Icon(Icons.category),
              onPressed: _showCategories,
              tooltip: 'Категории'),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [Colors.teal.shade100, Colors.white],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter)),
        child: Column(children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              onChanged: _search,
              decoration: InputDecoration(
                labelText: 'Название продукта',
                prefixIcon: Icon(Icons.search, color: Colors.teal),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: loading
                ? Center(child: CircularProgressIndicator(color: Colors.teal))
                : ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      var item = results[i];
                      var n = item['nutriments'] ?? {};
                      String grade =
                          (item['nutrition_grade_fr'] ?? '?').toUpperCase();

                      return Card(
                        margin:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: ListTile(
                          title: Text(item['product_name'] ?? 'Без названия',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              'Калории: ${_num(n['energy-kcal'])} ккал • $grade'),
                          trailing: Icon(Icons.add_circle, color: Colors.teal),
                          onTap: () {
                            // Создаём объект Product с полной информацией
                            Product prod = Product(
                              name: item['product_name'] ?? 'Без названия',
                              calories: (n['energy-kcal'] ?? 0).toDouble(),
                              carbohydrates:
                                  (n['carbohydrates_100g'] ?? 0).toDouble(),
                              proteins: (n['proteins_100g'] ?? 0).toDouble(),
                              fat: (n['fat_100g'] ?? 0).toDouble(),
                              description: item['generic_name'] ?? '',
                              ingredients: item['ingredients_text_ru'] ??
                                  item['ingredients_text'] ??
                                  'Не указаны',
                              allergens: item['allergens'] ?? 'Не указано',
                              traces: item['traces'] ?? 'Не указано',
                              additives: (item['additives_tags'] as List?)
                                      ?.join(', ') ??
                                  'Нет',
                              nutritionGrade: grade,
                            );
                            widget.onProductAdded(prod);
                            Navigator.pop(context);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
