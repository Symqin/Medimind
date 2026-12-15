# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
- **Pengguna utama**: anggota keluarga atau pendamping pasien yang memantau kepatuhan minum obat dari ponsel Android, di rumah maupun saat bepergian.
- Pasien **tidak** memakai aplikasi; pasien cukup memakai kotak obat fisik (LED, buzzer, dan OLED di kotak).
- Situasi: pengecekan singkat di sela kegiatan, sering kali karena menerima notifikasi `Waktunya minum` atau `Terlewat`, di cahaya terang maupun malam hari. Informasi harus terbaca dalam sekilas.

## Product Purpose
MediMind adalah aplikasi pendamping untuk kotak obat pintar 3 sekat (Pagi, Siang, Malam) berbasis ESP32. Kotak membunyikan alarm saat jam minum, mendeteksi kapan tutup sekat dibuka, lalu mengirim status dan riwayat lewat Firebase. Aplikasi memungkinkan keluarga:
1. Masuk (email + kata sandi atau Google) dan memasangkan kotak lewat ID `MM-XXXXXX` dan kode pairing 6 angka dari layar OLED.
2. Memantau status 3 sekat secara real-time, status kotak `Online`/`Offline`, dan kapan terakhir dibuka.
3. Mendiamkan buzzer dari jarak jauh saat `Waktunya minum` (tidak mengubah status kepatuhan; LED tetap berkedip sampai sekat dibuka).
4. Mengatur jam jadwal Pagi, Siang, dan Malam (24 jam, WIB) yang langsung tersinkron ke kotak.
5. Meninjau riwayat harian dan statistik kepatuhan mingguan/bulanan.

Keberhasilan: keluarga langsung tahu apakah obat sudah diminum hari ini, dan aplikasi tampil rapi serta meyakinkan saat demo penilaian mata kuliah Sistem Benam (UIN Syarif Hidayatullah Jakarta), sekaligus nyaman dipakai sehari-hari.

## Positioning
Status kepatuhan berasal dari **tutup sekat yang benar-benar dibuka** (sensor magnet MC-38), bukan dari centang manual di aplikasi. Seluruh logika alarm berjalan di kotak (offline-first dengan RTC), sehingga kotak tetap bekerja walau WiFi mati; aplikasi hanya memantau dan mengatur.

## Operating Context
- Kotak fisik di rumah pasien; aplikasi di HP keluarga yang bisa berada di tempat lain.
- Notifikasi lokal hanya muncul selama aplikasi berjalan (termasuk di latar belakang); tidak ada push saat aplikasi ditutup.
- Digunakan untuk demo kelas: presentasi langsung dengan kotak dan HP.

## Capabilities and Constraints
- Flutter Material 3, Android (`minSdk 24`, `compileSdk 36`). Versi Web hanya cadangan/demo, bukan target desain.
- Firebase Authentication + Realtime Database paket Spark (gratis, tanpa Cloud Functions).
- 7 layar: Login/Daftar, Tambah Kotak, Hari ini (dashboard), Jadwal, Riwayat, Statistik Kepatuhan, Setelan.
- Teks status harus persis: `Menunggu`, `Waktunya minum`, `Tepat waktu`, `Terlambat`, `Terlewat` (sama dengan firmware).
- Statistik kepatuhan dihitung deterministik dari riwayat dan **bukan AI**; jangan disebut atau ditampilkan sebagai AI.
- Mode Demo Lokal tersedia jika Firebase belum terhubung.
- Di luar cakupan: notifikasi saat aplikasi ditutup, pairing QR, berbagi akses ke anggota keluarga lain, OTA.

## Brand Commitments
- Nama: **MediMind**. Logo: `app/assets/icon/medimind_logo.png`.
- Seluruh teks UI dan pesan kesalahan dalam **Bahasa Indonesia** yang jelas, hangat, dan langsung menyebut aksi.
- Font yang sudah dibundel: Figtree (`app/assets/fonts/`, OFL).
- Tombol "Masuk dengan Google" memakai logo resmi Google (`app/assets/icon/google_logo.png`).

## Evidence on Hand
- Data nyata berasal dari kotak dan Firebase (status, riwayat). Tidak ada testimoni, data uji klinis, atau klaim medis; jangan dibuat-buat.
- Dokumentasi proyek: `README.md`, `docs/PANDUAN_SETUP.md`, `docs/Dokumentasi_MediMind.pdf`.

## Product Principles
1. Status hari ini terbaca dalam sekilas: apakah obat sudah diminum, dan apa yang perlu dilakukan sekarang.
2. Kotak adalah sumber kebenaran; aplikasi tidak pernah memalsukan atau mengubah status kepatuhan.
3. Bahasa Indonesia yang tenang dan jelas, tanpa istilah teknis yang tidak perlu bagi keluarga.
4. Sederhana dan bisa didemokan: utamakan alur yang jelas daripada fitur tambahan.

## Accessibility & Inclusion
- Tema Terang dan Gelap sama-sama didukung penuh.
- Target sentuh minimal `48×48 dp`.
- Angka jam, tanggal, dan persentase memakai angka tabular.
- Status tidak boleh dibedakan hanya dengan warna; selalu disertai teks status.
