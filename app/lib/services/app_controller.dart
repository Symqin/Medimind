import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'medimind_repository.dart';
import 'notification_service.dart';

/// Keadaan data kotak yang sedang dipantau.
enum StatusMuatKotak {
  /// Belum ada kotak yang dipantau (belum pairing).
  tidakAda,

  /// Menunggu data pertama dari server.
  memuat,

  /// Data kotak tersedia di [AppController.device].
  siap,

  /// Kotak tidak ditemukan di server.
  tidakDitemukan,

  /// Gagal memuat (mis. jaringan); bisa dicoba lagi.
  gagal,
}

/// Pengelola state utama aplikasi (auth, perangkat terhubung, dan notifikasi lokal).
class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.notificationService,
  }) {
    _authSub = repository.watchAuthUser().listen(
      _onAuthChanged,
      onError: (Object err) {
        if (_isLoggingOut) return;
        _isAuthReady = true;
        _errorMessage = pesanKesalahan(err);
        notifyListeners();
      },
    );
  }

  final MediMindRepository repository;
  final NotificationService notificationService;

  StreamSubscription<ProfilPengguna?>? _authSub;
  StreamSubscription<PerangkatMediMind?>? _deviceSub;

  ProfilPengguna? _user;
  PerangkatMediMind? _device;
  String? _watchedDeviceId;
  String? _watchedUserId;
  StatusHarian? _previousStatus;
  StatusMuatKotak _statusMuat = StatusMuatKotak.tidakAda;

  bool _isAuthReady = false;
  bool _isBusy = false;
  bool _isLoggingOut = false;
  bool _handlingRemoteUnpair = false;

  /// ID kotak yang sedang dilepas oleh pengguna sendiri dari aplikasi.
  String? _unpairingId;

  String? _errorMessage;
  String? _noticeMessage;

  ProfilPengguna? get user => _user;
  PerangkatMediMind? get device => _device;
  StatusMuatKotak get statusMuat => _statusMuat;
  bool get isAuthReady => _isAuthReady;
  bool get isBusy => _isBusy;
  bool get isDemoMode => repository.isDemoMode;

  /// Pesan kesalahan untuk aksi terakhir (sudah dalam Bahasa Indonesia).
  String? get errorMessage => _errorMessage;

  /// Pesan informasi (bukan kesalahan), mis. kotak dilepas dari jarak jauh.
  String? get noticeMessage => _noticeMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearNotice() {
    if (_noticeMessage != null) {
      _noticeMessage = null;
      notifyListeners();
    }
  }

  void _onAuthChanged(ProfilPengguna? user) {
    final gantiAkun = user?.uid != _user?.uid;
    _isAuthReady = true;
    _user = user;

    if (gantiAkun) {
      // Pesan dari sesi sebelumnya tidak relevan lagi untuk akun berikutnya.
      _errorMessage = null;
      if (user == null) _noticeMessage = null;
    }
    if (user == null) _isLoggingOut = false;

    final nextDeviceId = user?.primaryDeviceId;
    final nextUserId = user?.uid;
    if (nextDeviceId != _watchedDeviceId || nextUserId != _watchedUserId) {
      _subscribeDevice(nextDeviceId, userId: nextUserId);
    }
    notifyListeners();
  }

  void _subscribeDevice(String? deviceId, {String? userId}) {
    _deviceSub?.cancel();
    _deviceSub = null;
    _watchedDeviceId = deviceId;
    _watchedUserId = userId ?? _user?.uid;
    _device = null;
    _previousStatus = null;
    _handlingRemoteUnpair = false;
    _statusMuat =
        deviceId == null ? StatusMuatKotak.tidakAda : StatusMuatKotak.memuat;

    if (deviceId == null) return;

    _deviceSub = repository.watchDevice(deviceId).listen(
      (dev) {
        if (_isLoggingOut || _unpairingId == deviceId) return;
        if (!repository.isDemoMode &&
            _user != null &&
            dev != null &&
            dev.owner != _user!.uid) {
          _handleRemoteUnpair(deviceId);
          return;
        }

        final prev = _previousStatus;
        if (dev != null && prev != null) {
          for (final sekat in Sekat.values) {
            final baru = dev.status[sekat];
            final lama = prev[sekat];
            if (baru != lama &&
                (baru == StatusSekat.waktunyaMinum ||
                    baru == StatusSekat.terlewat)) {
              notificationService.tampilkanNotifikasiStatus(sekat, baru);
            }
          }
        }

        _device = dev;
        _previousStatus = dev?.status;
        _statusMuat =
            dev == null ? StatusMuatKotak.tidakDitemukan : StatusMuatKotak.siap;
        if (dev != null && _errorMessage != null) _errorMessage = null;
        notifyListeners();
      },
      onError: (Object err) {
        if (_isLoggingOut || _unpairingId == deviceId) return;
        if (!repository.isDemoMode && _user != null && _isPermissionError(err)) {
          _handleRemoteUnpair(deviceId);
          return;
        }
        _statusMuat = StatusMuatKotak.gagal;
        _errorMessage = pesanKesalahan(err);
        notifyListeners();
      },
    );
  }

  /// Memuat ulang data kotak setelah gagal.
  void muatUlangKotak() {
    _errorMessage = null;
    _subscribeDevice(_user?.primaryDeviceId, userId: _user?.uid);
    notifyListeners();
  }

  Future<void> _handleRemoteUnpair(String deviceId) async {
    if (_handlingRemoteUnpair) return;
    _handlingRemoteUnpair = true;
    _deviceSub?.cancel();
    _deviceSub = null;
    _watchedDeviceId = null;
    _device = null;
    _previousStatus = null;
    _statusMuat = StatusMuatKotak.tidakAda;
    _noticeMessage =
        'Kotak $deviceId telah dilepas dari perangkat. Silakan hubungkan kembali jika diperlukan.';
    notifyListeners();
    try {
      await repository.detachLocalDeviceLink(deviceId);
    } catch (_) {}
  }

  Future<bool> login(String email, String password) =>
      _runAction(() => repository.login(email, password));

  Future<bool> loginWithGoogle() => _runAction(repository.loginWithGoogle);

  Future<bool> register(String nama, String email, String password) =>
      _runAction(() => repository.register(nama, email, password));

  Future<bool> pairDevice(String idKotak, String pairCode) {
    _noticeMessage = null;
    return _runAction(() => repository.pairDevice(idKotak, pairCode));
  }

  Future<bool> updateJadwal(JadwalHarian jadwal) {
    final id = _device?.id ?? _user?.primaryDeviceId;
    if (id == null) return Future.value(false);
    return _runAction(() => repository.updateJadwal(id, jadwal));
  }

  Future<bool> muteBuzzer() {
    final id = _device?.id ?? _user?.primaryDeviceId;
    if (id == null) return Future.value(false);
    return _runAction(() => repository.muteBuzzer(id));
  }

  /// Melepas kotak atas permintaan pengguna. Listener kotak dihentikan dulu agar
  /// perubahan `owner` tidak dianggap sebagai pelepasan dari jarak jauh.
  Future<bool> unpairCurrentDevice() async {
    final id = _device?.id ?? _user?.primaryDeviceId;
    if (id == null) return false;

    _unpairingId = id;
    _deviceSub?.cancel();
    _deviceSub = null;

    final ok = await _runAction(() => repository.unpairDevice(id));
    _unpairingId = null;

    if (ok) {
      // Profil akun mungkin sudah lebih dulu pindah ke kotak lain; jangan ganggu.
      if (_watchedDeviceId == id) {
        _device = null;
        _previousStatus = null;
        _watchedDeviceId = null;
        _statusMuat = StatusMuatKotak.tidakAda;
      }
      _noticeMessage = 'Kotak $id sudah dilepas dari akun Anda.';
      notifyListeners();
    } else {
      // Gagal: pantau lagi kotak yang sama, simpan pesan kesalahannya.
      final pesan = _errorMessage;
      _subscribeDevice(_user?.primaryDeviceId, userId: _user?.uid);
      _errorMessage = pesan;
      notifyListeners();
    }
    return ok;
  }

  /// Keluar dari akun. Semua listener dihentikan dulu supaya tidak ada error
  /// `permission-denied` yang muncul setelah sesi berakhir.
  Future<void> logout() async {
    _isLoggingOut = true;
    _deviceSub?.cancel();
    _deviceSub = null;
    _watchedDeviceId = null;
    _device = null;
    _previousStatus = null;
    _statusMuat = StatusMuatKotak.tidakAda;
    _errorMessage = null;
    _noticeMessage = null;
    final ok = await _runAction(repository.logout);
    if (!ok) {
      // Logout gagal: sesi masih aktif, pantau lagi kotak yang sama.
      _isLoggingOut = false;
      final pesan = _errorMessage;
      _subscribeDevice(_user?.primaryDeviceId, userId: _user?.uid);
      _errorMessage = pesan;
      notifyListeners();
    }
  }

  Future<void> simulasiStatus(Sekat sekat, StatusSekat status) async {
    final id = _device?.id;
    if (id == null) return;
    await repository.simulasiStatus(id, sekat, status);
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _errorMessage = pesanKesalahan(e);
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _deviceSub?.cancel();
    super.dispose();
  }
}

bool _isPermissionError(Object err) {
  final t = err.toString().toLowerCase();
  return t.contains('permission-denied') ||
      t.contains('permission_denied') ||
      t.contains('permission denied');
}

/// Menerjemahkan error apa pun menjadi pesan Bahasa Indonesia yang ramah.
/// Detail teknis hanya dicetak ke log debug, tidak ditampilkan ke pengguna.
String pesanKesalahan(Object err) {
  if (err is MediMindException) return err.message;
  debugPrint('MediMind error: $err');

  final t = err.toString().toLowerCase();
  if (_isPermissionError(err)) {
    return 'Akses ke data ditolak. Coba keluar lalu masuk kembali.';
  }
  if (t.contains('network') ||
      t.contains('unavailable') ||
      t.contains('timeout') ||
      t.contains('disconnected') ||
      t.contains('socket')) {
    return 'Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi.';
  }
  if (t.contains('too-many-requests')) {
    return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
  }
  if (t.contains('popup-closed') || t.contains('cancelled-popup')) {
    return 'Jendela masuk Google ditutup sebelum selesai.';
  }
  return 'Terjadi kesalahan. Coba lagi sebentar lagi.';
}
