import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'medimind_repository.dart';
import 'notification_service.dart';

/// Pengelola state utama aplikasi (auth, perangkat terhubung, dan notifikasi lokal).
class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.notificationService,
  }) {
    _authSub = repository.watchAuthUser().listen(
      _onAuthChanged,
      onError: (Object err) {
        _errorMessage = err.toString();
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
  bool _isAuthReady = false;
  bool _isBusy = false;
  bool _handlingRemoteUnpair = false;
  String? _errorMessage;

  ProfilPengguna? get user => _user;
  PerangkatMediMind? get device => _device;
  bool get isAuthReady => _isAuthReady;
  bool get isBusy => _isBusy;
  bool get isDemoMode => repository.isDemoMode;
  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void _onAuthChanged(ProfilPengguna? user) {
    _isAuthReady = true;
    _user = user;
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

    if (deviceId == null) return;

    _deviceSub = repository.watchDevice(deviceId).listen(
      (dev) {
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
        notifyListeners();
      },
      onError: (Object err) {
        if (!repository.isDemoMode &&
            _user != null &&
            err.toString().toLowerCase().contains('permission')) {
          _handleRemoteUnpair(deviceId);
          return;
        }
        _errorMessage = err.toString();
        notifyListeners();
      },
    );
  }

  Future<void> _handleRemoteUnpair(String deviceId) async {
    if (_handlingRemoteUnpair) return;
    _handlingRemoteUnpair = true;
    _deviceSub?.cancel();
    _deviceSub = null;
    _watchedDeviceId = null;
    _device = null;
    _previousStatus = null;
    _errorMessage =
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

  Future<bool> pairDevice(String idKotak, String pairCode) =>
      _runAction(() => repository.pairDevice(idKotak, pairCode));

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

  Future<bool> unpairCurrentDevice() {
    final id = _device?.id ?? _user?.primaryDeviceId;
    if (id == null) return Future.value(false);
    return _runAction(() => repository.unpairDevice(id));
  }

  Future<void> logout() => _runAction(repository.logout);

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
    } on MediMindException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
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
