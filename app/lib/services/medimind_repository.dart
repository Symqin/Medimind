import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/models.dart';
import '../utils/date_format_id.dart';

/// Pengecualian bisnis/jaringan dengan pesan Bahasa Indonesia untuk UI.
class MediMindException implements Exception {
  const MediMindException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak akses data antara UI MediMind dengan Firebase atau Mode Demo Lokal.
abstract class MediMindRepository {
  bool get isDemoMode;

  Stream<ProfilPengguna?> watchAuthUser();

  Future<void> login(String email, String password);

  Future<void> loginWithGoogle();

  Future<void> register(String nama, String email, String password);

  Future<void> logout();

  Future<void> pairDevice(String idKotak, String pairCode);

  Future<void> unpairDevice(String idKotak);

  Future<void> detachLocalDeviceLink(String idKotak);

  Stream<PerangkatMediMind?> watchDevice(String idKotak);

  Future<void> updateJadwal(String idKotak, JadwalHarian jadwal);

  Future<void> muteBuzzer(String idKotak);

  Future<void> simulasiStatus(
    String idKotak,
    Sekat sekat,
    StatusSekat status,
  );

  void dispose();
}

/// Implementasi produksi menggunakan Firebase Authentication + Realtime Database.
class FirebaseMediMindRepository implements MediMindRepository {
  FirebaseMediMindRepository({
    FirebaseAuth? auth,
    FirebaseDatabase? database,
    this.googleServerClientId,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _db = database ?? FirebaseDatabase.instance;

  final FirebaseAuth _auth;
  final FirebaseDatabase _db;
  final String? googleServerClientId;
  bool _googleInitialized = false;

  @override
  bool get isDemoMode => false;

  /// Listener profil `users/{uid}` yang sedang aktif; dibatalkan sebelum logout
  /// agar server tidak mengirim error `permission-denied` setelah sesi berakhir.
  StreamSubscription<DatabaseEvent>? _profileSub;

  @override
  Stream<ProfilPengguna?> watchAuthUser() {
    late StreamController<ProfilPengguna?> controller;
    StreamSubscription<User?>? authSub;

    controller = StreamController<ProfilPengguna?>(
      onListen: () {
        authSub = _auth.authStateChanges().listen(
          (user) {
            // Ganti listener profil setiap kali akun berubah (pola switchMap).
            _profileSub?.cancel();
            _profileSub = null;
            if (user == null) {
              controller.add(null);
              return;
            }
            _profileSub = _db.ref('users/${user.uid}').onValue.listen(
              (event) {
                if (controller.isClosed) return;
                controller.add(_profilDari(user, event.snapshot.value));
              },
              onError: (Object err, StackTrace st) {
                // Error dari sesi yang sudah keluar/berganti akun diabaikan.
                if (controller.isClosed || _auth.currentUser?.uid != user.uid) {
                  return;
                }
                controller.addError(err, st);
              },
            );
          },
          onError: (Object err, StackTrace st) {
            if (!controller.isClosed) controller.addError(err, st);
          },
        );
      },
      onCancel: () async {
        await _profileSub?.cancel();
        _profileSub = null;
        await authSub?.cancel();
      },
    );
    return controller.stream;
  }

  ProfilPengguna _profilDari(User user, Object? raw) {
    var nama = user.displayName ?? '';
    final deviceIds = <String>[];
    if (raw is Map<Object?, Object?>) {
      final dbNama = raw['nama']?.toString().trim();
      if (dbNama != null && dbNama.isNotEmpty) {
        nama = dbNama;
      }
      final rawDevices = raw['devices'];
      if (rawDevices is Map<Object?, Object?>) {
        rawDevices.forEach((key, value) {
          if (value == true) {
            deviceIds.add(key.toString());
          }
        });
      }
    }
    return ProfilPengguna(
      uid: user.uid,
      nama: nama.isEmpty ? 'Keluarga MediMind' : nama,
      email: user.email ?? '',
      deviceIds: List.unmodifiable(deviceIds),
    );
  }

  @override
  Future<void> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw MediMindException(_terjemahkanAuthError(e));
    }
  }

