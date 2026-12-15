# MediMind — Kotak Obat Pintar

Proyek kelompok mata kuliah **Sistem Benam** (UIN Syarif Hidayatullah Jakarta).
MediMind adalah kotak obat 3 sekat (pagi, siang, malam) berbasis ESP32 yang membunyikan alarm saat jam minum obat,
mendeteksi kapan sekat dibuka, lalu mengirim status dan riwayat ke aplikasi Flutter milik keluarga lewat Firebase.

Bahasa: teks UI aplikasi, pesan Serial, dan komentar kode memakai **Bahasa Indonesia**. Nama variabel boleh Indonesia
(mengikuti kode yang sudah ada: `jadwal`, `status`, `cekSemua`), istilah teknis tetap Inggris.

## Arsitektur

```
Kotak MediMind (ESP32)  <->  Firebase (Auth + Realtime Database)  <->  Aplikasi Flutter (HP keluarga)
```

- **Firmware ESP32**: seluruh logika alarm berjalan di alat, jadi alat tetap bekerja walau WiFi mati.
- **Firebase paket Spark (gratis)**: Authentication (email + password) dan Realtime Database. Tidak memakai
  Cloud Functions (butuh paket Blaze).
- **Aplikasi Flutter**: login, pairing kotak, dashboard, jadwal, riwayat, statistik kepatuhan, pengaturan.
- Proyek sebelumnya memakai Blynk IoT. **Blynk sudah tidak dipakai**; jangan menambah kode atau dependensi Blynk.

## Struktur repo (rencana)

```
firmware/MediMind/MediMind.ino    # firmware ESP32 (Arduino IDE / PlatformIO)
firmware/Tes_MC38/Tes_MC38.ino    # sketch uji sensor MC-38
app/                              # proyek Flutter
firebase/database.rules.json      # security rules Realtime Database
docs/                             # proposal, dokumen rancangan teknis, gambar teknik
```

## Hardware (sudah final, jangan diubah tanpa diskusi)

| Komponen | Pin ESP32 | Catatan |
|---|---|---|
| OLED 0,96" SSD1306 I2C (0x3C) | SDA 21, SCL 22 | VCC 3V3 |
| RTC DS3231 modul HW-084 (0x68) | SDA 21, SCL 22 | berbagi jalur I2C dengan OLED |
| MC-38 pagi / siang / malam | 32 / 33 / 25 | `INPUT_PULLUP`, kabel kedua ke GND |
| LED pagi / siang / malam | 26 / 27 / 14 | lewat resistor 220 Ω |
| Buzzer aktif | 13 | |
| Push button | 12 | `INPUT_PULLUP` (tombol ke GND saja, jangan diberi pull-up eksternal ke 3V3 agar tidak mengganggu boot), mendiamkan buzzer |
| Daya | USB | adaptor 5V 2A |

- MC-38: magnet dekat (tutup tertutup) = `LOW`, tutup dibuka = `HIGH`. Jika ternyata tipe NO, balik pembandingnya.
- Maket: PVC foam 5 mm, ukuran luar 210 × 140 × 93 mm, tutup akrilik 3 mm dengan engsel akrilik 25 × 33 × 3 mm.
  Detail di dokumen rancangan teknis (`docs/`).

## Aturan status (inti logika, harus sama di firmware dan aplikasi)

| Status | Kondisi |
|---|---|
| `Menunggu` | belum jam minum |
| `Waktunya minum` | jam minum tiba sampai 30 menit setelahnya; LED berkedip + buzzer |
| `Tepat waktu` | dibuka ≤ 10 menit setelah jadwal, atau ≤ 30 menit sebelum jadwal |
| `Terlambat` | dibuka 10–30 menit setelah jadwal |
| `Terlewat` | tidak dibuka sampai 30 menit setelah jadwal (termasuk jika kotak mati saat jam minum) |

Konstanta firmware: `BATAS_AWAL = 1800`, `BATAS_TEPAT = 600`, `BATAS_TERLEWAT = 1800` (detik).
Semua status kembali `Menunggu` setiap pukul 00:00 (WIB, UTC+7).

