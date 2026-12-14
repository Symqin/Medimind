# MediMind — Kotak Obat Pintar 3 Sekat (ESP32 + Firebase + Flutter)

Sistem pemantau kepatuhan minum obat keluarga berbasis **ESP32 Dev Module**, **Firebase (Spark / Gratis)**, dan **aplikasi mobile Flutter (Android & Web)** untuk proyek **Sistem Benam** — UIN Syarif Hidayatullah Jakarta.

```text
Kotak MediMind (ESP32)  <--->  Firebase (Auth + Realtime Database)  <--->  Aplikasi Flutter (HP Keluarga)
```

---

## Fitur Utama

### Perangkat Keras Kotak Obat ([`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino))
- **3 Sekat Harian (`Pagi`, `Siang`, `Malam`)** dengan jadwal default `07:00`, `12:00`, `19:00` WIB yang dapat diubah *real-time* dari HP dan tersimpan terpisah per akun keluarga.
- **Offline-First, Sinkronisasi Boot Otomatis, & Antrean Riwayat Offline:** logika jadwal berjalan lokal pada **RTC DS3231** + persistensi status harian (`s0`–`s2`, `stTgl`) dan `ownerUid` di flash **`Preferences`**. Setiap kali menyala dengan WiFi aktif, ESP32 menahan alarm sementara (OLED `sync...`, maks 15 detik) untuk menyinkronkan `owner`, `jadwal`, `status`, dan mengecek `users/{ownerUid}/riwayat/{YYYY-MM-DD}_{sekat}/hasil` sehingga status kotak & Beranda HP otomatis menyamakan diri dengan riwayat hari ini (self-heal). Saat menyala tanpa WiFi, mode offline-first langsung aktif dari flash dengan **antrean riwayat offline 3 slot** (`rqP0..2` / `rqB0..2`).
- **Deteksi Tutup Magnetik (MC-38):** mencatat pembukaan sekat secara fisik menjadi `Tepat waktu` atau `Terlambat`, atau `Terlewat` setelah melewati batas 30 menit.
- **Alarm Buzzer Terukur (`bip bip bip bip`):** pola `250 ms` ON / `250 ms` OFF berbasis hardware `Ticker` (tidak macet menyala terus saat sinkronisasi TLS) selama penuh jendela 30 menit hingga sekat dibuka, dimatikan manual, atau masuk `Terlewat`.
- **Layar OLED SSD1306 (128×64):** menampilkan mode **PAIRING KOTAK** (ID `MM-XXXXXX` + kode 6 digit) sebelum terhubung, dan berganti otomatis ke tampilan jam WIB, status koneksi, serta status 3 sekat setelah pairing (tetap tampil walau menyala offline).
- **Push Button Multi-Fungsi (GPIO 12, `INPUT_PULLUP`, debounce `>= 90 ms` anti-noise buzzer):**
  - **Tekan singkat (`< 3 dtk`):** diamkan bunyi buzzer saat alarm menyala dan sinkron dua arah ke HP (`Buzzer Sudah Diam`); LED sekat tetap berkedip sampai sekat dibuka.
  - **Tahan `3–7 detik` lalu lepas:** **Unpair kotak** dari pemilik saat ini, **langsung mematikan seluruh LED & buzzer**, dan membuat kode pairing 6 angka baru **tanpa menghapus WiFi** (tersinkron otomatis ke Firebase; jika sedang offline, disinkronkan begitu online).
  - **Tahan `>= 8 detik`:** **Reset WiFi** dan membuka portal hotspot non-blocking `MediMind-Setup` (`192.168.4.1`) via `WiFiManager` lengkap dengan umpan balik koneksi otomatis di browser HP.
- **Mute Buzzer Dua Arah:** ESP32 memantau `devices/{id}/muteBuzzer` setiap 2 detik saat alarm aktif sekaligus menyinkronkan status mute dari tombol fisik kotak ke aplikasi HP.

