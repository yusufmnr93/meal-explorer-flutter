import 'package:flutter/material.dart';
import '../services/favorites_store.dart';
import '../widgets/favorite_button.dart';
import '../widgets/meal_card.dart';
import 'meal_detail_page.dart';

/// Halaman Favorit (UAS): resep yang disimpan pengguna.
/// Data tersimpan permanen di perangkat dan otomatis diperbarui.
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = store.items;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite_border_rounded,
                        size: 64, color: Color(0xFFC96A1B)),
                    SizedBox(height: 16),
                    Text(
                      'Belum ada resep favorit.\n'
                      'Ketuk ikon hati pada resep untuk menyimpannya.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final meal = items[i];
              return Stack(
                children: [
                  Positioned.fill(
                    child: MealCard(
                      meal: meal,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MealDetailPage(mealId: meal.id),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: FavoriteButton(meal: meal),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
