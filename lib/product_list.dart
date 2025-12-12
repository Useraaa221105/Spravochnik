import 'package:flutter/material.dart';
import 'shared_preferences_service.dart';
import 'select_product.dart';
import 'dart:convert';

// Модель продукта — всё, что нам нужно показывать и сохранять
class Product {
  final String name;
  final double calories;
  final double carbohydrates;
  final double proteins;
  final double fat;
  final String description;
  final String ingredients;

  // Добавлено для ТЗ: "информация о вредных веществах и противопоказаниях"
  final String allergens; // например: арахис, молоко
  final String traces; // может содержать следы орехов и т.д.
  final String additives; // Е-шки и другие добавки
  final String nutritionGrade; // Nutri-Score: A B C D E

  Product({
    required this.name,
    required this.calories,
    required this.carbohydrates,
    required this.proteins,
    required this.fat,
    required this.description,
    required this.ingredients,
    required this.allergens,
    required this.traces,
    required this.additives,
    required this.nutritionGrade,
  });

  // Чтобы сохранять в SharedPreferences
  Map<String, dynamic> toJson() => {
        'name': name,
        'calories': calories,
        'carbohydrates': carbohydrates,
        'proteins': proteins,
        'fat': fat,
        'description': description,
        'ingredients': ingredients,
        'allergens': allergens,
        'traces': traces,
        'additives': additives,
        'nutritionGrade': nutritionGrade,
      };

  // Чтобы доставать обратно из памяти
  factory Product.fromJson(Map<String, dynamic> json) => Product(
        name: json['name'] ?? 'Без названия',
        calories: (json['calories'] ?? 0).toDouble(),
        carbohydrates: (json['carbohydrates'] ?? 0).toDouble(),
        proteins: (json['proteins'] ?? 0).toDouble(),
        fat: (json['fat'] ?? 0).toDouble(),
        description: json['description'] ?? '',
        ingredients: json['ingredients'] ?? 'Не указаны',
        allergens: json['allergens'] ?? 'Не указано',
        traces: json['traces'] ?? 'Не указано',
        additives: json['additives'] ?? 'Нет',
        nutritionGrade: json['nutritionGrade'] ?? '?',
      );
}

class ProductList extends StatefulWidget {
  @override
  _ProductListState createState() => _ProductListState();
}

class _ProductListState extends State<ProductList> {
  List<Product> products = [];
  final SharedPreferencesService prefs = SharedPreferencesService();

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  // Загружаем избранное при запуске
  void _loadFavorites() async {
    List<String>? list = await prefs.loadFavorites();
    if (list != null) {
      setState(() {
        products = list.map((s) => Product.fromJson(jsonDecode(s))).toList();
      });
    }
  }

  // Сохраняем при любом изменении
  void _saveFavorites() {
    prefs.saveFavorites(products.map((p) => jsonEncode(p.toJson())).toList());
  }

  // Добавление продукта из поиска
  void _addProduct(Product p) {
    if (products.any((e) => e.name == p.name)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Уже в избранном')),
      );
      return;
    }
    setState(() => products.add(p));
    _saveFavorites();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${p.name} добавлен!')),
    );
  }

  // Цвет для оценки Nutri-Score
  Color _gradeColor(String g) {
    switch (g) {
      case 'A':
        return Colors.green;
      case 'B':
        return Colors.lightGreen;
      case 'C':
        return Colors.yellow.shade700;
      case 'D':
        return Colors.orange;
      case 'E':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Справочник продуктов'),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SelectProduct(onProductAdded: _addProduct),
              ),
            ),
          )
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.teal.shade100, Colors.white],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: products.isEmpty
            ? Center(
                child: Text('Избранное пусто', style: TextStyle(fontSize: 18)))
            : ListView.builder(
                padding: EdgeInsets.all(10),
                itemCount: products.length,
                itemBuilder: (ctx, i) {
                  Product p = products[i];
                  return Card(
                    child: ListTile(
                      title: Text(p.name,
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          '${p.calories.toInt()} ккал • Оценка ${p.nutritionGrade}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            backgroundColor: _gradeColor(p.nutritionGrade),
                            radius: 12,
                            child: Text(p.nutritionGrade,
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setState(() => products.removeAt(i));
                              _saveFavorites();
                            },
                          ),
                        ],
                      ),
                      onTap: () => _showDetails(p),
                    ),
                  );
                },
              ),
      ),
    );
  }

  // Детальная информация о продукте
  void _showDetails(Product p) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(p.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Калорийность: ${p.calories.toInt()} ккал / 100г'),
              Text('Белки: ${p.proteins.toStringAsFixed(1)} г'),
              Text('Жиры: ${p.fat.toStringAsFixed(1)} г'),
              Text('Углеводы: ${p.carbohydrates.toStringAsFixed(1)} г'),
              SizedBox(height: 15),
              Text('Оценка Nutri-Score: ${p.nutritionGrade}',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _gradeColor(p.nutritionGrade))),
              SizedBox(height: 10),
              Text('Ингредиенты: ${p.ingredients}'),
              if (p.allergens != 'Не указано')
                Text('Аллерены: ${p.allergens}',
                    style: TextStyle(color: Colors.red)),
              if (p.traces != 'Не указано')
                Text('Следы: ${p.traces}',
                    style: TextStyle(color: Colors.orange)),
              if (p.additives != 'Нет')
                Text('Пищевые добавки: ${p.additives}',
                    style: TextStyle(color: Colors.deepOrange)),
              if (p.description.isNotEmpty)
                Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text('Описание: ${p.description}')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text('Закрыть'))
        ],
      ),
    );
  }
}
