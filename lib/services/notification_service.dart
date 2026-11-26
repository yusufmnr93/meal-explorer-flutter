import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Pengelola notifikasi lokal: notifikasi langsung dan pengingat harian.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  /// ID notifikasi.
  static const int lunchId = 1;
  static const int dinnerId = 2;
  static const int instantId = 100;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'meal_reminder',
      'Pengingat Makan',
      channelDescription: 'Pengingat waktu makan dan inspirasi resep',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  /// Inisialisasi plugin dan zona waktu. Dipanggil sekali di main().
  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    // Zona waktu tetap WIB (Asia/Jakarta) sesuai target pengguna.
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  /// Meminta izin notifikasi (Android 13+). Mengembalikan true jika diizinkan.
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Menampilkan notifikasi saat itu juga.
  Future<void> showNow({required String title, required String body}) {
    return _plugin.show(
      id: instantId,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  /// Menjadwalkan notifikasi yang berulang setiap hari pada jam tertentu.
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: nextInstance(hour, minute),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Waktu terdekat berikutnya untuk jam:menit tertentu
  /// (hari ini jika belum lewat, jika sudah lewat maka besok).
  static tz.TZDateTime nextInstance(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
