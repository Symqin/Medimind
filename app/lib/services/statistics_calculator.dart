import '../models/models.dart';
import '../utils/date_format_id.dart';

/// Rentang waktu perhitungan statistik kepatuhan.
enum RentangStatistik {
  mingguan(7, 'Mingguan'),
  bulanan(30, 'Bulanan');

  const RentangStatistik(this.jumlahHari, this.label);

  final int jumlahHari;
  final String label;
}

/// Hasil agregasi statistik kepatuhan minum obat (perhitungan deterministik, bukan AI).
class StatistikKepatuhan {
  const StatistikKepatuhan({
    required this.totalJadwal,
    required this.jumlahTepat,
    required this.jumlahTerlambat,
    required this.jumlahTerlewat,
    required this.persentaseKepatuhan,
    required this.persentaseTepatWaktu,
    required this.rataRataKeterlambatanMenit,
    required this.kepatuhanPerSekat,
    required this.streakHari,
  });

  final int totalJadwal;
  final int jumlahTepat;
  final int jumlahTerlambat;
  final int jumlahTerlewat;
  final double persentaseKepatuhan;
  final double persentaseTepatWaktu;
  final double rataRataKeterlambatanMenit;
  final Map<Sekat, double> kepatuhanPerSekat;
  final int streakHari;
}

/// Menghitung metrik kepatuhan minum obat dari daftar `riwayat`.
class StatistikCalculator {
  const StatistikCalculator._();

  static StatistikKepatuhan hitung(
    List<EntriRiwayat> riwayat,
    RentangStatistik rentang, {
    DateTime? sekarang,
  }) {
    final ref = sekarang ?? DateTime.now();
    final akhirHari = DateTime(ref.year, ref.month, ref.day);
    final awalHari = akhirHari.subtract(Duration(days: rentang.jumlahHari - 1));

    final dalamRentang = <EntriRiwayat>[];
    for (final item in riwayat) {
      final dt = parseTanggalKey(item.tanggal);
      if (dt == null) continue;
      final tgl = DateTime(dt.year, dt.month, dt.day);
      if (!tgl.isBefore(awalHari) && !tgl.isAfter(akhirHari)) {
        dalamRentang.add(item);
      }
    }

    // Maksimal 1 entri per sekat per hari (ambil yang terbaru jika ada duplikat lama).
    final terbaruPerSlot = <String, EntriRiwayat>{};
    for (final item in dalamRentang) {
      final kunci = '${item.tanggal}_${item.sekat.key}';
      final prev = terbaruPerSlot[kunci];
      if (prev == null ||
          item.id.compareTo(prev.id) > 0 ||
          (item.id == prev.id && item.jam.compareTo(prev.jam) > 0)) {
        terbaruPerSlot[kunci] = item;
      }
    }
    final entriUnik = terbaruPerSlot.values.toList();

    final totalJadwal = entriUnik.length;
    if (totalJadwal == 0) {
      return StatistikKepatuhan(
        totalJadwal: 0,
        jumlahTepat: 0,
        jumlahTerlambat: 0,
        jumlahTerlewat: 0,
        persentaseKepatuhan: 0,
        persentaseTepatWaktu: 0,
        rataRataKeterlambatanMenit: 0,
        kepatuhanPerSekat: {for (final s in Sekat.values) s: 0},
        streakHari: 0,
      );
    }

    var tepat = 0;
    var terlambat = 0;
    var terlewat = 0;
    var totalTelatMenit = 0;
    var jumlahEntriTelat = 0;

    final totalPerSekat = {for (final s in Sekat.values) s: 0};
    final patuhPerSekat = {for (final s in Sekat.values) s: 0};
    final perTanggal = <String, List<EntriRiwayat>>{};

    for (final item in entriUnik) {
      totalPerSekat[item.sekat] = (totalPerSekat[item.sekat] ?? 0) + 1;
      perTanggal.putIfAbsent(item.tanggal, () => []).add(item);

      switch (item.hasil) {
        case HasilRiwayat.tepat:
          tepat++;
          patuhPerSekat[item.sekat] = (patuhPerSekat[item.sekat] ?? 0) + 1;
          break;
        case HasilRiwayat.terlambat:
          terlambat++;
          patuhPerSekat[item.sekat] = (patuhPerSekat[item.sekat] ?? 0) + 1;
          break;
        case HasilRiwayat.terlewat:
          terlewat++;
          break;
      }

      final selisih = item.selisih;
      if (selisih != null && selisih > 0) {
        totalTelatMenit += selisih;
        jumlahEntriTelat++;
      }
    }

    final kepatuhan = ((tepat + terlambat) / totalJadwal) * 100;
    final tepatWaktu = (tepat / totalJadwal) * 100;
    final rataTelat = jumlahEntriTelat == 0
        ? 0.0
        : totalTelatMenit / jumlahEntriTelat;

    final persentasePerSekat = <Sekat, double>{};
    for (final s in Sekat.values) {
      final totalS = totalPerSekat[s] ?? 0;
      final patuhS = patuhPerSekat[s] ?? 0;
      persentasePerSekat[s] = totalS == 0 ? 0 : (patuhS / totalS) * 100;
    }

    final streak = _hitungStreak(perTanggal, awalHari);

    return StatistikKepatuhan(
      totalJadwal: totalJadwal,
      jumlahTepat: tepat,
      jumlahTerlambat: terlambat,
      jumlahTerlewat: terlewat,
      persentaseKepatuhan: kepatuhan,
      persentaseTepatWaktu: tepatWaktu,
      rataRataKeterlambatanMenit: rataTelat,
      kepatuhanPerSekat: Map.unmodifiable(persentasePerSekat),
      streakHari: streak,
    );
  }

  static int _hitungStreak(
    Map<String, List<EntriRiwayat>> perTanggal,
    DateTime batasAwal,
  ) {
    if (perTanggal.isEmpty) return 0;

    // Mulai dari tanggal terbaru yang memiliki data di dalam rentang.
    final sortedKeys = perTanggal.keys.toList()..sort((a, b) => b.compareTo(a));
    DateTime? cursor = parseTanggalKey(sortedKeys.first);
    if (cursor == null) return 0;

    var streak = 0;
    while (!cursor!.isBefore(batasAwal)) {
      final key = formatTanggalKey(cursor);
      final entries = perTanggal[key];
      if (entries == null || entries.isEmpty) {
        break;
      }
      final adaTerlewat = entries.any((e) => e.hasil == HasilRiwayat.terlewat);
      if (adaTerlewat) {
        break;
      }
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
