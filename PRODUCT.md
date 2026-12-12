# MediMind — Product Context

## Ringkasan Produk
MediMind adalah aplikasi pendamping untuk kotak obat pintar 3 sekat (Pagi, Siang, Malam) berbasis ESP32 dan Firebase. Aplikasi ini ditujukan bagi anggota keluarga dan pendamping pasien di Indonesia agar dapat memantau keteraturan minum obat secara real-time, mengatur jadwal harian, meninjau riwayat pengambilan obat, dan mengendalikan buzzer alarm dari jarak jauh bila diperlukan.

## Pengguna & Konteks Penggunaan
- **Pengguna utama**: anggota keluarga / pendamping pasien yang memeriksa kepatuhan minum obat dari ponsel Android (atau Web) di rumah maupun saat bepergian.
- **Suasana penggunaan**: kondisi sehari-hari di pencahayaan terang maupun malam hari, sering kali saat terburu-buru atau saat menerima notifikasi pengingat obat yang membutuhkan keterbacaan instan tanpa kebingungan visual.
- **Bahasa produk**: seluruh teks UI, pesan kesalahan, dan dokumentasi memakai **Bahasa Indonesia** yang jelas, hangat, dan langsung menyebut aksi.

## Tugas Inti Pengguna (Mode: Operate)
1. **Masuk & Pasangkan Kotak**: login via Email/Kata Sandi atau akun Google, lalu menautkan kotak lewat ID (`MM-XXXXXX`) dan kode pairing 6 angka di layar OLED kotak.
2. **Pantau Status Sekat Real-time**: melihat status koneksi kotak (`Online`/`Offline`), waktu sinkronisasi terakhir, kapan sekat terakhir dibuka, serta status tiap sekat (`Menunggu`, `Waktunya minum`, `Tepat waktu`, `Terlambat`, `Terlewat`).
3. **Diamkan Buzzer Jarak Jauh**: membisukan bunyi buzzer di kotak saat sedang `Waktunya minum`, tanpa memanipulasi status kepatuhan (LED tetap berkedip hingga tutup sekat dibuka secara fisik).
4. **Atur Jadwal Minum**: mengubah jam jadwal Pagi, Siang, dan Malam (format 24 jam WIB) yang langsung disinkronkan ke ESP32.
5. **Tinjau Riwayat & Statistik Kepatuhan**: memeriksa log harian per sekat serta ringkasan kepatuhan mingguan/bulanan (persentase kepatuhan, ketepatan waktu, rata-rata keterlambatan, streak tanpa terlewat, dan grafik per sekat — deterministik, bukan AI).

## Batasan Teknis & Desain
- **Platform**: Flutter Material 3 untuk Android (`minSdk 24`, `compileSdk 36`) dan Web.
- **Backend**: Firebase Authentication + Realtime Database paket Spark (gratis, tanpa Cloud Functions).
- **Lokalitas**: Mendukung tema Terang (*Light*) dan Gelap (*Dark*) sebagai warga kelas satu, target sentuh minimal `48×48 dp`, angka tabular (`tabularFigures`) untuk jam dan persentase, serta fallback Mode Demo Lokal jika Firebase belum tersedia.
