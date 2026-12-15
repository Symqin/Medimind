/// Sekat pada kotak obat MediMind (pagi, siang, malam).
enum Sekat {
  pagi('pagi', 'Pagi'),
  siang('siang', 'Siang'),
  malam('malam', 'Malam');

  const Sekat(this.key, this.label);

  final String key;
  final String label;

  static Sekat fromKey(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    for (final s in values) {
      if (s.key == lower) return s;
    }
    return Sekat.pagi;
  }
}

/// Status dosis obat per sekat sesuai aturan pada firmware dan aplikasi.
enum StatusSekat {
  menunggu('Menunggu'),
  waktunyaMinum('Waktunya minum'),
  tepatWaktu('Tepat waktu'),
  terlambat('Terlambat'),
  terlewat('Terlewat');

  const StatusSekat(this.label);

  final String label;

  static StatusSekat fromText(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase().replaceAll('!', '');
    switch (normalized) {
      case 'waktunya minum':
        return StatusSekat.waktunyaMinum;
      case 'tepat waktu':
        return StatusSekat.tepatWaktu;
      case 'terlambat':
        return StatusSekat.terlambat;
      case 'terlewat':
        return StatusSekat.terlewat;
      case 'menunggu':
      default:
        return StatusSekat.menunggu;
    }
  }
}

/// Hasil pencatatan riwayat dosis pada Realtime Database.
enum HasilRiwayat {
  tepat('tepat', 'Tepat waktu'),
  terlambat('terlambat', 'Terlambat'),
  terlewat('terlewat', 'Terlewat');

  const HasilRiwayat(this.key, this.label);

  final String key;
  final String label;

  static HasilRiwayat fromKey(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    for (final h in values) {
      if (h.key == lower) return h;
    }
    return HasilRiwayat.terlewat;
  }
}

/// Jadwal minum obat harian untuk 3 sekat dalam format "HH:MM".
class JadwalHarian {
  const JadwalHarian({required this.waktu});

  factory JadwalHarian.defaultJadwal() {
    return const JadwalHarian(
      waktu: {
        Sekat.pagi: '07:00',
        Sekat.siang: '12:00',
        Sekat.malam: '19:00',
      },
    );
  }

  factory JadwalHarian.fromMap(Map<Object?, Object?>? raw) {
    final defaults = JadwalHarian.defaultJadwal().waktu;
    final map = <Sekat, String>{};
    for (final sekat in Sekat.values) {
      final value = raw?[sekat.key]?.toString().trim();
      map[sekat] = (value != null && value.isNotEmpty)
          ? value
          : defaults[sekat]!;
    }
    return JadwalHarian(waktu: Map.unmodifiable(map));
  }

  final Map<Sekat, String> waktu;

  String operator [](Sekat sekat) => waktu[sekat] ?? '07:00';

  JadwalHarian copyWithSekat(Sekat sekat, String jamBaru) {
    final updated = Map<Sekat, String>.from(waktu);
    updated[sekat] = jamBaru;
    return JadwalHarian(waktu: Map.unmodifiable(updated));
  }

  Map<String, String> toMap() => {
        for (final sekat in Sekat.values) sekat.key: waktu[sekat]!,
      };
}

/// Status terkini untuk ketiga sekat.
///
/// [tanggal] adalah tanggal status yang ditulis kotak ("YYYY-MM-DD"). Status hanya berlaku pada
/// tanggal itu: begitu ganti hari, operator `[]` mengembalikan `Menunggu` walau kotak belum
/// mengirim data baru (kotak mati/offline melewati 00:00, atau aplikasi terbuka saat 00:00).
class StatusHarian {
  const StatusHarian({required this.status, this.tanggal});

  factory StatusHarian.initial() {
    return const StatusHarian(
      status: {
        Sekat.pagi: StatusSekat.menunggu,
        Sekat.siang: StatusSekat.menunggu,
        Sekat.malam: StatusSekat.menunggu,
      },
    );
  }

  factory StatusHarian.fromMap(Map<Object?, Object?>? raw) {
    final map = <Sekat, StatusSekat>{};
    for (final sekat in Sekat.values) {
      map[sekat] = StatusSekat.fromText(raw?[sekat.key]?.toString());
    }
    final tgl = raw?['tanggal']?.toString().trim();
    return StatusHarian(
      status: Map.unmodifiable(map),
      tanggal: (tgl == null || tgl.isEmpty) ? null : tgl,
    );
  }

  /// Status mentah dari kotak, tanpa memperhatikan tanggal.
  final Map<Sekat, StatusSekat> status;
  final String? tanggal;

  /// True jika status ini milik hari lain (bukan hari ini menurut jam HP).
  bool basi({DateTime? sekarang}) =>
      tanggal != null && tanggal != _kunciTanggal(sekarang ?? DateTime.now());

  StatusSekat operator [](Sekat sekat) =>
      basi() ? StatusSekat.menunggu : (status[sekat] ?? StatusSekat.menunggu);

