<div align="center">

<img src="app/assets/icon/medimind_logo.png" alt="Logo MediMind" width="92" />

# MediMind

**Kotak Obat Pintar 3 Sekat (Pagi, Siang, Malam) — ESP32 + Firebase + Flutter**

Sistem pemantau kepatuhan minum obat keluarga berbasis **ESP32 Dev Module**, **Firebase (Spark / Gratis)**, dan **aplikasi Flutter (Android & Web)** untuk proyek **Sistem Benam** — UIN Syarif Hidayatullah Jakarta.

![Platform](https://img.shields.io/badge/Hardware-ESP32%20Dev%20Module-0B7F5E?style=flat-square)
![App](https://img.shields.io/badge/Mobile-Flutter%20%28Android%207.0%2B%29-02569B?style=flat-square)
![Backend](https://img.shields.io/badge/Cloud-Firebase%20Spark%20%28Gratis%29-F57C00?style=flat-square)
![Release](https://img.shields.io/badge/Release-v1.0.0-16A34A?style=flat-square)

[Unduh APK (Releases)](https://github.com/Symqin/Medimind/releases) · [Panduan Setup](docs/PANDUAN_SETUP.md) · [Dokumentasi PDF](docs/Dokumentasi_MediMind.pdf) · [Firmware ESP32](firmware/MediMind/MediMind.ino)

</div>

---

## Daftar Isi

- [Arsitektur Sistem](#arsitektur-sistem)
- [Fitur Utama](#fitur-utama)
- [Rilis Aplikasi Android (APK)](#rilis-aplikasi-android-apk)
- [Struktur Repositori](#struktur-repositori)
- [Peta Pin Perangkat Keras](#peta-pin-perangkat-keras)
- [Aturan Status & Jendela Waktu](#aturan-status--jendela-waktu)
- [Skema Firebase Realtime Database](#skema-firebase-realtime-database)
- [Panduan Cepat Setup & Build](#panduan-cepat-setup--build)
- [Status Verifikasi Terkini](#status-verifikasi-terkini)
- [Dokumentasi Lengkap](#dokumentasi-lengkap)

---

## Arsitektur Sistem

```text
Kotak MediMind (ESP32)  <--->  Firebase (Auth + Realtime Database)  <--->  Aplikasi Flutter (HP Keluarga)
```

Seluruh logika jadwal dan alarm berjalan lokal di ESP32 (**offline-first** menggunakan RTC DS3231 + flash `Preferences`), sementara Firebase Realtime Database (paket Spark gratis, tanpa Cloud Functions) menyinkronkan jadwal, status, mute buzzer dua arah, dan riwayat per akun secara *real-time*.

---

## Fitur Utama

### Perangkat Keras Kotak Obat ([`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino))
- **3 Sekat Harian (`Pagi`, `Siang`, `Malam`):** jadwal bawaan `07:00`, `12:00`, `19:00` WIB yang dapat diubah *real-time* dari HP dan tersimpan terpisah per akun keluarga.
- **Offline-First & Sinkronisasi Boot Otomatis:** saat menyala dengan WiFi aktif, ESP32 menahan alarm sementara (OLED `sync...`, maks 15 detik) untuk menyinkronkan `owner`, `jadwal`, `status`, dan `users/{ownerUid}/riwayat` hari ini (self-heal otomatis). Saat menyala tanpa WiFi, kotak langsung beroperasi dari flash dengan **antrean riwayat offline 3 slot** (`rqP0..2` / `rqB0..2`).
- **Sensor Magnetik MC-38 & Alarm Terukur:** mendeteksi pembukaan tutup secara fisik menjadi `Tepat waktu`, `Terlambat`, atau `Terlewat` (batas 30 menit). Buzzer berbunyi `bip bip bip bip` (`250 ms` ON / `250 ms` OFF via hardware `Ticker`) selama penuh jendela 30 menit hingga sekat dibuka atau dibisukan.
- **Layar OLED SSD1306 (128×64):** menampilkan mode **PAIRING KOTAK** (ID `MM-XXXXXX` + kode 6 digit) sebelum terhubung, lalu otomatis beralih ke jam WIB, status koneksi, dan status 3 sekat setelah pairing.
- **Push Button Multi-Fungsi (GPIO 12, `INPUT_PULLUP`, debounce `>= 90 ms`):**
  - **Tekan singkat (`< 3 dtk`):** diamkan buzzer saat alarm menyala dan sinkron dua arah ke HP (`Buzzer Sudah Diam`); LED tetap berkedip sampai sekat dibuka.
  - **Tahan `3–7 dtk` lalu lepas:** **Unpair kotak**, langsung mematikan seluruh LED & buzzer, dan membuat kode pairing 6 digit baru **tanpa menghapus WiFi**.
  - **Tahan `>= 8 dtk`:** **Reset WiFi** dan membuka portal non-blocking `MediMind-Setup` (`192.168.4.1`) lengkap dengan umpan balik koneksi otomatis di browser HP.

### Aplikasi Mobile & Web ([`app/`](app/))
- **Autentikasi Keluarga:** Login & Daftar dengan **Email/Password** atau **Masuk dengan Google** (logo resmi Google 4 warna, Android Credential Manager). Otomatis jatuh ke **Mode Demo Lokal** jika Firebase belum terhubung.
- **Isolasi Jadwal & Riwayat Per Akun:** jadwal (`users/{uid}/jadwal`) dan riwayat harian (`users/{uid}/riwayat/{YYYY-MM-DD}_{sekat}`, maks 3 dosis/hari) terpisah per akun tanpa mencampur data akun lain di kotak yang sama.
- **Pairing 6 Digit & Auto-Unpair:** hubungkan kotak `MM-XXXXXX` dari layar OLED; aplikasi otomatis kembali ke layar Tambah Kotak saat kotak dilepas dari tombol fisik hardware.
- **Layar Hari ini Real-Time & Auto-Offline:** otomatis menandai kotak **Offline** bila detak jantung `lastSeen` berhenti `> 90 detik` (disegarkan tiap 15 detik, toleransi selisih jam `-120 dtk`), dilengkapi tombol **Diamkan buzzer 2 arah** yang selalu tampil di layar Hari ini (aktif saat alarm).
- **Atur Jadwal, Riwayat, & Statistik Kepatuhan (Deterministik, Bukan AI):** ubah jadwal 24 jam WIB (jam yang belum lewat berlaku hari ini dan mengganti catatan hari ini sekat itu; jam yang sudah lewat berlaku besok dengan label `Mulai besok`), notifikasi lokal (`flutter_local_notifications`), grafik batang per sekat, kepatuhan 7/30 hari, rata-rata keterlambatan, dan *streak*.
- **Tema Hangat & Pengalih Tema:** palet klinis: putih kehijauan, kartu putih lembut, dan satu warna aksi mint segar (Terang) serta hijau malam (Gelap) dengan font **`Figtree`**, dan pilihan persisten `Sistem / Terang / Gelap`.

---

## Rilis Aplikasi Android (APK)

Aplikasi Android siap pasang tersedia di **[GitHub Releases](https://github.com/Symqin/Medimind/releases)** (`app-release.apk`) atau dapat dibangun dari kode sumber di [`app/`](app/).

| Spesifikasi Rilis | Detail |
|---|---|
| **Versi Aplikasi** | `v1.0.0` (`versionCode: 1`) |
| **Tanggal Rilis** | 15 Desember 2026 |
| **Nama Paket (`applicationId`)** | `com.medimind.medimind` |
| **Minimum OS Android** | **Android 7.0 Nougat (API 24)** atau lebih baru |
| **File & Ukuran APK** | `app-release.apk` (`~52.6 MB`, universal ABI) |
| **Izin Aplikasi** | `INTERNET`, `POST_NOTIFICATIONS` (notifikasi lokal Android 13+) |
| **Kompatibilitas Firmware** | [`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino) (FirebaseClient v2.1+, boot sync & self-heal riwayat) |

### Yang Termasuk di Rilis `v1.0.0`
- Login **Email/Password** & **Masuk dengan Google**, pairing 6 digit, dan **auto-unpair** dari tombol hardware.
- Isolasi **jadwal & riwayat per akun** (maks 1 entri/sekat/hari, 3 dosis/hari) dengan statistik kepatuhan deterministik.
- Layar Hari ini *real-time* dengan deteksi otomatis **Offline** (`> 90 detik`), toleransi selisih jam RTC, **Diamkan buzzer 2 arah**, notifikasi lokal, dan tema Terang/Gelap/Sistem.

### Cara Instalasi di HP Android
1. Unduh **`app-release.apk`** dari **[GitHub Releases](https://github.com/Symqin/Medimind/releases)** (atau hasil build lokal di `app/build/app/outputs/flutter-apk/app-release.apk`).
2. Buka file APK di HP Android dan aktifkan izin **Instal aplikasi tidak dikenal (*Install unknown apps*)** bila diminta.
3. Tekan **Instal**, buka **MediMind**, lalu izinkan **Notifikasi** agar pengingat `Waktunya minum` / `Terlewat` dapat muncul.
4. Masuk dengan **Google** atau **Email/Password**, kemudian masukkan **ID Kotak (`MM-XXXXXX`)** dan **Kode Pairing 6 digit** dari layar OLED kotak obat.

> **Catatan:** File `.apk` tidak di-commit ke branch Git (`app/build/` masuk `.gitignore`) agar repositori tetap ringan. Untuk membangun ulang secara lokal, jalankan `flutter build apk --release` di folder [`app/`](app/).

---

## Struktur Repositori

| Path | Keterangan |
|---|---|
| [`firmware/MediMind/`](firmware/MediMind/) | Firmware produksi ESP32 modular 7 tab (`MediMind.ino`, `waktu_identitas.ino`, `firebase_status.ino`, `firebase_riwayat.ino`, `firebase_perangkat.ino`, `alarm_logika.ino`, `tombol_oled_wifi.ino`) |
| [`firmware/MediMind/secrets.example.h`](firmware/MediMind/secrets.example.h) | Template kredensial Firebase untuk ESP32 (salin ke `secrets.h` yang diabaikan Git) |
| [`app/`](app/) | Proyek aplikasi Flutter (Android & Web), aset ikon/font, dan unit/widget test |
| [`firebase/database.rules.json`](firebase/database.rules.json) | Security Rules Firebase Realtime Database untuk `users/$uid` dan `devices/$deviceId` |
| [`firebase.json`](firebase.json) & [`.firebaserc`](.firebaserc) | Konfigurasi Firebase CLI |
| [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md) | Panduan langkah demi langkah setup Firebase, ESP32, & Flutter |
| [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf) | Dokumentasi lengkap sistem (PDF, 16 halaman) |
| [`docs/Dokumentasi_MediMind.docx`](docs/Dokumentasi_MediMind.docx) | Dokumentasi lengkap sistem format Microsoft Word |
| [`PRODUCT.md`](PRODUCT.md), [`DESIGN.md`](DESIGN.md), [`CLAUDE.md`](CLAUDE.md) | Dokumen konteks produk, sistem desain antarmuka, dan spesifikasi teknis proyek |

---

## Peta Pin Perangkat Keras

Board target: **ESP32 Dev Module** (suplai USB `5V 2A`).

| Komponen | Pin ESP32 | Mode | Catatan Rangkaian |
|---|---|---|---|
| OLED 0,96" SSD1306 (`0x3C`) | `SDA 21`, `SCL 22` | I2C | `VCC -> 3V3`, `GND -> GND` |
| RTC DS3231 HW-084 (`0x68`) | `SDA 21`, `SCL 22` | I2C | Berbagi jalur I2C dengan OLED; baterai koin menjaga jam |
| MC-38 Sekat Pagi / Siang / Malam | `32` / `33` / `25` | `INPUT_PULLUP` | Kabel kedua ke `GND` (magnet dekat = `LOW`, dibuka = `HIGH`) |
| LED Sekat Pagi / Siang / Malam | `26` / `27` / `14` | `OUTPUT` | Seri dengan resistor `220 Ω` menuju `GND` |
| Buzzer Aktif | `13` | `OUTPUT` | Kaki `(+)` ke `GPIO 13`, `(-)` ke `GND` |
| Push Button (2 kaki) | `12` | `INPUT_PULLUP` | **Hanya** hubungkan ke `GND` — **jangan** beri pull-up ke `3V3` (boot strapping pin) |

---

## Aturan Status & Jendela Waktu

| Status (Database & App) | Tampilan OLED | Aturan Pemicu (WIB / UTC+7) |
|---|---|---|
| `Menunggu` | `tunggu` | Belum memasuki waktu jadwal; reset otomatis setiap pukul `00:00 WIB` |
| `Waktunya minum` | `MINUM!` | Jadwal tiba (`0 .. < 30 menit`); LED sekat berkedip & buzzer berbunyi |
| `Tepat waktu` | `tepat` | Sekat dibuka `<= 30 menit` sebelum jadwal atau `<= 10 menit` setelah jadwal |
| `Terlambat` | `telat` | Sekat dibuka `> 10 menit` hingga `< 30 menit` setelah jadwal |
| `Terlewat` | `lewat` | Sekat tidak dibuka sampai `>= 30 menit` setelah jadwal, termasuk saat kotak mati selama jam minum (kecuali sekat yang jamnya diatur ke jam yang sudah lewat, atau kotak yang baru dipairing setelah jam jadwal lewat: berlaku mulai besok) |

**Mengubah jadwal dari aplikasi** (jam baru dibanding jam sekarang, diputuskan oleh ESP32 dengan jam RTC-nya):
- **Sama dengan atau setelah jam sekarang** → berlaku hari ini; status sekat kembali `Menunggu` dan riwayat hari ini sekat itu dihapus (juga jika sudah tercatat). Jika jamnya tepat jam sekarang, alarm langsung berbunyi.
- **Sudah lewat** → berlaku besok; catatan hari ini tetap tersimpan. Sekat yang belum punya hasil tidak berbunyi dan tidak dihitung `Terlewat` hari itu (label `Mulai besok` di aplikasi).
- Jika kotak offline, jadwal diterapkan saat kotak online lagi (termasuk setelah boot).

**Batas tengah malam:** jendela minum tidak melewati pukul `00:00`. Jadwal sebelum `00:30` baru bisa dibuka lebih awal mulai `00:00`; jadwal di atas `23:30` terpotong pukul `00:00` dan alarm yang belum dibuka dicatat `terlewat` untuk tanggal kemarin.

---

## Skema Firebase Realtime Database

```text
devices/{idKotak}                  // contoh: "MM-A1B2C3"
  owner:      "uid_pemilik" | null // null jika belum/sudah di-unpair
  pairCode:   "482915"             // 6 digit dari OLED; dihapus saat pairing berhasil
  claimCode:  "482915"             // kode yang diketik saat klaim, dicek Security Rules lalu dihapus
  online:     true | false
  lastSeen:   1797068705           // unix timestamp UTC (detik); Offline otomatis jika > 90 dtk
  muteBuzzer: false | true         // sinkron 2 arah (HP <-> tombol fisik ESP32)
  jadwal:     { pagi: "07:00", siang: "12:00", malam: "19:00" }
  status:     { tanggal: "2026-12-14", pagi: "Menunggu", siang: "Waktunya minum", malam: "Menunggu" }
                                   // ditulis ESP32, selalu lengkap 3 sekat + tanggal; aplikasi membaca
                                   // status bertanggal lain sebagai Menunggu

users/{uid}
  nama:    "Nama Keluarga"
  devices: { "MM-A1B2C3": true }
  jadwal:  { pagi: "07:00", siang: "12:00", malam: "19:00" }
  riwayat/{YYYY-MM-DD}_{sekat}:    // maks 1 entri per sekat/hari (3 dosis/hari)
    sekat:    "pagi" | "siang" | "malam"
    tanggal:  "YYYY-MM-DD"
    jam:      "HH:MM" | "-"
    hasil:    "tepat" | "terlambat" | "terlewat"
    selisih:  4 | -5 | null        // menit relatif terhadap jadwal
```

Seluruh kredensial asli (`firmware/MediMind/secrets.h`, `app/android/app/google-services.json`, `app/lib/firebase_options.dart`) tidak disertakan di repositori dan dijaga oleh [`.gitignore`](.gitignore).

---

## Panduan Cepat Setup & Build

Ikuti panduan lengkap pada [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md), atau ringkasan berikut:

### 1. Firebase (Paket Spark — Gratis)
1. Aktifkan **Authentication** (`Email/Password` & `Google`), buat 1 akun perangkat ESP32 (mis. `perangkat@medimind.id`), dan catat **User UID**-nya.
2. Buat **Realtime Database**, masukkan UID perangkat ke [`firebase/database.rules.json`](firebase/database.rules.json), lalu deploy:
   ```powershell
   firebase deploy --only database
   ```

### 2. Firmware ESP32
1. Salin [`firmware/MediMind/secrets.example.h`](firmware/MediMind/secrets.example.h) menjadi `firmware/MediMind/secrets.h` lalu isi API Key, Database URL, email, dan password akun perangkat.
2. Pasang board **esp32** (Espressif) dan 5 library: `FirebaseClient` (v2.1+), `WiFiManager`, `RTClib`, `Adafruit SSD1306`, dan `Adafruit GFX Library`.
3. Upload [`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino) ke **ESP32 Dev Module**, lalu sambungkan HP ke WiFi `MediMind-Setup` (`192.168.4.1`) untuk mengatur WiFi **2.4 GHz**.

### 3. Aplikasi Flutter
1. Daftarkan **SHA-1** & **SHA-256** keystore ke aplikasi Android di Firebase Console agar **Masuk dengan Google** aktif.
2. Konfigurasi, uji, dan bangun APK rilis dari folder `app/`:
   ```powershell
   cd app
   flutterfire configure --platforms=android,web --android-package-name=com.medimind.medimind
   flutter pub get
   flutter analyze
   flutter test
   flutter build apk --release
   ```

---

## Status Verifikasi Terkini

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` (0 warning, 0 error) |
| `flutter test` | 20/20 unit & widget test lulus (`app_controller_test.dart`, `models_test.dart`, `statistics_calculator_test.dart`, & `widget_test.dart`) |
| `arduino-cli compile --fqbn esp32:esp32:esp32 firmware/MediMind` | Sukses — `1.231.606 bytes (93%)` flash, `54.508 bytes (16%)` RAM |
| `flutter build apk --release` | Sukses — `app-release.apk` (`52.6 MB`, Android minSdk 24 / Android 7.0+) |
| `firebase deploy --only database` | Security Rules aktif pada proyek Firebase (termasuk izin baca/tulis ESP32 pada `users/$uid/riwayat`) |

---

## Dokumentasi Lengkap

- Panduan Setup Praktis: [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md)
- Dokumen PDF Lengkap: [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf)
- Dokumen Word Lengkap: [`docs/Dokumentasi_MediMind.docx`](docs/Dokumentasi_MediMind.docx)
