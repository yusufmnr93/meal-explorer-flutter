import 'package:flutter_test/flutter_test.dart';
import 'package:meal_explorer/models/meal_summary.dart';
import 'package:meal_explorer/services/favorites_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final meal = MealSummary(id: '1', name: 'Sushi', thumb: 'https://x/a.jpg');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await FavoritesStore.instance.load();
  });

  test('toggle menambah lalu menghapus favorit', () async {
    final store = FavoritesStore.instance;
    await store.toggle(meal);
    expect(store.isFavorite('1'), isTrue);
    await store.toggle(meal);
    expect(store.isFavorite('1'), isFalse);
  });

  test('favorit tersimpan dan terbaca kembali', () async {
    final store = FavoritesStore.instance;
    await store.toggle(meal);
    await store.load();
    expect(store.items.single.name, 'Sushi');
  });

  test('data rusak tidak membuat aplikasi crash', () async {
    SharedPreferences.setMockInitialValues({'favorite_meals': '{bukan json'});
    await FavoritesStore.instance.load();
    expect(FavoritesStore.instance.items, isEmpty);
  });
}