- Kotak mati/listrik padam selama jam minum: saat menyala lagi, sekat yang jendelanya (jadwal + 30 menit)
  sudah lewat langsung menjadi `Terlewat` dan riwayatnya ditulis.
- Jadwal diubah dari aplikasi (jam baru dibanding jam sekarang):
  - sama dengan atau setelah jam sekarang → berlaku hari ini: status sekat kembali `Menunggu` dan riwayat hari ini
    sekat itu dihapus (juga jika sudah tercatat); jika jamnya tepat jam sekarang, alarm langsung berbunyi;
  - sudah lewat → berlaku besok: hasil yang sudah tercatat hari ini tetap disimpan; sekat yang belum punya hasil tetap
    `Menunggu`, tidak berbunyi, dan tidak dihitung `Terlewat` (label `Mulai besok` di aplikasi).
- Kotak yang baru dipairing ketika jam jadwal sudah lewat juga tidak dihitung `Terlewat` hari itu. Penanda keduanya: flag `lewatiHariIni`, key flash `l0`–`l2`, reset pukul 00:00.
- Jadwal di atas 23:30: jendela terpotong pukul 00:00; alarm yang belum dibuka dicatat `terlewat` dengan tanggal kemarin.
  Jadwal sebelum 00:30: jendela "lebih awal" juga terpotong, sekat baru bisa dibuka lebih awal mulai 00:00.

## Firmware ESP32

- Board: **ESP32 Dev Module**. Library: `FirebaseClient` (Mobizt), `WiFiManager` (tzapu), `RTClib` (Adafruit),
  `Adafruit SSD1306`, `Adafruit GFX Library`. `Preferences`, `WiFi`, `Wire` bawaan paket ESP32.
- **Tanpa `delay()` di loop**: semua tugas berjalan dengan timer non-blocking
  (`cekSemua` 500 ms, LED/buzzer 50 ms, tombol 30 ms, OLED 1 s, koneksi 30 s, sinkron NTP 6 jam).
- Jadwal disimpan di flash (`Preferences`, key `j0`–`j2`) supaya tetap ada setelah mati listrik.
  Status harian juga di flash (`s0`–`s2`, tanggal `stTgl`), plus antrean riwayat offline 1 slot per sekat
  (`rqP0`–`rqP2` / `rqB0`–`rqB2`).
- WiFi tidak ditulis di kode: saat belum terkonfigurasi, ESP32 membuka hotspot `MediMind-Setup` (WiFiManager).
- ID kotak dibuat dari chip ID ESP32, format `MM-XXXXXX`. Saat belum punya pemilik, OLED menampilkan ID
  dan kode pairing 6 angka.
- Jadwal dibaca dari Firebase dengan stream; status dan riwayat ditulis ke Firebase.
- Jangan pernah meng-commit kredensial (API key, email/password akun perangkat, password WiFi). Taruh di
  `secrets.h` yang masuk `.gitignore`.

## Struktur data Realtime Database

```
devices/{idKotak}
  owner: uid | null
  pairCode: "482915"            # ditulis ESP32 saat belum punya pemilik; dihapus saat pairing berhasil
  claimCode: "482915"           # kode yang diketik pengguna saat klaim (dicek rules), lalu dihapus
  online: bool
  lastSeen: unix timestamp (UTC)
  muteBuzzer: bool              # perintah mute buzzer dari HP (di-reset ESP32)
  jadwal:  { pagi: "07:00", siang: "12:00", malam: "19:00" }   # format "HH:MM"
  status:  { tanggal: "YYYY-MM-DD", pagi, siang, malam }        # salah satu teks status di atas; ESP32 selalu
                                                                # menulis ketiga sekat + tanggal sekaligus
users/{uid}
  nama
  devices: { idKotak: true }
  jadwal:  { pagi, siang, malam }                               # jadwal milik akun, dipakai saat pairing
  riwayat/{YYYY-MM-DD}_{sekat}: { sekat, tanggal, jam: "HH:MM" | "-", hasil, selisih }   # maks 1 entri/sekat/hari
```