### Aplikasi Mobile & Web ([`app/`](app/))
- **Autentikasi Keluarga:** Login & Daftar dengan **Email/Password** atau **Masuk dengan Google** (menggunakan logo resmi Google 4 warna, Android Credential Manager via `google_sign_in`, dan popup di Web). Otomatis jatuh ke **Mode Demo Lokal** jika proyek belum terhubung Firebase.
- **Isolasi Jadwal & Riwayat Per Akun:** jadwal (`users/{uid}/jadwal`) dan riwayat harian (`users/{uid}/riwayat/{YYYY-MM-DD}_{sekat}`, maks 1 entri per sekat/hari, maks 3 dosis/hari) disimpan terpisah per akun keluarga. Saat ganti akun di kotak yang sama, jadwal dan status hari ini milik akun tersebut otomatis dipulihkan tanpa mencampur data akun lain.
- **Pairing Aman 6 Digit & Auto-Unpair:** hubungkan kotak `MM-XXXXXX` memakai kode 6 angka dari layar OLED; bisa dilepas dari **Setelan → Lepas Kotak Ini** atau langsung dari tombol fisik kotak (aplikasi otomatis kembali ke layar Tambah Kotak saat kotak di-unpair dari hardware).
- **Beranda (Dashboard) Real-Time & Deteksi Otomatis Offline:** status `Online`/`Offline` otomatis beralih ke `Offline` jika detak jantung (`lastSeen` UTC) ESP32 berhenti `> 90 detik` (disegarkan tiap 15 detik dengan toleransi selisih jam `-120 dtk`), ringkasan dosis hari ini, riwayat pembukaan terakhir, jadwal & badge status 3 sekat, serta kartu **Kontrol Buzzer** yang selalu tampil di Beranda dan menyinkronkan status `Buzzer Sudah Diam` dari kotak maupun HP.
- **Atur Jadwal & Notifikasi Lokal:** ubah jadwal 24 jam WIB per sekat (sekat yang jamnya diubah otomatis di-reset ke `Menunggu` dan entri riwayat hari ini untuk sekat tersebut dihapus agar statistik tetap akurat 3 dosis/hari) dan terima notifikasi lokal (`flutter_local_notifications`) ketika status berubah menjadi `Waktunya minum` atau `Terlewat`.
- **Riwayat & Statistik Kepatuhan (Deterministik, Bukan AI):** filter per sekat, kepatuhan 7 hari / 30 hari, persentase tepat waktu, rata-rata keterlambatan, grafik batang `fl_chart`, dan perhitungan *streak* terdeduplikasi maks 1 entri/sekat/hari.
- **Tema Hangat & Pengalih Tema:** desain **Warm Linen & Deep Botanical Pine** (Terang) serta **Deep Obsidian Pine** (Gelap) dengan font **`Plus Jakarta Sans`**, tombol cepat 1-tap (ikon matahari/bulan di kanan atas Login, Tambah Kotak, dan Beranda), serta pilihan `Sistem / Terang / Gelap` di **Setelan → Tampilan Aplikasi** yang tersimpan di perangkat.

---

## Rilis Aplikasi Android (APK)

