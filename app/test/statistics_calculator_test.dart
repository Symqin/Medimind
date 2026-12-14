import 'package:flutter_test/flutter_test.dart';
import 'package:medimind/models/models.dart';
import 'package:medimind/services/statistics_calculator.dart';

void main() {
  group('StatistikCalculator', () {
    final referensi = DateTime(2026, 12, 12);

    test('mengembalikan nol aman saat riwayat kosong', () {
      final stats = StatistikCalculator.hitung(
        const [],
        RentangStatistik.mingguan,
        sekarang: referensi,
      );

      expect(stats.totalJadwal, 0);
      expect(stats.persentaseKepatuhan, 0);
      expect(stats.persentaseTepatWaktu, 0);
      expect(stats.jumlahTerlewat, 0);
      expect(stats.rataRataKeterlambatanMenit, 0);
      expect(stats.streakHari, 0);
      expect(stats.kepatuhanPerSekat[Sekat.pagi], 0);
      expect(stats.kepatuhanPerSekat[Sekat.siang], 0);
      expect(stats.kepatuhanPerSekat[Sekat.malam], 0);
    });

    test('menghitung kepatuhan, ketepatan waktu, rata-rata telat, per sekat, dan streak', () {
      final riwayat = [
        // 2026-12-12 (patuh)
        const EntriRiwayat(
          id: '1',
          sekat: Sekat.pagi,
          tanggal: '2026-12-12',
          jam: '06:55',
          hasil: HasilRiwayat.tepat,
          selisih: -5, // lebih awal -> tidak masuk rata-rata keterlambatan
        ),
        const EntriRiwayat(
          id: '2',
          sekat: Sekat.siang,
          tanggal: '2026-12-12',
          jam: '12:20',
          hasil: HasilRiwayat.terlambat,
          selisih: 20,
        ),
        // 2026-12-11 (patuh)
        const EntriRiwayat(
          id: '3',
          sekat: Sekat.pagi,
          tanggal: '2026-12-11',
          jam: '07:04',
          hasil: HasilRiwayat.tepat,
          selisih: 4, // > 0 meskipun masih dalam batas tepat waktu
        ),
        // 2026-12-10 (ada terlewat -> memutus streak)
        const EntriRiwayat(
          id: '4',
          sekat: Sekat.malam,
          tanggal: '2026-12-10',
          jam: '-',
          hasil: HasilRiwayat.terlewat,
          selisih: null,
        ),
        // 2026-12-09 (patuh, tapi terpisah oleh hari terlewat)
        const EntriRiwayat(
          id: '5',
          sekat: Sekat.malam,
          tanggal: '2026-12-09',
          jam: '19:00',
          hasil: HasilRiwayat.tepat,
          selisih: 0,
        ),
        // Di luar rentang 7 hari (2026-12-01) -> tidak ikut hitungan mingguan
        const EntriRiwayat(
          id: '6',
          sekat: Sekat.pagi,
          tanggal: '2026-12-01',
          jam: '-',
          hasil: HasilRiwayat.terlewat,
          selisih: null,
        ),
      ];

      final stats = StatistikCalculator.hitung(
        riwayat,
        RentangStatistik.mingguan,
        sekarang: referensi,
      );

      expect(stats.totalJadwal, 5);
      expect(stats.jumlahTepat, 3);
      expect(stats.jumlahTerlambat, 1);
      expect(stats.jumlahTerlewat, 1);
      expect(stats.persentaseKepatuhan, closeTo(80.0, 0.01));
      expect(stats.persentaseTepatWaktu, closeTo(60.0, 0.01));
      // Rata-rata selisih > 0: (20 + 4) / 2 = 12.0 menit
      expect(stats.rataRataKeterlambatanMenit, closeTo(12.0, 0.01));
      // Per sekat: pagi 2/2 (100%), siang 1/1 (100%), malam 1/2 (50%)
      expect(stats.kepatuhanPerSekat[Sekat.pagi], closeTo(100.0, 0.01));
      expect(stats.kepatuhanPerSekat[Sekat.siang], closeTo(100.0, 0.01));
      expect(stats.kepatuhanPerSekat[Sekat.malam], closeTo(50.0, 0.01));
      // Streak: 2026-12-12 dan 2026-12-11 (2 hari), terputus di 2026-12-10
      expect(stats.streakHari, 2);
    });

    test('hanya menghitung 1 entri terbaru per sekat per hari (maks 3 dosis/hari)', () {
      final riwayat = [
        const EntriRiwayat(
          id: '1',
          sekat: Sekat.pagi,
          tanggal: '2026-12-12',
          jam: '07:02',
          hasil: HasilRiwayat.tepat,
          selisih: 2,
        ),
        const EntriRiwayat(
          id: '2',
          sekat: Sekat.siang,
          tanggal: '2026-12-12',
          jam: '12:00',
          hasil: HasilRiwayat.tepat,
          selisih: 0,
        ),
        const EntriRiwayat(
          id: '3',
          sekat: Sekat.siang,
          tanggal: '2026-12-12',
          jam: '12:25',
          hasil: HasilRiwayat.terlambat,
          selisih: 25,
        ),
        const EntriRiwayat(
          id: '4',
          sekat: Sekat.siang,
          tanggal: '2026-12-12',
          jam: '13:15',
          hasil: HasilRiwayat.terlewat,
          selisih: null,
        ),
        const EntriRiwayat(
          id: '5',
          sekat: Sekat.malam,
          tanggal: '2026-12-12',
          jam: '19:01',
          hasil: HasilRiwayat.tepat,
          selisih: 1,
        ),
      ];

      final stats = StatistikCalculator.hitung(
        riwayat,
        RentangStatistik.mingguan,
        sekarang: referensi,
      );

      expect(stats.totalJadwal, 3);
      expect(stats.jumlahTepat, 2);
      expect(stats.jumlahTerlambat, 0);
      expect(stats.jumlahTerlewat, 1);
      expect(stats.kepatuhanPerSekat[Sekat.siang], 0);
    });
  });
}
