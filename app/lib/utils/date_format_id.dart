import '../models/models.dart';

const List<String> _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const List<String> _namaBulanPendek = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Mengubah DateTime menjadi kunci tanggal "YYYY-MM-DD".
String formatTanggalKey(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Mengurai "YYYY-MM-DD" menjadi DateTime lokal, atau null bila format tidak valid.
DateTime? parseTanggalKey(String yyyyMmDd) {
  final parts = yyyyMmDd.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// Format tanggal menjadi "Sabtu, 12 Des 2026".
String formatTanggalLengkap(String yyyyMmDd) {
  final dt = parseTanggalKey(yyyyMmDd);
  if (dt == null) return yyyyMmDd;
  final hari = _namaHari[dt.weekday - 1];
  final bulan = _namaBulanPendek[dt.month - 1];
  return '$hari, ${dt.day} $bulan ${dt.year}';
}

/// Format jam & menit menjadi "HH:MM".
String formatJamMenit(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Format waktu terakhir perangkat terlihat (lastSeen) dalam Bahasa Indonesia.
String formatTerakhirAktif(DateTime? dt, {DateTime? sekarang}) {
  if (dt == null) return 'Belum ada data';
  final ref = sekarang ?? DateTime.now();
  final diff = ref.difference(dt);
  if (diff.inSeconds >= -120 && diff.inSeconds < 60) {
    return 'Baru saja';
  }
  if (diff.inMinutes < 60 && !diff.isNegative) {
    return '${diff.inMinutes} menit lalu';
  }
  if (diff.inHours < 24 && !diff.isNegative) {
    return '${diff.inHours} jam lalu';
  }
  final bulan = _namaBulanPendek[dt.month - 1];
  return '${dt.day} $bulan ${formatJamMenit(dt.hour, dt.minute)}';
}

/// Format selisih menit dari jadwal ke waktu dibuka.
String formatSelisihMenit(int? selisih, HasilRiwayat hasil) {
  if (hasil == HasilRiwayat.terlewat || selisih == null) {
    return '-';
  }
  if (selisih == 0) {
    return 'Tepat di jam jadwal';
  }
  if (selisih > 0) {
    return '+$selisih menit';
  }
  return '${selisih.abs()} menit lebih awal';
}
