/// Hasil pemetaan negara ke area masakan di TheMealDB.
class AreaResolution {
  /// Nama area yang dipakai untuk memanggil API (filter.php?a=...).
  final String area;

  /// Keterangan yang ditampilkan kepada pengguna.
  final String note;

  /// true jika area cocok langsung dengan negara pengguna.
  final bool exact;

  const AreaResolution({
    required this.area,
    required this.note,
    required this.exact,
  });
}

/// Memetakan negara hasil GPS ke area masakan TheMealDB.
/// TheMealDB memakai nama area berbentuk kata sifat ("Indonesian", "Japanese"),
/// sedangkan GPS memberi kode negara ("ID", "JP"). Daftar area yang tersedia
/// diambil dari API, sehingga hasil pemetaan selalu dicek ke data terbaru.
class AreaMapper {
  static const Map<String, String> _countryToArea = {
    'ID': 'Indonesian',
    'US': 'American',
    'GB': 'British',
    'CA': 'Canadian',
    'CN': 'Chinese',
    'HR': 'Croatian',
    'NL': 'Dutch',
    'EG': 'Egyptian',
    'PH': 'Filipino',
    'FR': 'French',
    'GR': 'Greek',
    'IN': 'Indian',
    'IE': 'Irish',
    'IT': 'Italian',
    'JM': 'Jamaican',
    'JP': 'Japanese',
    'KE': 'Kenyan',
    'MY': 'Malaysian',
    'MX': 'Mexican',
    'MA': 'Moroccan',
    'PL': 'Polish',
    'PT': 'Portuguese',
    'RU': 'Russian',
    'ES': 'Spanish',
    'TH': 'Thai',
    'TN': 'Tunisian',
    'TR': 'Turkish',
    'UA': 'Ukrainian',
    'UY': 'Uruguayan',
    'VN': 'Vietnamese',
    'AU': 'Australian',
    'AR': 'Argentinian',
    'DZ': 'Algerian',
    'NO': 'Norwegian',
  };

  /// Negara serumpun/terdekat dipakai bila area negara sendiri belum tersedia.
  static const Map<String, List<String>> _neighbours = {
    'ID': ['Malaysian', 'Thai', 'Vietnamese', 'Filipino'],
    'SG': ['Malaysian', 'Chinese', 'Indian'],
    'BN': ['Malaysian', 'Indonesian'],
    'KR': ['Japanese', 'Chinese'],
  };

  static String? _find(List<String> available, String wanted) {
    for (final a in available) {
      if (a.toLowerCase() == wanted.toLowerCase()) return a;
    }
    return null;
  }

  static AreaResolution resolve({
    required String countryCode,
    required String countryName,
    required List<String> availableAreas,
  }) {
    final areas = availableAreas.where((a) => a != 'Unknown').toList();
    final code = countryCode.toUpperCase();
    final place = countryName.isEmpty ? 'lokasimu' : countryName;

    // 1. Area yang cocok langsung dengan negara pengguna
    final own = _countryToArea[code];
    final exact = own == null ? null : _find(areas, own);
    if (exact != null) {
      return AreaResolution(
        area: exact,
        note: 'Menampilkan masakan $exact sesuai lokasimu di $place.',
        exact: true,
      );
    }

    // 2. Area negara tetangga
    for (final n in _neighbours[code] ?? const <String>[]) {
      final found = _find(areas, n);
      if (found != null) {
        return AreaResolution(
          area: found,
          note: 'Belum ada resep khas $place di TheMealDB. '
              'Menampilkan masakan $found sebagai yang terdekat.',
          exact: false,
        );
      }
    }

    // 3. Cadangan terakhir: area pertama yang tersedia
    final fallback = areas.isNotEmpty ? areas.first : 'Unknown';
    return AreaResolution(
      area: fallback,
      note: 'Belum ada resep khas $place di TheMealDB. '
          'Menampilkan masakan $fallback. Kamu bisa memilih area lain.',
      exact: false,
    );
  }
}
