import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medimind/models/models.dart';
import 'package:medimind/services/app_controller.dart';
import 'package:medimind/services/medimind_repository.dart';
import 'package:medimind/services/notification_service.dart';
import 'package:medimind/utils/date_format_id.dart';

class _FakeFirebaseLikeRepository implements MediMindRepository {
  final _authController = StreamController<ProfilPengguna?>.broadcast();
  final _deviceController = StreamController<PerangkatMediMind?>.broadcast();
  final List<String> detachedDeviceIds = [];
  int watchDeviceCalls = 0;

  @override
  bool get isDemoMode => false;

  @override
  Stream<ProfilPengguna?> watchAuthUser() => _authController.stream;

  @override
  Stream<PerangkatMediMind?> watchDevice(String idKotak) {
    watchDeviceCalls++;
    return _deviceController.stream;
  }

  @override
  Future<void> detachLocalDeviceLink(String idKotak) async {
    detachedDeviceIds.add(idKotak);
    _authController.add(
      const ProfilPengguna(
        uid: 'uid-keluarga',
        nama: 'Syahril',
        email: 'keluarga@medimind.id',
        deviceIds: [],
      ),
    );
  }

  void emitUser(ProfilPengguna? user) => _authController.add(user);

  void emitDevice(PerangkatMediMind? device) => _deviceController.add(device);

  void emitDeviceError(Object err) => _deviceController.addError(err);

  void emitAuthError(Object err) => _authController.addError(err);

  /// Dipanggil saat logout/unpair untuk meniru urutan event Firebase sungguhan.
  void Function()? onLogout;
  void Function(String id)? onUnpair;

  @override
  Future<void> login(String email, String password) async {}

  @override
  Future<void> loginWithGoogle() async {}

  @override
  Future<void> register(String nama, String email, String password) async {}

  @override
  Future<void> logout() async {
    onLogout?.call();
  }

  @override
  Future<void> pairDevice(String idKotak, String pairCode) async {}

  @override
  Future<void> unpairDevice(String idKotak) async {
    onUnpair?.call(idKotak);
  }

  @override
  Future<void> updateJadwal(String idKotak, JadwalHarian jadwal) async {}

  @override
  Future<void> muteBuzzer(String idKotak) async {}

  @override
  Future<void> simulasiStatus(
    String idKotak,
    Sekat sekat,
    StatusSekat status,
  ) async {}

  @override
  void dispose() {
    _authController.close();
    _deviceController.close();
  }
}