Aplikasi Android siap pasang tersedia melalui halaman **[GitHub Releases](https://github.com/Symqin/Medimind/releases)** (file `app-release.apk`) atau dapat dibangun langsung dari kode sumber di folder [`app/`](app/).

| Spesifikasi Rilis | Detail |
|---|---|
| **Versi Aplikasi** | `v1.0.0` (`versionCode: 1`) |
| **Tanggal Rilis** | 14 Desember 2026 |
| **Nama Paket (`applicationId`)** | `com.medimind.medimind` |
| **Minimum OS Android** | **Android 7.0 Nougat (API 24)** atau lebih baru |
| **File & Ukuran APK** | `app-release.apk` (`~53.1 MB`, universal ABI) |
| **Izin Aplikasi** | `INTERNET`, `POST_NOTIFICATIONS` (notifikasi lokal Android 13+) |
| **Kompatibilitas Firmware** | [`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino) (FirebaseClient v2.1+, boot sync & self-heal riwayat) |

### Yang Termasuk di Rilis `v1.0.0`
- Login & Daftar dengan **Email/Password** serta **Masuk dengan Google** (logo resmi Google 4 warna, Android Credential Manager).
- **Pairing 6 digit** ke kotak `MM-XXXXXX` dan **auto-unpair** otomatis ketika kotak dilepas dari tombol fisik hardware.
- **Isolasi jadwal & riwayat per akun** (`users/{uid}/jadwal` dan `users/{uid}/riwayat/{YYYY-MM-DD}_{sekat}`, maksimal 3 dosis/hari).
- **Beranda real-time** dengan deteksi otomatis **Offline** bila detak jantung ESP32 berhenti `> 90 detik`, toleransi selisih jam RTC (`-120 dtk`), dan sinkronisasi **Kontrol Buzzer 2 arah** (`Diamkan Buzzer` / `Buzzer Sudah Diam`).
- **Atur Jadwal 24 jam WIB**, **Riwayat** terfilter per sekat, **Statistik Kepatuhan deterministik** (`fl_chart`, 7/30 hari, streak), **notifikasi lokal**, dan **pengalih tema Terang/Gelap/Sistem**.

### Cara Instalasi di HP Android
1. Unduh file **`app-release.apk`** dari halaman **[Releases](https://github.com/Symqin/Medimind/releases)** (atau hasil build lokal di `app/build/app/outputs/flutter-apk/app-release.apk`).
2. Buka file APK di HP Android. Jika muncul peringatan keamanan, aktifkan izin **Instal aplikasi tidak dikenal (*Install unknown apps*)** untuk browser/file manager yang dipakai.
3. Tekan **Instal**, lalu buka aplikasi **MediMind** dan izinkan **Notifikasi** saat diminta agar pengingat `Waktunya minum` / `Terlewat` dapat tampil.
4. Masuk dengan **Google** atau **Email/Password**, lalu masukkan **ID Kotak (`MM-XXXXXX`)** dan **Kode Pairing 6 digit** yang tampil di layar OLED kotak obat.

> **Catatan:** File `.apk` tidak disimpan di dalam branch Git (`app/build/` masuk `.gitignore`) agar repositori tetap ringan. Untuk merilis ulang APK secara lokal, jalankan `flutter build apk --release` di dalam folder [`app/`](app/).

---

## Struktur Repositori

| Path | Keterangan |
|---|---|
| [`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino) | Firmware produksi ESP32 (FirebaseClient v2.1+, WiFiManager, RTC DS3231, OLED, hardware & remote mute/unpair) |
| [`firmware/MediMind/secrets.example.h`](firmware/MediMind/secrets.example.h) | Template kredensial Firebase untuk ESP32 (disalin menjadi `secrets.h` yang diabaikan Git) |
| [`app/`](app/) | Proyek aplikasi Flutter (Android & Web) + unit/widget test + aset ikon & font |
| [`firebase/database.rules.json`](firebase/database.rules.json) | Security Rules Firebase Realtime Database untuk `users/$uid` dan `devices/$deviceId` |
| [`firebase.json`](firebase.json) & [`.firebaserc`](.firebaserc) | Konfigurasi Firebase CLI |
| [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md) | Panduan langkah demi langkah setup Firebase, ESP32, & Flutter |
| [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf) | Dokumentasi lengkap sistem (PDF, 18 halaman) |
| [`docs/Dokumentasi_MediMind.docx`](docs/Dokumentasi_MediMind.docx) | Dokumentasi lengkap sistem format Microsoft Word |
| [`PRODUCT.md`](PRODUCT.md), [`DESIGN.md`](DESIGN.md), [`CLAUDE.md`](CLAUDE.md) | Dokumen konteks produk, sistem desain antarmuka, dan spesifikasi teknis proyek |

---

## Spesifikasi & Peta Pin Perangkat Keras (ESP32 Dev Module)

| Komponen | Pin ESP32 | Mode | Catatan Rangkaian |
|---|---|---|---|
| OLED 0,96" SSD1306 (`0x3C`) | `SDA 21`, `SCL 22` | I2C | `VCC -> 3V3`, `GND -> GND` |
| RTC DS3231 HW-084 (`0x68`) | `SDA 21`, `SCL 22` | I2C | Berbagi jalur I2C dengan OLED; baterai koin menjaga jam |
| MC-38 Sekat Pagi / Siang / Malam | `32` / `33` / `25` | `INPUT_PULLUP` | Kabel kedua ke `GND` (magnet dekat = `LOW`, dibuka = `HIGH`) |
| LED Sekat Pagi / Siang / Malam | `26` / `27` / `14` | `OUTPUT` | Seri dengan resistor `220 Ω` menuju `GND` |
| Buzzer Aktif | `13` | `OUTPUT` | Kaki `(+)` ke `GPIO 13`, `(-)` ke `GND` |
| Push Button (2 kaki) | `12` | `INPUT_PULLUP` | **Hanya** hubungkan ke `GND` — **jangan** beri pull-up ke `3V3` karena `GPIO 12` adalah boot strapping pin |
| Catu Daya | Port USB ESP32 | `5V DC` | Adaptor `5V 2A` |

---

## Aturan Status & Jendela Waktu

| Status (Database & App) | Tampilan OLED | Aturan Pemicu (WIB / UTC+7) |
|---|---|---|
| `Menunggu` | `tunggu` | Belum memasuki waktu jadwal; reset otomatis setiap pukul `00:00 WIB` |
| `Waktunya minum` | `MINUM!` | Jadwal tiba (`0 .. < 30 menit`); LED sekat berkedip & buzzer berbunyi |
| `Tepat waktu` | `tepat` | Sekat dibuka `<= 30 menit` sebelum jadwal atau `<= 10 menit` setelah jadwal |
| `Terlambat` | `telat` | Sekat dibuka `> 10 menit` hingga `< 30 menit` setelah jadwal |
| `Terlewat` | `lewat` | Sekat tidak dibuka sampai `>= 30 menit` setelah jadwal |

---

## Skema Firebase Realtime Database

```text
devices/{idKotak}                  // contoh: "MM-A1B2C3"
  owner:      "uid_pemilik" | null // null jika belum/sudah di-unpair
  pairCode:   "482915"             // 6 digit dari OLED; dihapus saat pairing berhasil
  online:     true | false
  lastSeen:   1797068705           // unix timestamp UTC (detik); Offline otomatis jika > 90 dtk
  muteBuzzer: false | true         // sinkron 2 arah (HP <-> tombol fisik ESP32)
  jadwal:     { pagi: "07:00", siang: "12:00", malam: "19:00" }
  status:     { tanggal: "2026-12-14", pagi: "Menunggu", siang: "Waktunya minum", malam: "Menunggu" }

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
3. Upload [`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino) ke **ESP32 Dev Module**.
4. Sambungkan HP ke WiFi `MediMind-Setup` (`192.168.4.1`) untuk mengatur WiFi **2.4 GHz**.

