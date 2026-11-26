import 'package:flutter/material.dart';
import '../models/meal_summary.dart';
import '../services/favorites_store.dart';

/// Tombol hati untuk menambah/menghapus resep dari favorit.
/// Otomatis ikut berubah bila status favorit berubah di tempat lain.
class FavoriteButton extends StatelessWidget {
  final MealSummary meal;

  /// Warna ikon saat belum difavoritkan.
  final Color color;

  const FavoriteButton({
    super.key,
    required this.meal,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final store = FavoritesStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final isFav = store.isFavorite(meal.id);
        return IconButton(
          tooltip: isFav ? 'Hapus dari favorit' : 'Tambah ke favorit',
          icon: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? Colors.redAccent : color,
          ),
          onPressed: () async {
            await store.toggle(meal);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    store.isFavorite(meal.id)
                        ? '${meal.name} ditambahkan ke favorit'
                        : '${meal.name} dihapus dari favorit',
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
          },
        );
      },
    );
  }
}