  @override
  Future<void> loginWithGoogle() async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        cred = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        if (!_googleInitialized) {
          await GoogleSignIn.instance.initialize(
            serverClientId: googleServerClientId,
          );
          _googleInitialized = true;
        }
        final googleUser = await GoogleSignIn.instance.authenticate();
        final idToken = googleUser.authentication.idToken;
        if (idToken == null || idToken.isEmpty) {
          throw const MediMindException(
            'Token autentikasi Google tidak ditemukan.',
          );
        }
        final credential = GoogleAuthProvider.credential(idToken: idToken);
        cred = await _auth.signInWithCredential(credential);
      }

      final user = cred.user;
      if (user != null) {
        final namaRef = _db.ref('users/${user.uid}/nama');
        final snap = await namaRef.get();
        if (!snap.exists) {
          final displayName = user.displayName?.trim();
          await namaRef.set(
            (displayName != null && displayName.isNotEmpty)
                ? displayName
                : 'Keluarga MediMind',
          );
        }
      }
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return;
      }
      throw MediMindException(
        'Gagal masuk dengan Google: ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      throw MediMindException(_terjemahkanAuthError(e));
    }
  }

  @override
  Future<void> register(String nama, String email, String password) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = cred.user;
      if (user == null) {
        throw const MediMindException('Gagal membuat akun pengguna.');
      }
      await user.updateDisplayName(nama.trim());
      await _db.ref('users/${user.uid}').set({
        'nama': nama.trim(),
        'devices': <String, bool>{},
      });
    } on FirebaseAuthException catch (e) {
      throw MediMindException(_terjemahkanAuthError(e));
    }
  }

  @override
  Future<void> logout() async {
    // Hentikan listener profil dulu, baru keluar dari sesi Firebase.
    await _profileSub?.cancel();
    _profileSub = null;
    if (!kIsWeb && _googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  @override
  Future<void> pairDevice(String idKotak, String pairCode) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const MediMindException('Sesi login tidak ditemukan.');
    }

    final cleanId = idKotak.trim().toUpperCase();
    final cleanCode = pairCode.trim();
    final deviceRef = _db.ref('devices/$cleanId');

    // Kotak yang belum punya pemilik tidak bisa dibaca dari aplikasi.
    // Kode pairing dicocokkan oleh security rules saat klaim (field claimCode),
    // jadi aplikasi langsung mencoba klaim dan membaca hasilnya dari izin server.

    // Pakai jadwal yang tersimpan pada akun ini (atau default bersih untuk akun baru).
    var jadwalAkun = JadwalHarian.defaultJadwal();
    final userJadwalRef = _db.ref('users/${user.uid}/jadwal');
    final userJadwalSnap = await userJadwalRef.get();
    if (userJadwalSnap.exists && userJadwalSnap.value is Map<Object?, Object?>) {
      jadwalAkun = JadwalHarian.fromMap(
        userJadwalSnap.value as Map<Object?, Object?>,
      );
    } else {
      await userJadwalRef.set(jadwalAkun.toMap());
    }

    final hariIni = formatTanggalKey(DateTime.now());
    final statusAkunHariIni = {
      for (final sekat in Sekat.values) sekat: StatusSekat.menunggu,
    };
    final userRiwayatSnap = await _db.ref('users/${user.uid}/riwayat').get();
    if (userRiwayatSnap.exists &&
        userRiwayatSnap.value is Map<Object?, Object?>) {
      final latestPerSekat = <Sekat, EntriRiwayat>{};
      final rawMap = userRiwayatSnap.value as Map<Object?, Object?>;
      rawMap.forEach((key, value) {
        if (value is Map<Object?, Object?>) {
          final entry = EntriRiwayat.fromMap(key.toString(), value);
          if (entry.tanggal == hariIni) {
            final prev = latestPerSekat[entry.sekat];
            if (prev == null || entry.id.compareTo(prev.id) > 0) {
              latestPerSekat[entry.sekat] = entry;
            }
          }
        }
      });
      latestPerSekat.forEach((sekat, entry) {
        statusAkunHariIni[sekat] = switch (entry.hasil) {
          HasilRiwayat.tepat => StatusSekat.tepatWaktu,
          HasilRiwayat.terlambat => StatusSekat.terlambat,
          HasilRiwayat.terlewat => StatusSekat.terlewat,
        };
      });
    }

    try {
      await deviceRef.update({
        'owner': user.uid,
        'pairCode': null,
        'claimCode': cleanCode,
        'jadwal': jadwalAkun.toMap(),
        'muteBuzzer': false,
        'status': {
          'tanggal': hariIni,
          'pagi': statusAkunHariIni[Sekat.pagi]!.label,
          'siang': statusAkunHariIni[Sekat.siang]!.label,
          'malam': statusAkunHariIni[Sekat.malam]!.label,
        },
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' ||
          e.message?.toLowerCase().contains('permission') == true) {
        throw const MediMindException(
          'ID kotak atau kode pairing salah, atau kotak sudah terhubung ke akun lain. '
          'Pastikan kotak menyala, terhubung WiFi, dan kode sesuai layar OLED.',
        );
      }
      rethrow;
    }
    // Kode klaim tidak dibutuhkan lagi setelah pairing berhasil.
    try {
      await deviceRef.child('claimCode').remove();
    } catch (_) {}
    await _db.ref('users/${user.uid}/devices/$cleanId').set(true);
  }

  @override
  Future<void> unpairDevice(String idKotak) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final cleanId = idKotak.trim().toUpperCase();
    try {
      await _db.ref('devices/$cleanId/owner').set(null);
    } on FirebaseException catch (e) {
      // Kotak sudah tidak bisa diakses (mis. sudah dilepas dari kotak): cukup
      // hapus tautan di akun. Error lain (mis. jaringan) dilaporkan ke pengguna.
      if (e.code != 'permission-denied') rethrow;
    }
    await _db.ref('users/${user.uid}/devices/$cleanId').remove();
  }

  @override
  Future<void> detachLocalDeviceLink(String idKotak) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final cleanId = idKotak.trim().toUpperCase();
    await _db.ref('users/${user.uid}/devices/$cleanId').remove();
  }

  @override
  Stream<PerangkatMediMind?> watchDevice(String idKotak) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(null);
    }
    final cleanId = idKotak.trim().toUpperCase();
    late StreamController<PerangkatMediMind?> controller;
    StreamSubscription<DatabaseEvent>? deviceSub;
    StreamSubscription<DatabaseEvent>? riwayatSub;

    Map<Object?, Object?>? latestDeviceRaw;
    Map<Object?, Object?>? latestRiwayatRaw;
    var hasDevice = false;
    var hasRiwayat = false;

    void emitIfReady() {
      if (controller.isClosed || !hasDevice) return;
      final devRaw = latestDeviceRaw;
      if (devRaw == null) {
        controller.add(null);
        return;
      }
      if (!hasRiwayat) return;
      controller.add(
        PerangkatMediMind.fromMap(
          cleanId,
          devRaw,
          rawRiwayatOverride: latestRiwayatRaw,
          overrideRiwayat: true,
        ),
      );
    }

    controller = StreamController<PerangkatMediMind?>(
      onListen: () {
        deviceSub = _db.ref('devices/$cleanId').onValue.listen(
          (event) {
            hasDevice = true;
            final raw = event.snapshot.value;
            latestDeviceRaw = raw is Map<Object?, Object?> ? raw : null;
            emitIfReady();
          },
          onError: (Object err, StackTrace st) {
            if (!controller.isClosed) {
              controller.addError(err, st);
            }
          },
        );
        riwayatSub = _db.ref('users/${user.uid}/riwayat').onValue.listen(
          (event) {
            hasRiwayat = true;
            final raw = event.snapshot.value;
            latestRiwayatRaw = raw is Map<Object?, Object?> ? raw : null;
            emitIfReady();
          },
          onError: (Object err, StackTrace st) {
            if (!controller.isClosed) {
              controller.addError(err, st);
            }
          },
        );
      },
      onCancel: () async {
        await deviceSub?.cancel();
        await riwayatSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> updateJadwal(String idKotak, JadwalHarian jadwal) async {
    final cleanId = idKotak.trim().toUpperCase();
    JadwalHarian? oldJadwal;
    final oldSnap = await _db.ref('devices/$cleanId/jadwal').get();
    if (oldSnap.exists && oldSnap.value is Map<Object?, Object?>) {
      oldJadwal = JadwalHarian.fromMap(
        oldSnap.value as Map<Object?, Object?>,
      );
    }

    final changedSekat = <Sekat>{};
    for (final sekat in Sekat.values) {
      if (oldJadwal == null || oldJadwal[sekat] != jadwal[sekat]) {
        changedSekat.add(sekat);
      }
    }

    await _db.ref('devices/$cleanId/jadwal').set(jadwal.toMap());
    final user = _auth.currentUser;
    if (user != null) {
      await _db.ref('users/${user.uid}/jadwal').set(jadwal.toMap());
    }

    if (changedSekat.isEmpty) return;

    // Aturan sama dengan firmware: jam baru yang berlaku hari ini me-reset status dan menghapus
    // riwayat hari ini sekat itu; jam yang sudah lewat berlaku besok dan catatan hari ini tetap.
    final now = DateTime.now();
    final hariIni = formatTanggalKey(now);
    final statusSnap = await _db.ref('devices/$cleanId/status').get();
    final rawStatus = statusSnap.value is Map<Object?, Object?>
        ? statusSnap.value as Map<Object?, Object?>
        : null;
    final statusHariIni = rawStatus?['tanggal']?.toString() == hariIni
        ? StatusHarian.fromMap(rawStatus)
        : StatusHarian.initial();
    final reset = changedSekat
        .where((s) => sekatDiResetSaatJadwalBerubah(statusHariIni[s], jadwal[s], now))
        .toList();
    if (reset.isEmpty) return;

    final deviceUpdates = <String, Object?>{'status/tanggal': hariIni};
    for (final sekat in reset) {
      deviceUpdates['status/${sekat.key}'] = StatusSekat.menunggu.label;
      if (statusHariIni[sekat] == StatusSekat.waktunyaMinum) {
        deviceUpdates['muteBuzzer'] = false;
      }
    }
    await _db.ref('devices/$cleanId').update(deviceUpdates);

    final hapus = reset.where((s) => jadwalBerlakuHariIni(jadwal[s], now));
    if (user != null && hapus.isNotEmpty) {
      await _db.ref('users/${user.uid}/riwayat').update({
        for (final sekat in hapus) '${hariIni}_${sekat.key}': null,
      });
    }
  }

  @override
  Future<void> muteBuzzer(String idKotak) async {
    final cleanId = idKotak.trim().toUpperCase();
    await _db.ref('devices/$cleanId/muteBuzzer').set(true);
  }

  @override
  Future<void> simulasiStatus(
    String idKotak,
    Sekat sekat,
    StatusSekat status,
  ) async {
    // Tidak tersedia pada mode Firebase produksi; status datang dari ESP32.
  }

  String _terjemahkanAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'invalid-credential':
      case 'wrong-password':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi.';
    }
  }

  @override
  void dispose() {}
}

