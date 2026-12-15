---
name: MediMind
description: Putih klinis kehijauan, kartu putih lembut, satu warna aksi mint segar. Sistem desain Material 3 untuk aplikasi pemantau kotak obat keluarga.
colors:
  primary-light: "#0B7F5E"
  primary-dark: "#5FD3A8"
  primary-container-light: "#D8F2E8"
  primary-container-dark: "#0E3D2E"
  ground-light: "#F4FAF7"
  ground-dark: "#0B1613"
  card-light: "#FFFFFF"
  card-dark: "#12221D"
  sunken-light: "#E8F3EE"
  sunken-dark: "#1A2E27"
  hairline-light: "#DDEBE4"
  hairline-dark: "#22382F"
  ink-light: "#10261F"
  ink-dark: "#E6F2EC"
  ink-muted-light: "#4A6359"
  ink-muted-dark: "#9DB8AC"
  outline-light: "#BFD5CA"
  status-wait: "#4D6158"
  status-alarm: "#EA580C"
  status-ontime: "#3B8A2E"
  status-late: "#D4A017"
  status-missed: "#C8323A"
typography:
  display:
    fontFamily: "Figtree, Roboto, sans-serif"
    fontSize: "2.375rem"
    fontWeight: 700
    lineHeight: 1.08
    letterSpacing: "-0.026em"
  headline:
    fontFamily: "Figtree, Roboto, sans-serif"
    fontSize: "1.625rem"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.015em"
  title:
    fontFamily: "Figtree, Roboto, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: "0em"
  body:
    fontFamily: "Figtree, Roboto, sans-serif"
    fontSize: "0.9375rem"
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: "0em"
  label:
    fontFamily: "Figtree, Roboto, sans-serif"
    fontSize: "0.8125rem"
    fontWeight: 600
    lineHeight: 1.2
    letterSpacing: "0em"
rounded:
  tile: "14px"
  control: "16px"
  card: "24px"
  dialog: "28px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "20px"
  xl: "28px"
components:
  button-primary:
    backgroundColor: "{colors.primary-light}"
    textColor: "#FFFFFF"
    rounded: "{rounded.control}"
    height: "52px"
    padding: "14px 22px"
  button-outlined:
    backgroundColor: "transparent"
    textColor: "{colors.ink-light}"
    rounded: "{rounded.control}"
    height: "52px"
    padding: "14px 22px"
  card:
    backgroundColor: "{colors.card-light}"
    rounded: "{rounded.card}"
    padding: "20px"
  status-badge:
    rounded: "{rounded.pill}"
    padding: "6px 10px"
  input:
    backgroundColor: "{colors.card-light}"
    rounded: "{rounded.control}"
    padding: "18px 16px"
  sekat-tile:
    backgroundColor: "{colors.sunken-light}"
    rounded: "{rounded.tile}"
    size: "44px"
  nav-bar:
    backgroundColor: "{colors.card-light}"
    height: "76px"
---

# Design System: MediMind

## Overview
**Creative North Star: "Satu Kalimat Hari Ini"**

Keluarga membuka MediMind untuk satu pertanyaan: obat hari ini sudah diminum atau belum. Layar **Hari ini** menjawabnya dalam satu kalimat besar ("Waktunya minum obat Siang", "2 dari 3 dosis sudah diminum") di atas dasar putih klinis kehijauan dengan kartu putih bersudut lembut. Semua yang lain (jadwal, riwayat, statistik) memakai kosakata yang sama: kartu, ubin ikon sekat, label status berbentuk kapsul, dan jam bertabular.

Tampilan ini sengaja meninggalkan template dashboard kesehatan berwarna toska dengan kartu hero dan badge berwarna di mana-mana. Warnanya hemat: netral sejuk kehijauan untuk permukaan, satu warna aksi mint segar, dan warna status hanya di tempat status ditampilkan. Paletnya mengikuti bahasa visual klinis: putih bersih, mint segar untuk aksi, hijau daun untuk hasil baik, dan oranye untuk alarm.

**Key Characteristics:**
- Dasar putih klinis `#F4FAF7` dan kartu putih radius 24 dengan bayangan halus. Di mode gelap: hijau malam `#0B1613`, kartu `#12221D` bergaris tipis tanpa bayangan.
- Satu warna aksi mint `#0B7F5E` (gelap `#5FD3A8`) untuk tombol utama dan tab aktif. `Waktunya minum` memakai oranye alarm `#EA580C`.
- Satu keluarga huruf, **Figtree** (400–800), dengan `tabularFigures` di semua jam, tanggal, dan persentase.
- **Garis hari**: satu garis 00:00–24:00 dengan jendela minum ±30 menit, penanda status di jam jadwal tiap sekat, dan garis "sekarang".

## Colors
Strategi **Restrained**: netral sejuk kehijauan dan satu aksen mint. Warna status melakukan pekerjaan nyata, bukan hiasan.

### Primary & Neutral
- **Mint segar** (`#0B7F5E` terang / `#5FD3A8` gelap): hanya untuk hal yang bisa ditekan (tombol utama, indikator tab aktif, kursor input). Teks putih di atas mint 5.0:1.
- **Putih klinis kehijauan** (`#F4FAF7`): dasar layar dan app bar.
- **Kartu** (`#FFFFFF` / `#12221D`): satu-satunya lapisan konten.
- **Cekung** (`#E8F3EE` / `#1A2E27`): ubin ikon sekat, kotak jam di Jadwal, jalur garis hari dan batang grafik.
- **Tinta** (`#10261F`) dan **tinta lembut** (`#4A6359`): teks utama dan keterangan.