  StatusHarian copyWithSekat(Sekat sekat, StatusSekat baru) {
    final dasar = basi() ? StatusHarian.initial().status : status;
    final updated = Map<Sekat, StatusSekat>.from(dasar);
    updated[sekat] = baru;
    return StatusHarian(
      status: Map.unmodifiable(updated),
      tanggal: tanggal == null ? null : _kunciTanggal(DateTime.now()),
    );
  }

  Map<String, String> toMap() => {
        for (final sekat in Sekat.values) sekat.key: this[sekat].label,
      };
}

String _kunciTanggal(DateTime n) => '${n.year.toString().padLeft(4, '0')}-'
    '${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';

/// Satu entri riwayat pengambilan atau terlewatnya obat.
class EntriRiwayat {
  const EntriRiwayat({
    required this.id,
    required this.sekat,
    required this.tanggal,
    required this.jam,
    required this.hasil,
    this.selisih,
  });

  factory EntriRiwayat.fromMap(String id, Map<Object?, Object?> raw) {
    final rawSelisih = raw['selisih'];
    int? parsedSelisih;
    if (rawSelisih is int) {
      parsedSelisih = rawSelisih;
    } else if (rawSelisih is num) {
      parsedSelisih = rawSelisih.round();
    } else if (rawSelisih != null) {
      parsedSelisih = int.tryParse(rawSelisih.toString());
    }

    return EntriRiwayat(
      id: id,
      sekat: Sekat.fromKey(raw['sekat']?.toString()),
      tanggal: raw['tanggal']?.toString() ?? '',
      jam: raw['jam']?.toString() ?? '',
      hasil: HasilRiwayat.fromKey(raw['hasil']?.toString()),
      selisih: parsedSelisih,
    );
  }

  final String id;
  final Sekat sekat;
  final String tanggal; // Format "YYYY-MM-DD"
  final String jam; // Format "HH:MM"
  final HasilRiwayat hasil;
  final int? selisih; // Menit; negatif = lebih awal, null untuk terlewat

  Map<String, Object?> toMap() => {
        'sekat': sekat.key,
        'tanggal': tanggal,
        'jam': jam,
        'hasil': hasil.key,
        'selisih': selisih,
      };
}

/// Representasi kotak MediMind di Realtime Database (`devices/{idKotak}`).
class PerangkatMediMind {
  const PerangkatMediMind({
    required this.id,
    required this.owner,
    required this.online,
    required this.lastSeen,
    required this.jadwal,
    required this.status,
    required this.riwayat,
    this.muteBuzzer = false,
  });

  factory PerangkatMediMind.fromMap(
    String id,
    Map<Object?, Object?> raw, {
    Map<Object?, Object?>? rawRiwayatOverride,
    bool overrideRiwayat = false,
  }) {
    DateTime? parsedLastSeen;
    final rawLastSeen = raw['lastSeen'];
    if (rawLastSeen is int) {
      // Mendukung unix timestamp dalam detik maupun milidetik
      final ms = rawLastSeen > 100000000000 ? rawLastSeen : rawLastSeen * 1000;
      parsedLastSeen = DateTime.fromMillisecondsSinceEpoch(ms);
    } else if (rawLastSeen is num) {
      final val = rawLastSeen.toInt();
      final ms = val > 100000000000 ? val : val * 1000;
      parsedLastSeen = DateTime.fromMillisecondsSinceEpoch(ms);
    }

    final rawRiwayat = overrideRiwayat ? rawRiwayatOverride : raw['riwayat'];
    final riwayatList = <EntriRiwayat>[];
    if (rawRiwayat is Map<Object?, Object?>) {
      rawRiwayat.forEach((key, value) {
        if (value is Map<Object?, Object?>) {
          riwayatList.add(EntriRiwayat.fromMap(key.toString(), value));
        }
      });
    }

    // Urutkan kronologis terbaru dulu berdasarkan ID lalu dedup maks 1 per sekat per hari.
    riwayatList.sort((a, b) {
      final dateCmp = b.tanggal.compareTo(a.tanggal);
      if (dateCmp != 0) return dateCmp;
      return b.id.compareTo(a.id);
    });
    final seenSlots = <String>{};
    final uniqueRiwayat = <EntriRiwayat>[];
    for (final item in riwayatList) {
      final slot = '${item.tanggal}_${item.sekat.key}';
      if (seenSlots.add(slot)) {
        uniqueRiwayat.add(item);
      }
    }
    uniqueRiwayat.sort((a, b) {
      final dateCmp = b.tanggal.compareTo(a.tanggal);
      if (dateCmp != 0) return dateCmp;
      final timeCmp = b.jam.compareTo(a.jam);
      if (timeCmp != 0) return timeCmp;
      return b.id.compareTo(a.id);
    });

    return PerangkatMediMind(
      id: id,
      owner: raw['owner']?.toString(),
      online: raw['online'] == true,
      lastSeen: parsedLastSeen,
      jadwal: JadwalHarian.fromMap(
        raw['jadwal'] is Map<Object?, Object?>
            ? raw['jadwal'] as Map<Object?, Object?>
            : null,
      ),
      status: StatusHarian.fromMap(
        raw['status'] is Map<Object?, Object?>
            ? raw['status'] as Map<Object?, Object?>
            : null,
      ),
      riwayat: List.unmodifiable(uniqueRiwayat),
      muteBuzzer: raw['muteBuzzer'] == true,
    );
  }