/// Implementasi mode demo lokal saat proyek Firebase belum dikonfigurasi.
class DemoMediMindRepository implements MediMindRepository {
  DemoMediMindRepository({bool startLoggedIn = false}) {
    _seedData();
    if (startLoggedIn) {
      _currentUser = const ProfilPengguna(
        uid: 'demo-user-01',
        nama: 'Keluarga Budi (Demo)',
        email: 'keluarga@medimind.id',
        deviceIds: ['MM-A1B2C3'],
      );
    }
  }

  final _authController = StreamController<ProfilPengguna?>.broadcast();
  final _deviceControllers =
      <String, StreamController<PerangkatMediMind?>>{};
  final _devices = <String, PerangkatMediMind>{};
  final _pairCodes = <String, String>{};
  ProfilPengguna? _currentUser;

  void _seedData() {
    final now = DateTime.now();
    final riwayat = _buatRiwayatContoh(now);
    const id = 'MM-A1B2C3';
    _pairCodes[id] = '482915';
    _devices[id] = PerangkatMediMind(
      id: id,
      owner: null,
      online: true,
      lastSeen: now.subtract(const Duration(minutes: 1)),
      jadwal: JadwalHarian.defaultJadwal(),
      status: const StatusHarian(
        status: {
          Sekat.pagi: StatusSekat.tepatWaktu,
          Sekat.siang: StatusSekat.waktunyaMinum,
          Sekat.malam: StatusSekat.menunggu,
        },
      ),
      riwayat: riwayat,
    );
  }