### Status
| Status | Warna penuh (titik, grafik) | Teks pada latar lembut |
|---|---|---|
| `Menunggu` | `#AEC3B9` (penanda berongga) | `#4D6158` pada `#ECF3EF` |
| `Waktunya minum` | `#EA580C` | `#B4410B` pada `#FDE8DA` |
| `Tepat waktu` | `#3B8A2E` | `#2B6B22` pada `#E4F2DD` |
| `Terlambat` | `#D4A017` | `#7D5A00` pada `#FBF1CF` |
| `Terlewat` | `#C8323A` | `#A8232C` pada `#FBE3E4` |

### Named Rules
**The One Action Color Rule.** Mint berarti "bisa ditekan". Warna ini hanya untuk kontrol: tombol utama, tab aktif, kursor. `Waktunya minum` sengaja memakai oranye alarm, bukan mint, agar tidak tertukar dengan hijau `Tepat waktu`. Jangan pakai mint untuk hiasan, judul, atau ikon pasif.

**The Unambiguous Status Rule.** Warna status hanya muncul pada label status, titik garis hari, titik riwayat, grafik statistik, dan kotak peringatan. Status selalu disertai teks dan ikon, tidak pernah hanya warna.

## Typography
**Font:** Figtree (OFL, dibundel di `app/assets/fonts/`, bobot 400/500/600/700/800), fallback Roboto.

- **Display** (38/700, -1.0): angka kepatuhan di Statistik.
- **Headline** (26/700): kalimat status di kartu Hari ini dan judul halaman yang digulir.
- **Title** (17–20/600–700): nama sekat, jam jadwal, judul bagian.
- **Body** (15–16/400): penjelasan dan isi.
- **Label** (12–13/600): label status, chip, navigasi.

Jam selalu `HH:MM` 24 jam dengan `tabularFigures`.

## Layout
- **Compact (< 600 dp):** `NavigationBar` 5 tujuan: `Hari ini`, `Jadwal`, `Riwayat`, `Statistik`, `Setelan`.
- **Expanded (≥ 600 dp):** `NavigationRail` di kiri, konten maksimal 720 dp di tengah.
- Halaman tab selain Hari ini memakai `SliverAppBar.large` (judul besar yang mengecil saat digulir).
- Gutter samping 16 dp, padding kartu 20 dp, jarak antarkartu 12 dp. Judul bagian punya ruang 28 dp di atas dan 10 dp di bawah.
- Pengubah tema ada di Setelan (`Sistem`/`Terang`/`Gelap`), plus tombol cepat di Login dan Tambah Kotak.

## Elevation & Depth
Satu lapisan saja: kartu di atas dasar. Bayangan terang `0 2px 14px rgba(16,38,31,0.08)`. Di mode gelap tanpa bayangan; kartu dibedakan oleh warna dan garis tipis `#22382F`. Tidak ada kartu bersarang. Di dalam kartu, pemisah memakai garis rambut 1 px.

## Shapes
- Kartu: 24 px. Dialog dan time picker: 28 px.
- Tombol dan input: 16 px, tinggi tombol 52 dp; semua target sentuh minimal 48×48 dp.
- Ubin ikon sekat: 14 px.
- Label status, chip, segmented button: kapsul.

## Components
- **Kartu Hari ini:** pil `Online/Offline · MM-XXXXXX` dan waktu sinkron, kalimat status besar (oranye saat alarm, kartu bertepi oranye), keterangan langkah berikutnya, kotak peringatan bila ada `Terlewat`, garis hari, baris "Terakhir dibuka", lalu tombol mint `Diamkan buzzer`. Tombol ini selalu ada dan nonaktif bila tidak ada alarm.
- **Garis hari (`DayRail`):** jalur 00–24, jendela minum ±30 menit diwarnai status, penanda bulat di jam jadwal (penuh = sudah ada hasil, berongga = menunggu), garis "sekarang".
- **Baris dosis:** ubin ikon sekat, nama sekat + keterangan (mis. "Dibuka 07:04 · 4 menit setelah jadwal"), jam besar dan label status di kanan. Sekat yang jamnya diatur ke jam yang sudah lewat dari jam sekarang (kotak online, status masih `Menunggu`) diberi label netral `Mulai besok` dan tidak ikut dihitung di kalimat "x dari y dosis".
- **Label status (`StatusBadge`):** kapsul berlatar lembut dengan ikon + teks status persis.
- **Kartu riwayat harian:** tanggal ("Hari ini" untuk hari ini), "x dari y tercatat diminum", tiga titik hasil berurutan Pagi/Siang/Malam, lalu baris entri.
- **Logo (`MediMindMark`):** kotak tiga sekat putih dengan satu tablet di tiap sekat, di atas ubin mint.
- **Gambaran OLED (Tambah Kotak):** panel hitam yang meniru layar kotak (`PAIRING KOTAK`, `ID  : …`, `KODE: …`).

## Do's and Don'ts
### Do:
- **Do** ambil warna dari `Theme.of(context).colorScheme` dan `context.mm` (`MediMindColors`) agar Terang dan Gelap sinkron.
- **Do** bungkus konten dalam `MMCard` dan pakai `SectionTitle` untuk judul bagian.
- **Do** gunakan `tabularFigures` pada jam, tanggal, dan persentase.
- **Do** tulis teks UI dalam Bahasa Indonesia kalimat biasa ("Diamkan buzzer", bukan "Diamkan Buzzer").

### Don't:
- **Don't** pakai mint di luar kontrol yang bisa ditekan.
- **Don't** membuat kartu bersarang, border satu sisi, atau gradien sebagai hiasan.
- **Don't** membedakan status hanya dengan warna.
- **Don't** menyebut statistik sebagai AI atau prediksi.
