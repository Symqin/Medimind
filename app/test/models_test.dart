import 'package:flutter_test/flutter_test.dart';
import 'package:medimind/models/models.dart';
import 'package:medimind/services/medimind_repository.dart';
import 'package:medimind/utils/date_format_id.dart';

void main() {
  final now = DateTime(2026, 12, 15, 9, 0);

  PerangkatMediMind kotak({required String pagi, bool online = true}) {
    return PerangkatMediMind(
      id: 'MM-A1B2C3',
      owner: 'uid',
      online: online,
      lastSeen: now,
      jadwal: JadwalHarian.defaultJadwal().copyWithSekat(Sekat.pagi, pagi),
      status: StatusHarian.initial(),
      riwayat: const [],
    );
  }

  test('Jam yang sudah lewat dari jam sekarang berlaku besok', () {
    expect(kotak(pagi: '08:00').berlakuBesok(Sekat.pagi, sekarang: now), isTrue);
    expect(kotak(pagi: '08:59').berlakuBesok(Sekat.pagi, sekarang: now), isTrue);
  });

  test('Jam sekarang atau sesudahnya berlaku hari ini', () {
    expect(kotak(pagi: '09:00').berlakuBesok(Sekat.pagi, sekarang: now), isFalse);
    expect(kotak(pagi: '10:00').berlakuBesok(Sekat.pagi, sekarang: now), isFalse);
  });

  test('Kotak offline tidak dianggap berlaku besok', () {
    expect(
      kotak(pagi: '07:00', online: false).berlakuBesok(Sekat.pagi, sekarang: now),
      isFalse,
    );
  });

  test('Jam baru yang belum lewat menghapus catatan hari ini sekat itu', () async {
    final repo = DemoMediMindRepository(startLoggedIn: true);
    const id = 'MM-A1B2C3';
    final awal = await repo.watchDevice(id).first;
    final hariIni = formatTanggalKey(DateTime.now());
    expect(awal!.status[Sekat.pagi], StatusSekat.tepatWaktu);

    await repo.updateJadwal(id, awal.jadwal.copyWithSekat(Sekat.pagi, '23:59'));
    final sesudah = await repo.watchDevice(id).first;

    expect(sesudah!.status[Sekat.pagi], StatusSekat.menunggu);
    expect(
      sesudah.riwayat.where((e) => e.tanggal == hariIni && e.sekat == Sekat.pagi),
      isEmpty,
    );
  });

  test('Jam baru berlaku hari ini jika sama dengan atau setelah jam sekarang', () {
    expect(jadwalBerlakuHariIni('10:00', now), isTrue);
    expect(jadwalBerlakuHariIni('09:00', now), isTrue);
    expect(jadwalBerlakuHariIni('08:59', now), isFalse);
  });

  test('Status direset kecuali jam sudah lewat dan sekat sudah tercatat', () {
    expect(sekatDiResetSaatJadwalBerubah(StatusSekat.tepatWaktu, '10:00', now), isTrue);
    expect(sekatDiResetSaatJadwalBerubah(StatusSekat.tepatWaktu, '08:45', now), isFalse);
    expect(sekatDiResetSaatJadwalBerubah(StatusSekat.waktunyaMinum, '08:45', now), isTrue);
  });

  test('Status dari tanggal lain dianggap Menunggu', () {
    final kemarin = PerangkatMediMind.fromMap('MM-A1B2C3', {
      'status': {'tanggal': '2000-01-01', 'pagi': 'Tepat waktu', 'siang': 'Terlewat'},
    });
    expect(kemarin.status[Sekat.pagi], StatusSekat.menunggu);
    expect(kemarin.status[Sekat.siang], StatusSekat.menunggu);

    final hariIni = PerangkatMediMind.fromMap('MM-A1B2C3', {
      'status': {'tanggal': formatTanggalKey(DateTime.now()), 'pagi': 'Tepat waktu'},
    });
    expect(hariIni.status[Sekat.pagi], StatusSekat.tepatWaktu);
  });

  test('Status kemarin dibaca Menunggu walau tidak ada data baru setelah 00:00', () {
    const st = StatusHarian(
      status: {
        Sekat.pagi: StatusSekat.tepatWaktu,
        Sekat.siang: StatusSekat.tepatWaktu,
        Sekat.malam: StatusSekat.terlewat,
      },
      tanggal: '2026-12-15',
    );
    expect(st.basi(sekarang: DateTime(2026, 12, 15, 23, 59)), isFalse);
    expect(st.basi(sekarang: DateTime(2026, 12, 16, 0, 0)), isTrue);
  });
}
