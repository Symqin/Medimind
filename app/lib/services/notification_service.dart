import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/models.dart';

/// Layanan notifikasi lokal ketika status berubah menjadi
/// "Waktunya minum" atau "Terlewat".
class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'medimind_status_channel';
  static const String _channelName = 'Pengingat Obat MediMind';
  static const String _channelDesc =
      'Notifikasi saat jam minum obat tiba atau dosis terlewat.';

  Future<void> init() async {
    if (kIsWeb || _initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: settings);

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> tampilkanNotifikasiStatus(
    Sekat sekat,
    StatusSekat status,
  ) async {
    if (kIsWeb || !_initialized) return;

    String? title;
    String? body;

    switch (status) {
      case StatusSekat.waktunyaMinum:
        title = 'Waktunya Minum Obat';
        body = 'Sekat ${sekat.label} sudah memasuki jadwal minum obat.';
        break;
      case StatusSekat.terlewat:
        title = 'Dosis Obat Terlewat';
        body = 'Obat sekat ${sekat.label} belum diminum hingga batas waktu.';
        break;
      case StatusSekat.menunggu:
      case StatusSekat.tepatWaktu:
      case StatusSekat.terlambat:
        return;
    }

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: sekat.index + 1,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