- `hasil`: `tepat` | `terlambat` | `terlewat`.
- `selisih`: menit dari jadwal ke jam dibuka (boleh negatif jika diminum lebih awal); kosong/null untuk `terlewat`.
- Riwayat disimpan per akun (bukan per kotak) dan ditulis ESP32 ke `users/{ownerUid}/riwayat`.
- Security rules (`firebase/database.rules.json`, UID akun perangkat ESP32 di-hardcode):
  - `devices/{id}`: hanya akun perangkat dan `owner` yang boleh membaca/menulis. Kotak tanpa pemilik **tidak bisa
    dibaca** pengguna lain, jadi `pairCode` tidak bocor.
  - Klaim kotak hanya boleh jika `owner` kosong, `pairCode` ada, `claimCode` yang dikirim sama dengan `pairCode`,
    `owner` diisi uid sendiri, dan `pairCode` dihapus. Aplikasi langsung mencoba klaim; ditolak = ID/kode salah.
  - `users/{uid}`: hanya pemiliknya; `users/{uid}/riwayat` juga boleh dibaca/ditulis akun perangkat.
  - Jumlah percobaan kode tidak dibatasi (diterima: alat dipakai sendiri).

## Aplikasi Flutter

Package utama: `firebase_core`, `firebase_auth`, `firebase_database`, `google_sign_in`, `flutter_local_notifications`.
Grafik statistik digambar dengan widget Flutter biasa (`fl_chart` masih ada di `pubspec.yaml` tetapi tidak dipakai).

Layar (7), navigasi bawah `Hari ini`, `Jadwal`, `Riwayat`, `Statistik`, `Setelan`. Sistem visual di `DESIGN.md`
(putih klinis kehijauan, kartu putih, satu warna aksi mint, alarm oranye, font Figtree):
1. Login dan daftar (email + password, atau akun Google)
2. Tambah kotak (ketik ID + kode pairing 6 angka)
3. Hari ini / dashboard (status 3 sekat realtime, online/offline, terakhir dibuka, garis hari, tombol Diamkan buzzer aktif saat alarm)
4. Atur jadwal (time picker per sekat, ditulis ke `devices/{id}/jadwal` dan `users/{uid}/jadwal`; aplikasi hanya menulis
   jadwal, ESP32 yang mereset status / menghapus riwayat hari ini sesuai aturan perubahan jadwal)
5. Riwayat (per hari)
6. Statistik kepatuhan
7. Pengaturan (profil, lepas pairing, keluar)

Status di aplikasi hanya berlaku untuk tanggal `status/tanggal`. Status bertanggal lain (kotak mati/offline
melewati 00:00) dibaca sebagai `Menunggu`, dicek setiap kali dibaca sehingga ikut berganti saat 00:00.

Notifikasi: **notifikasi lokal** saat status berubah ke `Waktunya minum` atau `Terlewat`
(hanya muncul selama aplikasi berjalan, termasuk di latar belakang).

### Statistik kepatuhan (bukan AI)

Dihitung di aplikasi dari `riwayat`, rentang mingguan atau bulanan:
- Kepatuhan (%) = (tepat + terlambat) ÷ total jadwal × 100
- Tepat waktu (%) = tepat ÷ total jadwal × 100
- Jumlah dosis terlewat
- Rata-rata keterlambatan (menit) dari `selisih` > 0
- Kepatuhan per sekat (pagi, siang, malam)
- Streak: hari berturut-turut tanpa `terlewat`

Fitur ini disebut "statistik kepatuhan", **bukan AI**.

## Di luar cakupan (pengembangan lanjutan, jangan dikerjakan kecuali diminta)

- Notifikasi saat aplikasi ditutup (Cloud Functions + FCM, paket Blaze)
- Pairing dengan scan QR
- Berbagi akses ke anggota keluarga atau perawat
- Setup WiFi lewat Bluetooth, update firmware OTA
- Kunci rahasia per kotak, kepatuhan UU PDP untuk produk komersial
- Ringkasan atau prediksi kepatuhan berbasis AI

## Catatan kerja

- Ini proyek kuliah dengan waktu terbatas: utamakan solusi sederhana yang bisa didemokan, bukan arsitektur produksi.
- Kode belum pernah di-compile di lingkungan ini; selalu uji di board asli dan perhatikan Serial Monitor (115200).
- Saat mengubah aturan status, struktur data, atau pin, perbarui file ini dan dokumen di `docs/` bersamaan.
