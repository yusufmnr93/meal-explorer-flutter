import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/meal_summary.dart';

/// Penyimpanan resep favorit.
/// Data disimpan permanen di perangkat (SharedPreferences) sebagai JSON,
/// sehingga tetap ada saat aplikasi ditutup. Memakai ChangeNotifier agar
/// halaman yang menampilkannya otomatis diperbarui saat favorit berubah.
class FavoritesStore extends ChangeNotifier {
  FavoritesStore._();

  /// Satu instance bersama untuk seluruh aplikasi.
  static final FavoritesStore instance = FavoritesStore._();

  static const String _key = 'favorite_meals';
  final List<MealSummary> _items = [];

  /// Daftar favorit (tidak bisa diubah langsung dari luar).
  List<MealSummary> get items => List.unmodifiable(_items);

  bool isFavorite(String id) => _items.any((m) => m.id == id);

  /// Membaca favorit yang tersimpan. Dipanggil sekali saat aplikasi dimulai.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    _items.clear();
    if (raw != null) {
      try {
        final List list = json.decode(raw) as List;
        _items.addAll(
          list.map((e) => MealSummary.fromJson(e as Map<String, dynamic>)),
        );
      } catch (_) {
        // Data tersimpan rusak: abaikan dan mulai dari daftar kosong.
        _items.clear();
      }
    }
    notifyListeners();
  }

  /// Menambah resep ke favorit, atau menghapusnya jika sudah ada.
  Future<void> toggle(MealSummary meal) async {
    final index = _items.indexWhere((m) => m.id == meal.id);
    if (index >= 0) {
      _items.removeAt(index);
    } else {
      _items.insert(0, meal);
    }
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      json.encode(_items.map((m) => m.toJson()).toList()),
    );
  }
}
