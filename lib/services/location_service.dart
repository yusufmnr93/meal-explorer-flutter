import 'dart:async';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Informasi lokasi pengguna hasil GPS + reverse geocoding.
class PlaceInfo {
  final double latitude;
  final double longitude;
  final String city;
  final String country;

  /// Kode negara ISO 3166-1 alpha-2, contoh: "ID", "US".
  final String countryCode;

  PlaceInfo({
    required this.latitude,
    required this.longitude,
    required this.city,
    required this.country,
    required this.countryCode,
  });
}

/// Error khusus lokasi dengan pesan yang siap ditampilkan ke pengguna.
class LocationException implements Exception {
  final String message;
  LocationException(this.message);

  @override
  String toString() => message;
}

/// Mengambil lokasi perangkat: cek layanan GPS, minta izin,
/// ambil koordinat, lalu ubah menjadi nama kota dan negara.
class LocationService {
  Future<PlaceInfo> getCurrentPlace() async {
    // 1. Pastikan layanan lokasi (GPS) aktif
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationException('Layanan lokasi tidak aktif. Mohon aktifkan GPS.');
    }

    // 2. Periksa dan minta izin akses lokasi
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw LocationException('Izin lokasi ditolak oleh pengguna.');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Izin lokasi ditolak permanen. Ubah izin di pengaturan aplikasi.',
      );
    }

    // 3. Ambil koordinat
    final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw LocationException('Waktu pengambilan lokasi habis. Coba lagi.');
    }

    // 4. Reverse geocoding: koordinat -> kota dan negara
    final List<Placemark> placemarks;
    try {
      placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } catch (_) {
      throw LocationException(
        'Gagal mengubah koordinat menjadi alamat. Pastikan internet aktif.',
      );
    }
    if (placemarks.isEmpty) {
      throw LocationException('Informasi alamat tidak ditemukan.');
    }

    final place = placemarks.first;
    final city = [
      place.subAdministrativeArea,
      place.locality,
      place.subLocality,
    ].firstWhere(
      (v) => v != null && v.trim().isNotEmpty,
      orElse: () => 'Lokasi tidak diketahui',
    )!;

    return PlaceInfo(
      latitude: position.latitude,
      longitude: position.longitude,
      city: city,
      country: place.country ?? '',
      countryCode: (place.isoCountryCode ?? '').toUpperCase(),
    );
  }
}