void main() {
  test('AppController otomatis melepas kotak saat owner di perangkat menjadi null', () async {
    final repo = _FakeFirebaseLikeRepository();
    final controller = AppController(
      repository: repo,
      notificationService: NotificationService(),
    );

    repo.emitUser(
      const ProfilPengguna(
        uid: 'uid-keluarga',
        nama: 'Syahril',
        email: 'keluarga@medimind.id',
        deviceIds: ['MM-000843'],
      ),
    );
    await Future<void>.delayed(Duration.zero);

    repo.emitDevice(
      PerangkatMediMind(
        id: 'MM-000843',
        owner: 'uid-keluarga',
        online: true,
        lastSeen: DateTime(2026, 12, 14, 12, 30),
        jadwal: JadwalHarian.defaultJadwal(),
        status: StatusHarian.initial(),
        riwayat: const [],
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.device?.id, 'MM-000843');

    // Simulasi tombol fisik di ESP32 menekan unpair (owner menjadi null).
    repo.emitDevice(
      PerangkatMediMind(
        id: 'MM-000843',
        owner: null,
        online: true,
        lastSeen: DateTime(2026, 12, 14, 12, 32),
        jadwal: JadwalHarian.defaultJadwal(),
        status: StatusHarian.initial(),
        riwayat: const [],
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(repo.detachedDeviceIds, ['MM-000843']);
    expect(controller.device, isNull);
    expect(controller.user?.primaryDeviceId, isNull);
    expect(
      controller.noticeMessage,
      contains('MM-000843 telah dilepas dari perangkat'),
    );

    controller.dispose();
    repo.dispose();
  });

  test('AppController berlangganan ulang saat user berganti walau ID kotak sama', () async {
    final repo = _FakeFirebaseLikeRepository();
    final controller = AppController(
      repository: repo,
      notificationService: NotificationService(),
    );

    repo.emitUser(
      const ProfilPengguna(
        uid: 'akun-a',
        nama: 'Akun A',
        email: 'a@medimind.id',
        deviceIds: ['MM-000843'],
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(repo.watchDeviceCalls, 1);

    repo.emitUser(
      const ProfilPengguna(
        uid: 'akun-b',
        nama: 'Akun B',
        email: 'b@medimind.id',
        deviceIds: ['MM-000843'],
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(repo.watchDeviceCalls, 2);

    controller.dispose();
    repo.dispose();
  });

  test('PerangkatMediMind.fromMap mengisolasi riwayat akun saat overrideRiwayat aktif', () {
    final rawDevice = <Object?, Object?>{
      'owner': 'akun-b',
      'online': true,
      'lastSeen': 1797236422,
      'riwayat': {
        '2026-12-14_pagi': {
          'sekat': 'pagi',
          'tanggal': '2026-12-14',
          'jam': '07:02',
          'hasil': 'tepat',
          'selisih': 2,
        },
      },
    };

    final akunKosong = PerangkatMediMind.fromMap(
      'MM-000843',
      rawDevice,
      rawRiwayatOverride: null,
      overrideRiwayat: true,
    );
    expect(akunKosong.riwayat, isEmpty);

    final akunB = PerangkatMediMind.fromMap(
      'MM-000843',
      rawDevice,
      rawRiwayatOverride: {
        '2026-12-14_siang': {
          'sekat': 'siang',
          'tanggal': '2026-12-14',
          'jam': '12:05',
          'hasil': 'tepat',
          'selisih': 5,
        },
      },
      overrideRiwayat: true,
    );
    expect(akunB.riwayat.length, 1);
    expect(akunB.riwayat.first.sekat, Sekat.siang);
  });

  test('isOnlineSekarang mendeteksi offline jika lastSeen > 90 detik dan formatTerakhirAktif toleran skew', () {
    final now = DateTime(2026, 12, 14, 19, 10, 0);
    final devBaru = PerangkatMediMind(
      id: 'MM-000843',
      owner: 'akun-a',
      online: true,
      lastSeen: now.subtract(const Duration(seconds: 30)),
      jadwal: JadwalHarian.defaultJadwal(),
      status: StatusHarian.initial(),
      riwayat: const [],
    );
    expect(devBaru.isOnlineSekarang(sekarang: now), isTrue);

    final devMati = devBaru.copyWith(
      lastSeen: now.subtract(const Duration(seconds: 120)),
    );
    expect(devMati.isOnlineSekarang(sekarang: now), isFalse);

    final lebihCepat2Detik = now.add(const Duration(seconds: 2));
    expect(
      devBaru.copyWith(lastSeen: lebihCepat2Detik).isOnlineSekarang(sekarang: now),
      isTrue,
    );
    expect(
      formatTerakhirAktif(lebihCepat2Detik, sekarang: now),
      'Baru saja',
    );
  });

  group('State logout dan lepas pairing', () {
    const userDenganKotak = ProfilPengguna(
      uid: 'uid-keluarga',
      nama: 'Syahril',
      email: 'keluarga@medimind.id',
      deviceIds: ['MM-000843'],
    );
    PerangkatMediMind kotak({String? owner = 'uid-keluarga'}) => PerangkatMediMind(
          id: 'MM-000843',
          owner: owner,
          online: true,
          lastSeen: DateTime(2026, 12, 14, 12, 30),
          jadwal: JadwalHarian.defaultJadwal(),
          status: StatusHarian.initial(),
          riwayat: const [],
        );

    Future<(AppController, _FakeFirebaseLikeRepository)> siapkan() async {
      final repo = _FakeFirebaseLikeRepository();
      final controller = AppController(
        repository: repo,
        notificationService: NotificationService(),
      );
      repo.emitUser(userDenganKotak);
      await Future<void>.delayed(Duration.zero);
      repo.emitDevice(kotak());
      await Future<void>.delayed(Duration.zero);
      return (controller, repo);
    }

    test('logout tidak menampilkan error permission-denied dari listener lama', () async {
      final (controller, repo) = await siapkan();
      repo.onLogout = () {
        // Firebase mencabut izin sebelum authStateChanges mengirim null.
        repo.emitDeviceError(Exception(
            '[firebase_database/permission-denied] permission_denied at /devices/MM-000843'));
        repo.emitAuthError(Exception(
            '[firebase_database/permission-denied] permission_denied at /users/uid-keluarga'));
      };

      await controller.logout();
      repo.emitUser(null);
      await Future<void>.delayed(Duration.zero);

      expect(controller.user, isNull);
      expect(controller.errorMessage, isNull);
      expect(controller.noticeMessage, isNull);
      expect(repo.detachedDeviceIds, isEmpty);

      controller.dispose();
      repo.dispose();
    });

    test('lepas pairing oleh pengguna tidak dianggap pelepasan jarak jauh', () async {
      final (controller, repo) = await siapkan();
      repo.onUnpair = (_) {
        // Setelah owner dihapus, listener kotak lama menerima owner null / izin ditolak.
        repo.emitDevice(kotak(owner: null));
        repo.emitDeviceError(Exception('permission-denied'));
      };

      final ok = await controller.unpairCurrentDevice();
      repo.emitUser(const ProfilPengguna(
        uid: 'uid-keluarga',
        nama: 'Syahril',
        email: 'keluarga@medimind.id',
        deviceIds: [],
      ));
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue);
      expect(controller.errorMessage, isNull);
      expect(controller.noticeMessage, 'Kotak MM-000843 sudah dilepas dari akun Anda.');
      expect(controller.device, isNull);
      expect(controller.statusMuat, StatusMuatKotak.tidakAda);
      expect(repo.detachedDeviceIds, isEmpty);

      controller.dispose();
      repo.dispose();
    });

    test('error jaringan tampil sebagai pesan ramah dan bisa dicoba lagi', () async {
      final (controller, repo) = await siapkan();
      repo.emitDeviceError(Exception('[firebase_database/unavailable] network error'));
      await Future<void>.delayed(Duration.zero);

      expect(controller.statusMuat, StatusMuatKotak.gagal);
      expect(controller.errorMessage, contains('Tidak dapat terhubung ke server'));
      expect(controller.errorMessage, isNot(contains('firebase')));

      controller.dispose();
      repo.dispose();
    });
  });
}
