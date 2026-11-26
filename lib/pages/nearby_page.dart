import 'package:flutter/material.dart';
import '../models/meal_summary.dart';
import '../services/area_mapper.dart';
import '../services/location_service.dart';
import '../services/meal_service.dart';
import '../widgets/error_state.dart';
import '../widgets/favorite_button.dart';
import '../widgets/meal_card.dart';
import 'meal_detail_page.dart';

/// Hasil lengkap satu kali pemuatan: lokasi, area terpilih, dan daftar resep.
class _NearbyData {
  final PlaceInfo place;
  final List<String> areas;
  final AreaResolution resolution;
  final List<MealSummary> meals;

  _NearbyData(this.place, this.areas, this.resolution, this.meals);
}

/// Halaman "Sekitarmu" (UAS): resep khas yang disesuaikan dengan lokasi GPS.
/// Alur: GPS -> kota & negara -> area masakan (dari API) -> daftar resep.
class NearbyPage extends StatefulWidget {
  const NearbyPage({super.key});

  @override
  State<NearbyPage> createState() => _NearbyPageState();
}

class _NearbyPageState extends State<NearbyPage> {
  final MealService _service = MealService();
  final LocationService _location = LocationService();
  late Future<_NearbyData> _future;

  /// Area pilihan manual; null berarti mengikuti lokasi.
  String? _manualArea;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_NearbyData> _load() async {
    final place = await _location.getCurrentPlace();
    final areas = await _service.getAreas();
    final resolution = _manualArea != null
        ? AreaResolution(
            area: _manualArea!,
            note: 'Area dipilih manual. Pilih "Ikuti lokasi" untuk kembali.',
            exact: false,
          )
        : AreaMapper.resolve(
            countryCode: place.countryCode,
            countryName: place.country,
            availableAreas: areas,
          );
    final meals = await _service.getMealsByArea(resolution.area);
    return _NearbyData(place, areas, resolution, meals);
  }

  void _refresh() {
    setState(() => _future = _load());
  }

  Future<void> _pickArea(List<String> areas) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.my_location_rounded),
              title: const Text('Ikuti lokasi'),
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final a in areas)
              ListTile(
                title: Text(a),
                onTap: () => Navigator.pop(context, a),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    _manualArea = chosen.isEmpty ? null : chosen;
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sekitarmu'),
        actions: [
          IconButton(
            tooltip: 'Perbarui lokasi',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<_NearbyData>(
        future: _future,
        builder: (context, snapshot) {
          // Kondisi 1: Loading
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Mencari lokasimu...'),
                ],
              ),
            );
          }
          // Kondisi 2: Error
          if (snapshot.hasError) {
            return ErrorState(
              message: '${snapshot.error}',
              onRetry: _refresh,
            );
          }
          // Kondisi 3: Sukses
          final data = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LocationCard(
                data: data,
                onPickArea: () => _pickArea(data.areas),
              ),
              Expanded(
                child: data.meals.isEmpty
                    ? const Center(
                        child: Text('Belum ada resep untuk area ini.'),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.8,
                        ),
                        itemCount: data.meals.length,
                        itemBuilder: (context, i) {
                          final meal = data.meals[i];
                          return Stack(
                            children: [
                              Positioned.fill(
                                child: MealCard(
                                  meal: meal,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          MealDetailPage(mealId: meal.id),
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
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kartu informasi lokasi: kota, negara, koordinat, area, jumlah resep.
class _LocationCard extends StatelessWidget {
  final _NearbyData data;
  final VoidCallback onPickArea;

  const _LocationCard({required this.data, required this.onPickArea});

  @override
  Widget build(BuildContext context) {
    final p = data.place;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFFC96A1B)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${p.city}, ${p.country}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Koordinat: ${p.latitude.toStringAsFixed(4)}, '
            '${p.longitude.toStringAsFixed(4)}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const Divider(color: Colors.white24, height: 20),
          Text(
            data.resolution.note,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Chip(
                label: Text(data.resolution.area),
                avatar: const Icon(Icons.restaurant_rounded, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                '${data.meals.length} resep',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              TextButton(
                onPressed: onPickArea,
                child: const Text('Ganti area'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
