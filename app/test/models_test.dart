import 'package:flutter_test/flutter_test.dart';
import 'package:medimind/models/models.dart';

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

  test('Jadwal yang jendelanya sudah lewat hari ini berlaku besok', () {
    expect(kotak(pagi: '08:00').berlakuBesok(Sekat.pagi, sekarang: now), isTrue);
    expect(kotak(pagi: '08:30').berlakuBesok(Sekat.pagi, sekarang: now), isTrue);
  });

  test('Jadwal yang masih dalam jendela atau nanti tetap dinilai hari ini', () {
    expect(kotak(pagi: '08:31').berlakuBesok(Sekat.pagi, sekarang: now), isFalse);
    expect(kotak(pagi: '10:00').berlakuBesok(Sekat.pagi, sekarang: now), isFalse);
  });

  test('Kotak offline tidak dianggap berlaku besok', () {
    expect(
      kotak(pagi: '07:00', online: false).berlakuBesok(Sekat.pagi, sekarang: now),
      isFalse,
    );
  });
}