### 3. Aplikasi Flutter
1. Daftarkan **SHA-1** & **SHA-256** keystore ke aplikasi Android di Firebase Console agar **Masuk dengan Google** aktif.
2. Jalankan konfigurasi di folder `app/`:
   ```powershell
   cd app
   flutterfire configure --platforms=android,web --android-package-name=com.medimind.medimind
   flutter pub get
   ```
3. Uji dan bangun APK rilis:
   ```powershell
   flutter analyze
   flutter test
   flutter build apk --release
   ```
   File APK hasil build tersedia di `app/build/app/outputs/flutter-apk/app-release.apk`.

---

## Status Verifikasi Terkini

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` (0 warning, 0 error) |
| `flutter test` | 9/9 unit & widget test lulus (`app_controller_test.dart`, `statistics_calculator_test.dart`, & `widget_test.dart`) |
| `arduino-cli compile --fqbn esp32:esp32:esp32 firmware/MediMind` | Sukses — `1.231.670 bytes (93%)` flash, `54.500 bytes (16%)` RAM |
| `flutter build apk --release` | Sukses — `app-release.apk` (`53.1 MB`, Android minSdk 24 / Android 7.0+) |
| `firebase deploy --only database` | Security Rules aktif pada proyek Firebase (termasuk izin baca/tulis ESP32 pada `users/$uid/riwayat`) |

---

## Dokumentasi Lengkap
- Panduan Setup Praktis: [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md)
- Dokumen PDF Lengkap: [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf)
- Dokumen Word Lengkap: [`docs/Dokumentasi_MediMind.docx`](docs/Dokumentasi_MediMind.docx)