  List<EntriRiwayat> _buatRiwayatContoh(DateTime now) {
    final list = <EntriRiwayat>[];
    var counter = 1;
    for (var dayOffset = 13; dayOffset >= 0; dayOffset--) {
      final date = now.subtract(Duration(days: dayOffset));
      final tanggal = formatTanggalKey(date);

      if (dayOffset == 0) {
        // Hari ini: pagi sudah tepat waktu, siang & malam belum dicatat.
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.pagi,
            tanggal: tanggal,
            jam: '07:04',
            hasil: HasilRiwayat.tepat,
            selisih: 4,
          ),
        );
        continue;
      }

      // Pagi
      list.add(
        EntriRiwayat(
          id: 'demo-${counter++}',
          sekat: Sekat.pagi,
          tanggal: tanggal,
          jam: dayOffset % 5 == 0 ? '06:53' : '07:05',
          hasil: HasilRiwayat.tepat,
          selisih: dayOffset % 5 == 0 ? -7 : 5,
        ),
      );

      // Siang
      if (dayOffset == 6 || dayOffset == 11) {
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.siang,
            tanggal: tanggal,
            jam: '-',
            hasil: HasilRiwayat.terlewat,
            selisih: null,
          ),
        );
      } else if (dayOffset % 3 == 0) {
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.siang,
            tanggal: tanggal,
            jam: '12:18',
            hasil: HasilRiwayat.terlambat,
            selisih: 18,
          ),
        );
      } else {
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.siang,
            tanggal: tanggal,
            jam: '12:03',
            hasil: HasilRiwayat.tepat,
            selisih: 3,
          ),
        );
      }

      // Malam
      if (dayOffset == 8) {
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.malam,
            tanggal: tanggal,
            jam: '19:22',
            hasil: HasilRiwayat.terlambat,
            selisih: 22,
          ),
        );
      } else {
        list.add(
          EntriRiwayat(
            id: 'demo-${counter++}',
            sekat: Sekat.malam,
            tanggal: tanggal,
            jam: '19:02',
            hasil: HasilRiwayat.tepat,
            selisih: 2,
          ),
        );
      }
    }

    list.sort((a, b) {
      final d = b.tanggal.compareTo(a.tanggal);
      if (d != 0) return d;
      return b.jam.compareTo(a.jam);
    });
    return list;
  }

  @override
  bool get isDemoMode => true;

  @override
  Stream<ProfilPengguna?> watchAuthUser() async* {
    yield _currentUser;
    yield* _authController.stream;
  }

  @override
  Future<void> login(String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.length < 6) {
      throw const MediMindException(
        'Masukkan email yang valid dan kata sandi minimal 6 karakter.',
      );
    }
    _currentUser = ProfilPengguna(
      uid: 'demo-user-01',
      nama: cleanEmail.split('@').first,
      email: cleanEmail,
      deviceIds: _devices.values
          .where((d) => d.owner == 'demo-user-01')
          .map((d) => d.id)
          .toList(),
    );
    _authController.add(_currentUser);
  }

  @override
  Future<void> loginWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _currentUser = ProfilPengguna(
      uid: 'demo-user-01',
      nama: 'Keluarga Google (Demo)',
      email: 'keluarga.google@gmail.com',
      deviceIds: _devices.values
          .where((d) => d.owner == 'demo-user-01')
          .map((d) => d.id)
          .toList(),
    );
    _authController.add(_currentUser);
  }

  @override
  Future<void> register(String nama, String email, String password) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (nama.trim().isEmpty) {
      throw const MediMindException('Nama tidak boleh kosong.');
    }
    _currentUser = ProfilPengguna(
      uid: 'demo-user-01',
      nama: nama.trim(),
      email: email.trim(),
      deviceIds: const [],
    );
    _authController.add(_currentUser);
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    _authController.add(null);
  }

  @override
  Future<void> pairDevice(String idKotak, String pairCode) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final user = _currentUser;
    if (user == null) {
      throw const MediMindException('Silakan login terlebih dahulu.');
    }
    final cleanId = idKotak.trim().toUpperCase();
    final cleanCode = pairCode.trim();

    if (cleanId == 'MM-A1B2C3') {
      if (cleanCode != _pairCodes[cleanId]) {
        throw const MediMindException(
          'Kode pairing tidak cocok (untuk demo gunakan 482915).',
        );
      }
      _devices[cleanId] = _devices[cleanId]!.copyWith(owner: user.uid);
    } else {
      // Izinkan ID MM-XXXXXX apa pun di mode demo agar fleksibel saat diuji.
      _devices.putIfAbsent(
        cleanId,
        () => PerangkatMediMind(
          id: cleanId,
          owner: user.uid,
          online: true,
          lastSeen: DateTime.now(),
          jadwal: JadwalHarian.defaultJadwal(),
          status: StatusHarian.initial(),
          riwayat: _buatRiwayatContoh(DateTime.now()),
        ),
      );
      _devices[cleanId] = _devices[cleanId]!.copyWith(owner: user.uid);
    }

    final updatedIds = {...user.deviceIds, cleanId}.toList();
    _currentUser = ProfilPengguna(
      uid: user.uid,
      nama: user.nama,
      email: user.email,
      deviceIds: List.unmodifiable(updatedIds),
    );
    _authController.add(_currentUser);
    _emitDevice(cleanId);
  }

  @override
  Future<void> unpairDevice(String idKotak) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final user = _currentUser;
    if (user == null) return;
    final cleanId = idKotak.trim().toUpperCase();

    if (_devices.containsKey(cleanId)) {
      _devices[cleanId] = _devices[cleanId]!.copyWith(clearOwner: true);
      _emitDevice(cleanId);
    }

    final updatedIds = user.deviceIds.where((e) => e != cleanId).toList();
    _currentUser = ProfilPengguna(
      uid: user.uid,
      nama: user.nama,
      email: user.email,
      deviceIds: List.unmodifiable(updatedIds),
    );
    _authController.add(_currentUser);
  }

  @override
  Future<void> detachLocalDeviceLink(String idKotak) async {
    final user = _currentUser;
    if (user == null) return;
    final cleanId = idKotak.trim().toUpperCase();
    final updatedIds = user.deviceIds.where((e) => e != cleanId).toList();
    _currentUser = ProfilPengguna(
      uid: user.uid,
      nama: user.nama,
      email: user.email,
      deviceIds: List.unmodifiable(updatedIds),
    );
    _authController.add(_currentUser);
  }

  @override
  Stream<PerangkatMediMind?> watchDevice(String idKotak) async* {
    final cleanId = idKotak.trim().toUpperCase();
    final controller = _deviceControllers.putIfAbsent(
      cleanId,
      () => StreamController<PerangkatMediMind?>.broadcast(),
    );
    yield _devices[cleanId];
    yield* controller.stream;
  }

  @override
  Future<void> updateJadwal(String idKotak, JadwalHarian jadwal) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final cleanId = idKotak.trim().toUpperCase();
    final dev = _devices[cleanId];
    if (dev == null) return;

    final changedSekat = <Sekat>{
      for (final sekat in Sekat.values)
        if (dev.jadwal[sekat] != jadwal[sekat]) sekat,
    };
    final now = DateTime.now();
    final hariIni = formatTanggalKey(now);
    var updatedStatus = dev.status;
    final hapus = <Sekat>{};
    for (final sekat in changedSekat) {
      if (sekatDiResetSaatJadwalBerubah(dev.status[sekat], jadwal[sekat], now)) {
        updatedStatus = updatedStatus.copyWithSekat(sekat, StatusSekat.menunggu);
      }
      if (jadwalBerlakuHariIni(jadwal[sekat], now)) hapus.add(sekat);
    }

    _devices[cleanId] = dev.copyWith(
      jadwal: jadwal,
      status: updatedStatus,
      riwayat: dev.riwayat
          .where((e) => !(e.tanggal == hariIni && hapus.contains(e.sekat)))
          .toList(),
      lastSeen: now,
    );
    _emitDevice(cleanId);
  }

  @override
  Future<void> muteBuzzer(String idKotak) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final cleanId = idKotak.trim().toUpperCase();
    final dev = _devices[cleanId];
    if (dev == null) return;
    _devices[cleanId] = dev.copyWith(
      muteBuzzer: true,
      lastSeen: DateTime.now(),
    );
    _emitDevice(cleanId);
  }

  @override
  Future<void> simulasiStatus(
    String idKotak,
    Sekat sekat,
    StatusSekat status,
  ) async {
    final cleanId = idKotak.trim().toUpperCase();
    final dev = _devices[cleanId];
    if (dev == null) return;

    final now = DateTime.now();
    var updatedRiwayat = dev.riwayat;
    if (status == StatusSekat.tepatWaktu ||
        status == StatusSekat.terlambat ||
        status == StatusSekat.terlewat) {
      final hasil = status == StatusSekat.tepatWaktu
          ? HasilRiwayat.tepat
          : status == StatusSekat.terlambat
          ? HasilRiwayat.terlambat
          : HasilRiwayat.terlewat;
      final newEntry = EntriRiwayat(
        id: 'sim-${now.millisecondsSinceEpoch}',
        sekat: sekat,
        tanggal: formatTanggalKey(now),
        jam: hasil == HasilRiwayat.terlewat
            ? '-'
            : formatJamMenit(now.hour, now.minute),
        hasil: hasil,
        selisih: hasil == HasilRiwayat.tepat
            ? 2
            : hasil == HasilRiwayat.terlambat
            ? 15
            : null,
      );
      updatedRiwayat = [newEntry, ...dev.riwayat];
    }

    _devices[cleanId] = dev.copyWith(
      status: dev.status.copyWithSekat(sekat, status),
      lastSeen: now,
      riwayat: updatedRiwayat,
      muteBuzzer: status == StatusSekat.waktunyaMinum ? false : dev.muteBuzzer,
    );
    _emitDevice(cleanId);
  }

  void _emitDevice(String idKotak) {
    final controller = _deviceControllers[idKotak];
    if (controller != null && !controller.isClosed) {
      controller.add(_devices[idKotak]);
    }
  }

  @override
  void dispose() {
    _authController.close();
    for (final c in _deviceControllers.values) {
      c.close();
    }
  }
}
