# Panduan Lengkap Setup MediMind (ESP32 + Firebase + Flutter)

Panduan ini berisi langkah demi langkah dari nol sampai **kotak obat ESP32**, **Firebase (paket Spark gratis)**, dan **aplikasi mobile Flutter** saling terhubung dan siap didemokan.

---

## Ringkasan Arsitektur & Alur Kerja

```text
Kotak MediMind (ESP32)  <--->  Firebase (Auth + Realtime Database)  <--->  Aplikasi Flutter (HP Keluarga)
```

- **ESP32** menjalankan seluruh logika jadwal & alarm secara lokal (tetap berbunyi walau WiFi mati), menyinkronkan jadwal secara *real-time* lewat Firebase, dan mengirim status + riwayat minum obat.
- **Firebase (Spark / Gratis)** menyediakan **Authentication (Email/Password)** dan **Realtime Database**. Tidak memakai Cloud Functions (paket Blaze).
- **Aplikasi Flutter** menampilkan status 3 sekat *real-time*, mengatur jadwal, diamkan buzzer jarak jauh, beralih tema Terang/Gelap (font `Figtree`), mencatat riwayat & statistik kepatuhan deterministik, serta memunculkan notifikasi lokal.

### Prasyarat
- **Akun Google** untuk masuk ke [Firebase Console](https://console.firebase.google.com/).
- **Arduino IDE** (dengan paket board **esp32 by Espressif**).
- **Flutter SDK** & **Android SDK** (sudah terpasang dan lolos `flutter doctor`).
- **Node.js / npm** (opsional, jika memakai FlutterFire CLI untuk menghubungkan Flutter ke Firebase otomatis).
- **Perangkat keras**: ESP32 Dev Module, OLED SSD1306 (0x3C), RTC DS3231 (0x68), 3 sensor MC-38, 3 LED + resistor 220 Ω, buzzer aktif, push button, adaptor/USB 5V 2A.

---

## Langkah 1: Setup Firebase Console (Paket Spark — Gratis)

> **Penting:** Kerjakan sub-langkah **1.2 (Authentication)** dan **1.3 (Realtime Database)** **sebelum** menghubungkan aplikasi Flutter (Langkah 3), agar URL Realtime Database otomatis ikut masuk ke konfigurasi Flutter.

### 1.1 Buat Proyek Firebase
1. Buka [Firebase Console](https://console.firebase.google.com/) lalu klik **Create a project** (atau **Add project**).
2. Beri nama proyek, misalnya `medimind-iot`.
3. **Google Analytics**: boleh dimatikan (tidak wajib) agar pembuatan proyek lebih cepat, lalu klik **Create project**.
4. Pastikan paket proyek tetap **Spark (Gratis)**.

### 1.2 Aktifkan Authentication (Email/Password & Google) & Buat Akun Perangkat ESP32
1. Di menu kiri Firebase Console, buka **Build → Authentication** → klik **Get started**.
2. Pada tab **Sign-in method**, aktifkan dua penyedia berikut:
   - **Email/Password** → aktifkan **Enable** (biarkan *Email link* mati) → klik **Save**.
   - **Google** → aktifkan **Enable**, pilih *Project support email*, lalu klik **Save**.
3. Pindah ke tab **Users** → klik **Add user** untuk membuat akun khusus perangkat ESP32:
   - **Email**: mis. `perangkat@medimind.id`
   - **Password**: buat kata sandi kuat (minimal 6 karakter) dan **catat**.
   - Klik **Add user**.
4. Pada daftar **Users**, salin **User UID** milik akun `perangkat@medimind.id`. UID ini akan dipakai di Security Rules agar ESP32 boleh menulis status/riwayat ke database.

> **Catatan:** Akun keluarga (untuk login di HP via Email atau Google) **tidak perlu** dibuat manual di sini — keluarga bisa langsung masuk dengan Google atau mendaftar lewat layar **Daftar** di aplikasi Flutter.

### 1.3 Buat Realtime Database (Region Singapore)
1. Di menu kiri, buka **Build → Realtime Database** → klik **Create Database**.
2. **Location**: pilih **Singapore (`asia-southeast1`)** agar latensi ke Indonesia paling rendah.
3. **Security rules**: pilih **Start in locked mode** → klik **Enable**.
4. Setelah database terbuat, catat **Database URL** di bagian atas halaman Data (contoh: `https://medimind-iot-default-rtdb.asia-southeast1.firebasedatabase.app`).

### 1.4 Pasang Security Rules
1. Buka file [`firebase/database.rules.json`](../firebase/database.rules.json) di repo ini.
2. Salin seluruh isinya, lalu ganti **`GANTI_DENGAN_UID_PERANGKAT`** dengan **User UID** milik akun ESP32 dari langkah 1.2 (pastikan tanda kutip tunggal `'...'` tetap ada).
3. Di Firebase Console → **Realtime Database → tab Rules**, hapus isi rules lama, tempel rules yang sudah diisi UID perangkat, lalu klik **Publish**.

Penjelasan singkat rules:
- `users/$uid`: hanya pemilik akun (`auth.uid == $uid`) yang boleh baca/tulis profil, daftar kotak, dan `jadwal` pribadinya; khusus sub-node `users/$uid/riwayat`, akun perangkat ESP32 juga diizinkan membaca dan menulis agar log dosis tersimpan terpisah per akun keluarga (`{YYYY-MM-DD}_{sekat}`) dan status harian otomatis pulih saat ESP32 menyala/flash ulang.
- `devices/$deviceId`: hanya akun perangkat ESP32 dan `owner` kotak yang boleh baca/tulis. Kotak yang belum punya pemilik tidak bisa dibaca akun lain (kode pairing tidak bocor). Klaim hanya diterima jika `owner` masih kosong dan `claimCode` yang dikirim aplikasi sama dengan `pairCode` di database.

### 1.5 Catat Web API Key
1. Klik ikon roda gigi di samping *Project Overview* → **Project settings**.
2. Pada tab **General**, salin **Web API Key** (contoh: `AIzaSy...`). Jika belum muncul, lanjutkan ke Langkah 3 atau klik *Add app* terlebih dahulu lalu kembali ke *Project settings*.

---

## Langkah 2: Setup & Upload Firmware ESP32

Firmware versi aplikasi Flutter + Firebase berada di folder `firmware/MediMind/` (terpisah dari sketch Blynk lama).

### 2.1 Peta Pin Perangkat Keras (Final)
| Komponen | Pin ESP32 | Catatan |
|---|---|---|
| OLED 0,96" SSD1306 I2C (`0x3C`) | SDA `21`, SCL `22` | VCC `3V3`, GND `GND` |
| RTC DS3231 modul HW-084 (`0x68`) | SDA `21`, SCL `22` | Berbagi jalur I2C dengan OLED |
| MC-38 Pagi / Siang / Malam | `32` / `33` / `25` | `INPUT_PULLUP`, kabel kedua ke `GND` |
| LED Pagi / Siang / Malam | `26` / `27` / `14` | Lewat resistor `220 Ω` ke `GND` |
| Buzzer aktif | `13` | `(+)` ke `GPIO 13`, `(-)` ke `GND` |
| Push button | `12` | `INPUT_PULLUP`, tombol ke `GND` saja (**jangan** diberi pull-up eksternal ke `3V3` agar tidak mengganggu boot). Tekan singkat = diamkan buzzer; tahan `3–7 dtk` lalu lepas = unpair kotak; tahan `>= 8 dtk` = reset WiFi |
| Daya | Port USB ESP32 | Adaptor `5V 2A` |

### 2.2 Install Board & Library di Arduino IDE
1. Pastikan paket board **esp32** (*by Espressif Systems*) sudah terpasang di **Boards Manager**, lalu pilih board **Tools → Board → esp32 → ESP32 Dev Module**.
2. Buka **Sketch → Include Library → Manage Libraries...** dan install 5 library berikut:
   - **`FirebaseClient`** (*by Mobizt*, versi **2.1.0 atau lebih baru**)
   - **`WiFiManager`** (*by tzapu*)
   - **`RTClib`** (*by Adafruit*)
   - **`Adafruit SSD1306`** (*by Adafruit*)
   - **`Adafruit GFX Library`** (*by Adafruit*)

### 2.3 Isi Kredensial di `secrets.h`
1. Buka folder `firmware/MediMind/`.
2. Salin file [`secrets.example.h`](../firmware/MediMind/secrets.example.h) dan beri nama **`secrets.h`** di folder yang sama.
3. Isi ke-4 nilainya sesuai data dari Langkah 1:
   ```cpp
   #define FIREBASE_API_KEY       "AIzaSy..."
   #define FIREBASE_DATABASE_URL  "https://medimind-iot-default-rtdb.asia-southeast1.firebasedatabase.app"
   #define FIREBASE_DEVICE_EMAIL    "perangkat@medimind.id"
   #define FIREBASE_DEVICE_PASSWORD "password_perangkat_anda"
   ```
   *(File `secrets.h` otomatis diabaikan oleh [`.gitignore`](../.gitignore) agar tidak ikut ter-commit ke Git.)*

### 2.4 Upload Firmware & Sambungkan WiFi Kotak
1. Buka [`MediMind.ino`](../firmware/MediMind/MediMind.ino) di Arduino IDE.
2. Pilih **Port** COM ESP32, lalu klik **Upload**.
3. Buka **Serial Monitor** dengan baud rate **`115200`**.
4. Saat pertama kali menyala tanpa WiFi tersimpan, ESP32 akan membuka hotspot **`MediMind-Setup`** (tampil juga di OLED):
   - Hubungkan HP/laptop ke WiFi **`MediMind-Setup`**.
   - Jika halaman portal tidak terbuka otomatis, buka browser ke **`192.168.4.1`**.
   - Pilih **Configure WiFi**, pilih WiFi rumah/hotspot Anda (wajib **2.4 GHz**), masukkan password, lalu klik **Save**.
5. Setelah terhubung ke WiFi dan Firebase, catat **ID Kotak** (format `MM-XXXXXX`) dan **Kode Pairing** (6 angka) yang tampil di **layar OLED** maupun **Serial Monitor**.
6. Cek **Firebase Console → Realtime Database**: node `devices/MM-XXXXXX` akan muncul dengan `online: true`, `pairCode`, dan `jadwal` bawaan.

---

## Langkah 3: Menghubungkan Aplikasi Flutter (`app/`) ke Firebase

Aplikasi Flutter saat ini otomatis berjalan dalam **Mode Demo Lokal** jika Firebase belum dihubungkan. Pilih salah satu cara berikut untuk menghubungkannya ke proyek Firebase asli Anda:

### Cara A: Menggunakan FlutterFire CLI (Direkomendasikan — Android & Web)
1. Install Firebase CLI dan FlutterFire CLI (cukup sekali):
   ```powershell
   npm install -g firebase-tools
   dart pub global activate flutterfire_cli
   ```
   *(Pastikan folder `%LOCALAPPDATA%\Pub\Cache\bin` ada di `PATH` jika perintah `flutterfire` belum dikenali.)*
2. Login ke akun Google Firebase Anda:
   ```powershell
   firebase login
   ```
3. Jalankan konfigurasi di folder `app/`:
   ```powershell
   cd C:\Users\mutaq\Documents\medimind\app
   flutterfire configure
   ```
   - Pilih proyek Firebase yang dibuat di Langkah 1 (`medimind-iot`).
   - Pilih platform **`android`** dan **`web`** (gunakan spasi untuk memilih, Enter untuk lanjut).
   - Perintah ini otomatis membuat `app/lib/firebase_options.dart` dan `app/android/app/google-services.json`.
4. Buka [`app/lib/main.dart`](../app/lib/main.dart) dan pastikan `DefaultFirebaseOptions.currentPlatform` dipakai saat `Firebase.initializeApp(...)` serta `googleServerClientId` diisi Web Client ID (`client_type: 3`) dari `google-services.json` agar tombol **Masuk dengan Google** berfungsi di Android.

### Cara B: Setup Manual Khusus Android (Tanpa CLI)
Jika tidak ingin menginstall Node/CLI:
1. Di Firebase Console → **Project settings → Your apps**, klik ikon **Android**.
2. Isi **Android package name** tepat sama dengan `applicationId` di [`build.gradle.kts`](../app/android/app/build.gradle.kts):
   ```text
   com.medimind.medimind
   ```
3. Daftarkan **SHA-1** dan **SHA-256** keystore debug/release (`keytool -list -v`) pada aplikasi Android di Firebase Console agar login Google tidak ditolak.
4. Unduh file **`google-services.json`**, lalu simpan ke `app/android/app/google-services.json`.
5. Pastikan plugin Google Services terpasang di [`settings.gradle.kts`](../app/android/settings.gradle.kts) (`id("com.google.gms.google-services") ... apply false`) dan [`build.gradle.kts`](../app/android/app/build.gradle.kts) (`id("com.google.gms.google-services")`).

---

## Langkah 4: Menjalankan Aplikasi & Uji End-to-End (Siap Demo)

### 4.1 Menjalankan Aplikasi di HP Android / Emulator
1. Sambungkan HP Android dengan **USB Debugging** aktif (atau nyalakan Emulator Android dari Android Studio).
2. Pastikan perangkat terdeteksi:
   ```powershell
   flutter devices
   ```
3. Jalankan aplikasi dari folder `app/`:
   ```powershell
   cd C:\Users\mutaq\Documents\medimind\app
   flutter run
   ```
4. Untuk membuat file installer `.apk` (dibagikan saat demo):
   ```powershell
   flutter build apk --release
   ```
   Hasil APK berada di `app\build\app\outputs\flutter-apk\app-release.apk`.

### 4.2 Checklist Uji Coba End-to-End
1. **Daftar / Login**: buka aplikasi → masuk dengan **Google** atau daftar/login via **Email & Kata Sandi** → pastikan masuk ke layar **Tambah Kotak** (dan badge *Demo* sudah hilang).
2. **Pairing Kotak**: ketik **ID Kotak** (`MM-XXXXXX`) dan **Kode Pairing 6 angka** yang tampil di OLED ESP32 → tekan **Hubungkan kotak**. Pastikan:
   - Aplikasi langsung masuk ke layar **Hari ini** dan status kotak tampil **Online**.
   - Layar OLED ESP32 otomatis berganti dari layar pairing ke tampilan jam + status 3 sekat (`PAGI`, `SIANG`, `MALAM`).
3. **Ubah Jadwal Realtime**: buka tab **Jadwal** → ubah jam salah satu sekat ke 1–2 menit **setelah** jam sekarang → tekan **Simpan jadwal**. Pastikan di Serial Monitor & OLED ESP32 jam jadwal langsung berubah.
   - Coba juga jam yang **sudah lewat** (mis. 10 menit lalu): sekat itu berlabel **Mulai besok**, tidak berbunyi hari ini, dan catatan hari ini tetap ada di **Riwayat**.
4. **Uji Alarm, Tombol Diamkan buzzer (2 Arah), & Sensor MC-38**:
   - Tunggu jam jadwal tiba → status di layar Hari ini berubah menjadi **`Waktunya minum`**, notifikasi muncul di HP, LED sekat berkedip, buzzer berbunyi `bip bip bip bip` selama jendela 30 menit, dan tombol mint **Diamkan buzzer** di layar Hari ini menjadi aktif.
   - Tekan tombol **Diamkan buzzer** di layar Hari ini (atau tekan singkat **push button GPIO 12**) → buzzer diam, tombol di HP berubah menjadi **Buzzer sudah diam**, dan LED tetap berkedip.
   - Buka tutup sekat (jauhkan magnet dari sensor **MC-38**) → status berubah ke **`Tepat waktu`** (≤ 10 menit) atau **`Terlambat`** (10–30 menit), dan entri baru muncul di tab **Riwayat** (tersimpan di `users/{uid}/riwayat/{YYYY-MM-DD}_{sekat}`).
5. **Uji Statistik Kepatuhan & Pengalih Tema**:
   - Buka tab **Statistik** → pastikan angka kepatuhan, tepat waktu, grafik batang per sekat, dan streak terhitung dari data `riwayat` akun tersebut (maks 3 dosis/hari).
   - Pilih `Sistem / Terang / Gelap` di **Setelan → Tampilan** (ikon bulan/matahari cepat ada di layar Login dan Tambah Kotak).
6. **Uji Mode Offline, Deteksi Offline Otomatis, & Unpair**:
   - Matikan hotspot/WiFi router → ESP32 menampilkan `offline` di OLED, status harian tetap tersimpan di flash (`s0`–`s2`), alarm jam berikutnya tetap berbunyi normal, dan jika dosis diminum saat offline, riwayat disimpan di antrean flash 3 slot (`rqP0..2`) lalu otomatis terkirim ke Firebase begitu WiFi kembali menyala. Di HP, badge kotak otomatis berubah ke **Offline** setelah `> 90 detik` tanpa detak jantung `lastSeen`.
   - Untuk melepas pairing: pilih **Setelan → Lepas pairing kotak** di HP, atau tahan **push button GPIO 12 selama 3–7 detik** hingga OLED menulis `LEPAS SEKARANG -> UNPAIR KOTAK` lalu lepas (seluruh LED & buzzer langsung mati total di layar `PAIRING KOTAK`, dan aplikasi di HP otomatis kembali ke layar Tambah Kotak).

---

## Langkah 5: Troubleshooting Masalah Umum

| Gejala | Penyebab Umum | Solusi |
|---|---|---|
| Aplikasi masih menampilkan banner **"Mode Demo Lokal"** | `google-services.json` belum ada atau `DefaultFirebaseOptions.currentPlatform` belum dipanggil | Ulangi Langkah 3, lalu jalankan `flutter clean` dan `flutter run`. |
| Serial Monitor / aplikasi muncul **`PERMISSION_DENIED`** | Security Rules belum dipublish atau UID akun ESP32 salah | Pastikan UID di [`database.rules.json`](../firebase/database.rules.json) sama persis dengan UID di **Authentication → Users** dan klik **Publish**. |
| Aplikasi tidak bisa baca/tulis RTDB walau sudah login | Realtime Database dibuat *setelah* `flutterfire configure` sehingga `databaseURL` kosong | Pastikan `databaseURL` di `firebase_options.dart` (atau `google-services.json` → `firebase_url`) terisi lengkap. |
| OLED gelap atau Serial Monitor: `OLED tidak terdeteksi` | Kabel SDA/SCL terbalik atau bukan ke GPIO 21/22 | Cek `SDA -> GPIO 21`, `SCL -> GPIO 22`, `VCC -> 3V3`, `GND -> GND`. |
| Sensor MC-38 selalu terbaca terbuka atau tertutup terus (terbalik) | Tipe modul reed switch berbeda (NO vs NC) | Di [`MediMind.ino`](../firmware/MediMind/MediMind.ino) fungsi `cekSemua()`, ubah `== HIGH` menjadi `== LOW` jika tipe sensor Anda NO. |
| ESP32 gagal boot/upload saat tombol terhubung | Pin `GPIO 12` tertarik ke `HIGH` saat booting | Pastikan push button hanya menghubungkan `GPIO 12` ke `GND` (tanpa resistor pull-up ke `3V3`) dan jangan ditekan saat menyalakan/upload. |
| Alat masih ter-pair setelah aplikasi di HP dihapus | Data `owner` masih tersimpan di Firebase RTDB | Login kembali lalu **Setelan → Lepas pairing kotak**, atau tahan **push button (GPIO 12) selama 3–7 detik** hingga OLED menulis `LEPAS SEKARANG -> UNPAIR KOTAK` lalu lepas. |
| Ingin mengganti jaringan WiFi yang tersimpan di ESP32 | Kredensial WiFi lama tersimpan di flash | Tekan dan **tahan push button (GPIO 12) selama ≥ 8 detik** sampai OLED menulis `Reset WiFi...`, lalu sambung ulang ke hotspot `MediMind-Setup`. |
