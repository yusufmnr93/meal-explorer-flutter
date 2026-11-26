import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/meal_service.dart';
import '../services/notification_service.dart';

/// Halaman Pengingat (UAS): notifikasi harian waktu makan siang & malam,
/// serta notifikasi langsung berisi inspirasi resep acak dari API.
/// Pengaturan disimpan di SharedPreferences.
class ReminderPage extends StatefulWidget {
  const ReminderPage({super.key});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _Slot {
  final int id;
  final String key;
  final String label;
  final String title;
  final String body;
  bool enabled = false;
  TimeOfDay time;

  _Slot(this.id, this.key, this.label, this.title, this.body, this.time);
}

class _ReminderPageState extends State<ReminderPage> {
  final MealService _service = MealService();
  final NotificationService _notif = NotificationService.instance;

  late final List<_Slot> _slots = [
    _Slot(
      NotificationService.lunchId,
      'lunch',
      'Makan Siang',
      'Waktunya makan siang 🍽️',
      'Cari inspirasi resep hari ini di L\'Essence Recipes.',
      const TimeOfDay(hour: 11, minute: 30),
    ),
    _Slot(
      NotificationService.dinnerId,
      'dinner',
      'Makan Malam',
      'Waktunya makan malam 🌙',
      'Yuk masak sesuatu yang spesial malam ini.',
      const TimeOfDay(hour: 17, minute: 30),
    ),
  ];

  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    for (final s in _slots) {
      s.enabled = prefs.getBool('${s.key}_on') ?? false;
      s.time = TimeOfDay(
        hour: prefs.getInt('${s.key}_hour') ?? s.time.hour,
        minute: prefs.getInt('${s.key}_minute') ?? s.time.minute,
      );
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save(_Slot s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('${s.key}_on', s.enabled);
    await prefs.setInt('${s.key}_hour', s.time.hour);
    await prefs.setInt('${s.key}_minute', s.time.minute);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _apply(_Slot s) async {
    try {
      if (s.enabled) {
        final ok = await _notif.requestPermission();
        if (!ok) {
          s.enabled = false;
          await _save(s);
          if (mounted) {
            setState(() {});
            _toast('Izin notifikasi ditolak. Aktifkan di pengaturan.');
          }
          return;
        }
        await _notif.scheduleDaily(
          id: s.id,
          hour: s.time.hour,
          minute: s.time.minute,
          title: s.title,
          body: s.body,
        );
        if (mounted) {
          _toast('Pengingat ${s.label} aktif setiap hari '
              'pukul ${s.time.format(context)}');
        }
      } else {
        await _notif.cancel(s.id);
        if (mounted) _toast('Pengingat ${s.label} dimatikan');
      }
      await _save(s);
    } catch (e) {
      s.enabled = false;
      if (mounted) {
        setState(() {});
        _toast('Gagal mengatur pengingat: $e');
      }
    }
  }

  Future<void> _pickTime(_Slot s) async {
    final picked = await showTimePicker(context: context, initialTime: s.time);
    if (picked == null) return;
    setState(() => s.time = picked);
    if (s.enabled) {
      await _apply(s);
    } else {
      await _save(s);
    }
  }

  /// Mengambil resep acak dari API lalu menampilkannya sebagai notifikasi.
  Future<void> _sendNow() async {
    setState(() => _sending = true);
    try {
      final ok = await _notif.requestPermission();
      if (!ok) {
        _toast('Izin notifikasi ditolak. Aktifkan di pengaturan.');
        return;
      }
      final meal = await _service.getRandomMeal();
      await _notif.showNow(
        title: 'Ide masak hari ini: ${meal.name}',
        body: 'Masakan ${meal.area} • kategori ${meal.category}',
      );
    } catch (e) {
      if (mounted) _toast('Gagal mengirim notifikasi: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengingat')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final s in _slots)
                  Card(
                    color: Colors.white,
                    child: ListTile(
                      title: Text(s.label),
                      subtitle: TextButton.icon(
                        style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () => _pickTime(s),
                        icon: const Icon(Icons.schedule_rounded, size: 18),
                        label: Text(s.time.format(context)),
                      ),
                      trailing: Switch(
                        value: s.enabled,
                        onChanged: (v) {
                          setState(() => s.enabled = v);
                          _apply(s);
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _sending ? null : _sendNow,
                  icon: const Icon(Icons.notifications_active_rounded),
                  label: Text(_sending
                      ? 'Mengambil resep...'
                      : 'Kirim notifikasi resep acak sekarang'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pengingat harian memakai zona waktu WIB (Asia/Jakarta). '
                  'Waktu tampil bisa sedikit bergeser karena penghematan baterai Android.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF777777)),
                ),
              ],
            ),
    );
  }
}
