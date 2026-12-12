# MediMind — Kotak Obat Pintar 3 Sekat (ESP32 + Firebase + Flutter)

Sistem pemantau kepatuhan minum obat keluarga berbasis **ESP32 Dev Module**, **Firebase (Spark / Gratis)**, dan **aplikasi mobile Flutter (Android & Web)** untuk proyek **Sistem Benam** — UIN Syarif Hidayatullah Jakarta.

```text
Kotak MediMind (ESP32)  <--->  Firebase (Auth + Realtime Database)  <--->  Aplikasi Flutter (HP Keluarga)
```

---

## Fitur Utama

### Perangkat Keras Kotak Obat ([`firmware/MediMind/MediMind.ino`](firmware/MediMind/MediMind.ino))
- **3 Sekat Harian (`Pagi`, `Siang`, `Malam`)** dengan jadwal default `07:00`, `12:00`, `19:00` WIB yang dapat diubah *real-time* dari HP.
- **Offline-First & Tahan Mati Listrik:** logika jadwal berjalan lokal pada **RTC DS3231** + persistensi status harian di flash **`Preferences`** (`s0`–`s2`, `stTgl`), dilengkapi validasi bacaan RTC I2C (`waktuValid()`) agar putus WiFi / reboot tidak memicu ulang alarm sekat yang sudah selesai.
- **Deteksi Tutup Magnetik (MC-38):** mencatat pembukaan sekat secara fisik menjadi `Tepat waktu` atau `Terlambat`, atau `Terlewat` setelah melewati batas 30 menit.
- **Layar OLED SSD1306 (128×64):** menampilkan mode **PAIRING KOTAK** (ID `MM-XXXXXX` + kode 6 digit) sebelum terhubung, dan berganti otomatis ke tampilan jam WIB, status koneksi, serta status 3 sekat setelah pairing.
- **Push Button Multi-Fungsi (GPIO 12, `INPUT_PULLUP`):**
  - **Tekan singkat (`< 3 dtk`):** diamkan bunyi buzzer saat alarm menyala (LED sekat tetap berkedip sampai sekat dibuka).
  - **Tahan `3–7 detik` lalu lepas:** **Unpair kotak** dari pemilik saat ini dan membuat kode pairing 6 angka baru **tanpa menghapus WiFi** (tersinkron otomatis ke Firebase; jika sedang offline, disinkronkan begitu online).
  - **Tahan `>= 8 detik`:** **Reset WiFi** dan membuka portal hotspot `MediMind-Setup` (`192.168.4.1`) via `WiFiManager`.
- **Mute Buzzer Jarak Jauh:** ESP32 memantau `devices/{id}/muteBuzzer` setiap 2 detik saat alarm aktif sehingga buzzer bisa dimatikan langsung dari aplikasi HP.

### Aplikasi Mobile & Web ([`app/`](app/))
- **Autentikasi Keluarga:** Login & Daftar dengan **Email/Password** atau **Masuk dengan Google** (menggunakan logo resmi Google 4 warna, Android Credential Manager via `google_sign_in`, dan popup di Web). Otomatis jatuh ke **Mode Demo Lokal** jika proyek belum terhubung Firebase.
- **Pairing Aman 6 Digit:** hubungkan kotak `MM-XXXXXX` memakai kode 6 angka dari layar OLED; bisa dilepas kembali dari menu **Setelan → Lepas Kotak Ini**.
- **Beranda (Dashboard) Real-Time:** status `Online`/`Offline`, `lastSeen`, riwayat pembukaan sekat terakhir, jadwal & badge status 3 sekat, serta kartu **Kontrol Buzzer (Diamkan Buzzer)** yang selalu terlihat di Beranda dan aktif otomatis saat ada sekat berstatus `Waktunya minum`.
- **Atur Jadwal & Notifikasi Lokal:** ubah jadwal 24 jam WIB per sekat dan terima notifikasi lokal (`flutter_local_notifications`) ketika status berubah menjadi `Waktunya minum` atau `Terlewat`.
- **Riwayat & Statistik Kepatuhan (Deterministik, Bukan AI):** filter per sekat, kepatuhan 7 hari / 30 hari, persentase tepat waktu, rata-rata keterlambatan, grafik batang `fl_chart`, dan perhitungan *streak*.
- **Tema Hangat & Pengalih Tema:** desain **Warm Linen & Deep Botanical Pine** (Terang) serta **Deep Obsidian Pine** (Gelap) dengan font **`Plus Jakarta Sans`**, tombol cepat 1-tap (ikon matahari/bulan di kanan atas Login, Tambah Kotak, dan Beranda), serta pilihan `Sistem / Terang / Gelap` di **Setelan → Tampilan Aplikasi** yang tersimpan di perangkat.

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
| [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf) | Dokumentasi lengkap sistem (PDF, 17 halaman) |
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
  lastSeen:   1797068705           // unix timestamp (detik)
  muteBuzzer: false | true         // perintah mute dari HP (di-reset ESP32 ke false)
  jadwal:     { pagi: "07:00", siang: "12:00", malam: "19:00" }
  status:     { pagi: "Menunggu", siang: "Waktunya minum", malam: "Menunggu" }
  riwayat/{pushId}:
    sekat:    "pagi" | "siang" | "malam"
    tanggal:  "YYYY-MM-DD"
    jam:      "HH:MM" | "-"
    hasil:    "tepat" | "terlambat" | "terlewat"
    selisih:  4 | -5 | null        // menit relatif terhadap jadwal

users/{uid}
  nama:    "Nama Keluarga"
  devices: { "MM-A1B2C3": true }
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
| `flutter test` | 4/4 unit & widget test lulus (`statistics_calculator_test.dart` & `widget_test.dart`) |
| `arduino-cli compile --fqbn esp32:esp32:esp32 firmware/MediMind` | Sukses — `1.221.074 bytes (93%)` flash, `54.396 bytes (16%)` RAM |
| `flutter build apk --release` | Sukses — `app-release.apk` (`53.0 MB`) |
| `firebase deploy --only database` | Security Rules aktif pada proyek Firebase |

---

## Dokumentasi Lengkap
- Panduan Setup Praktis: [`docs/PANDUAN_SETUP.md`](docs/PANDUAN_SETUP.md)
- Dokumen PDF Lengkap: [`docs/Dokumentasi_MediMind.pdf`](docs/Dokumentasi_MediMind.pdf)
- Dokumen Word Lengkap: [`docs/Dokumentasi_MediMind.docx`](docs/Dokumentasi_MediMind.docx)