  final String id;
  final String? owner;
  final bool online;
  final DateTime? lastSeen;
  final JadwalHarian jadwal;
  final StatusHarian status;
  final List<EntriRiwayat> riwayat;
  final bool muteBuzzer;

  /// Dianggap online hanya jika flag `online` true dan heartbeat terakhir <= 90 detik.
  bool isOnlineSekarang({DateTime? sekarang}) {
    if (!online || lastSeen == null) return false;
    final ref = sekarang ?? DateTime.now();
    final diffSec = ref.difference(lastSeen!).inSeconds;
    return diffSec >= -120 && diffSec <= 90;
  }

  /// Sekat yang jamnya diatur (atau kotak baru dipairing) ke jam yang sudah lewat dari jam
  /// sekarang. Kotak membiarkannya `Menunggu`, tidak berbunyi, dan tidak menghitungnya
  /// `Terlewat` (flag `lewatiHariIni` di firmware), jadi dosis ini baru berlaku besok.
  /// Hanya dinilai saat kotak online: kotak yang mati bisa menandainya `Terlewat` saat menyala.
  bool berlakuBesok(Sekat sekat, {DateTime? sekarang}) {
    final ref = sekarang ?? DateTime.now();
    if (status[sekat] != StatusSekat.menunggu) return false;
    if (!isOnlineSekarang(sekarang: ref)) return false;
    return jamSudahLewat(jadwal[sekat], ref);
  }

  /// Mengambil entri riwayat terbaru yang benar-benar dibuka (bukan terlewat).
  EntriRiwayat? get terakhirDibuka {
    for (final item in riwayat) {
      if (item.hasil != HasilRiwayat.terlewat) {
        return item;
      }
    }
    return null;
  }

  PerangkatMediMind copyWith({
    String? owner,
    bool clearOwner = false,
    bool? online,
    DateTime? lastSeen,
    JadwalHarian? jadwal,
    StatusHarian? status,
    List<EntriRiwayat>? riwayat,
    bool? muteBuzzer,
  }) {
    return PerangkatMediMind(
      id: id,
      owner: clearOwner ? null : (owner ?? this.owner),
      online: online ?? this.online,
      lastSeen: lastSeen ?? this.lastSeen,
      jadwal: jadwal ?? this.jadwal,
      status: status ?? this.status,
      riwayat: riwayat ?? this.riwayat,
      muteBuzzer: muteBuzzer ?? this.muteBuzzer,
    );
  }
}

/// Profil pengguna keluarga yang masuk ke aplikasi (`users/{uid}`).
class ProfilPengguna {
  const ProfilPengguna({
    required this.uid,
    required this.nama,
    required this.email,
    required this.deviceIds,
  });

  final String uid;
  final String nama;
  final String email;
  final List<String> deviceIds;

  String? get primaryDeviceId =>
      deviceIds.isNotEmpty ? deviceIds.first : null;
}

/// True jika jam "HH:MM" sudah lewat dari jam sekarang (menit sebelumnya).
bool jamSudahLewat(String hhMm, DateTime sekarang) {
  final parts = hhMm.split(':');
  if (parts.length != 2) return false;
  final jadwalMenit =
      (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0);
  return sekarang.hour * 60 + sekarang.minute > jadwalMenit;
}

/// Sekat yang hari ini sudah punya hasil (`Tepat waktu`, `Terlambat`, `Terlewat`).
bool sudahTercatatHariIni(StatusSekat status) =>
    status != StatusSekat.menunggu && status != StatusSekat.waktunyaMinum;

/// Aturan mengubah jam sekat (sama dengan firmware): jam baru yang sama dengan atau setelah
/// jam sekarang berlaku hari ini; status kembali `Menunggu` dan riwayat hari ini sekat itu
/// dihapus (juga jika sudah tercatat). Jam yang sudah lewat berlaku besok dan catatan hari ini
/// tetap disimpan.
bool jadwalBerlakuHariIni(String jamBaru, DateTime sekarang) =>
    !jamSudahLewat(jamBaru, sekarang);

/// Status sekat kembali `Menunggu` saat jamnya diubah: jika jam baru berlaku hari ini, atau
/// sekat itu belum punya hasil hari ini.
bool sekatDiResetSaatJadwalBerubah(StatusSekat status, String jamBaru, DateTime sekarang) =>
    jadwalBerlakuHariIni(jamBaru, sekarang) || !sudahTercatatHariIni(status);
