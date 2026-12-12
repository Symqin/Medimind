---
name: MediMind
description: Apotek Hangat & Malam Tenang — sistem desain Material 3 dengan Warm Linen, Deep Botanical Pine, dan tipografi Plus Jakarta Sans
colors:
  primary-light: "#0D5C54"
  primary-dark: "#52D1B8"
  primary-container-light: "#D7ECE6"
  secondary-warm: "#B85D2B"
  surface-linen: "#F6F4EF"
  surface-ivory: "#FFFDF9"
  surface-sand: "#EFECE4"
  surface-obsidian: "#0D1311"
  surface-pine: "#151E1B"
  on-surface-light: "#1A201E"
  on-surface-dark: "#EEF2F0"
  status-wait: "#4B5550"
  status-alarm: "#B45309"
  status-ontime: "#0D5C54"
  status-late: "#B85D2B"
  status-missed: "#B91C1C"
typography:
  display:
    fontFamily: "PlusJakartaSans, Roboto, sans-serif"
    fontSize: "2rem"
    fontWeight: 700
    lineHeight: 1.15
    letterSpacing: "-0.02em"
  headline:
    fontFamily: "PlusJakartaSans, Roboto, sans-serif"
    fontSize: "1.375rem"
    fontWeight: 700
    lineHeight: 1.25
    letterSpacing: "-0.01em"
  title:
    fontFamily: "PlusJakartaSans, Roboto, sans-serif"
    fontSize: "1rem"
    fontWeight: 600
    lineHeight: 1.35
    letterSpacing: "0em"
  body:
    fontFamily: "PlusJakartaSans, Roboto, sans-serif"
    fontSize: "0.875rem"
    fontWeight: 400
    lineHeight: 1.45
    letterSpacing: "0em"
  label:
    fontFamily: "PlusJakartaSans, Roboto, sans-serif"
    fontSize: "0.75rem"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "0.01em"
rounded:
  sm: "11px"
  md: "14px"
  lg: "16px"
  xl: "20px"
  pill: "999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "16px"
  lg: "24px"
components:
  button-primary:
    backgroundColor: "{colors.primary-light}"
    textColor: "#FFFFFF"
    rounded: "{rounded.md}"
    height: "48px"
    padding: "12px 20px"
  hero-summary-card:
    backgroundColor: "{colors.primary-light}"
    textColor: "{colors.surface-ivory}"
    rounded: "{rounded.xl}"
    padding: "18px"
  status-badge:
    rounded: "{rounded.pill}"
    padding: "6px 10px"
---

# Design System: MediMind

## Overview
**Creative North Star: "Apotek Hangat & Malam Tenang"**

MediMind menghindari kesan kaku warna abu-abu standar dengan menghadirkan dua palet berkarakter: **Warm Linen & Botanical Pine** untuk mode terang (seperti kartu resep di atas kertas linen hangat) dan **Deep Obsidian Pine** untuk mode gelap (nyaman dilihat saat malam hari atau di ruang redup). Pengguna dapat mengubah tema kapan saja melalui tombol cepat di AppBar/Login maupun pemilih 3-mode (**Sistem / Terang / Gelap**) di Pengaturan yang tersimpan persisten lewat `shared_preferences`.

**Key Characteristics:**
- Tipografi terpaket **Plus Jakarta Sans** (`400`, `500`, `600`, `700`) dipadukan dengan `FontFeature.tabularFigures()` untuk seluruh jam (`HH:MM`), persentase, dan selisih menit.
- Dashboard dibuka dengan **Hero Summary Card** berwarna Deep Botanical Pine (`#0D5C54`) / Deep Pine (`#142E29`) dan daftar timeline jadwal harian dengan jam di sisi kiri.
- Dukungan eksplisit pergantian tema (`ThemeController`: Sistem, Terang, Gelap) serta kontras ≥ 4.5:1 di kedua mode.

## Colors
Palet terpisah menjadi permukaan netral hangat (Linen / Ivory di Terang; Obsidian / Pine di Gelap) dan warna status klinis di dalam `MediMindColors`.

### Primary & Neutral
- **Botanical Pine** (`#0D5C54` terang / `#52D1B8` gelap): Warna aksi utama, ringkasan kepatuhan, dan Hero Card.
- **Warm Linen & Crisp Ivory** (`#F6F4EF` latar, `#FFFDF9` kartu, `#EFECE4` input): Permukaan hangat bebas rasa "template default".
- **Obsidian Pine** (`#0D1311` latar, `#151E1B` kartu, `#1C2824` input): Mode gelap bernuansa hijau-pinus yang lembut di mata.
- **Warm Terracotta** (`#B85D2B` terang / `#E59B6B` gelap): Aksen sekunder untuk status terlambat.

### Named Rules
**The Unambiguous Status Rule.** Warna status (`Waktunya minum`, `Tepat waktu`, `Terlambat`, `Terlewat`) hanya dipakai pada komponen status, badge, dan banner peringatan.

## Typography
**Display / Body / Label Fonts:** `PlusJakartaSans` (dibundel di `assets/fonts/`), dengan fallback sistem Android Roboto.

## Layout
- **Compact (`< 600 dp`)**: `NavigationBar` dengan 5 tab (`Beranda`, `Jadwal`, `Riwayat`, `Statistik`, `Setelan`).
- **Expanded (`>= 600 dp`)**: `NavigationRail` di sisi kiri layar lebar.
- **Akses Tema**: Tombol toggle cepat (`Icons.dark_mode_rounded` / `Icons.light_mode_rounded`) di AppBar Dashboard, Tambah Kotak, dan pojok kanan atas Login; ditambah `SegmentedButton<ThemeMode>` (`Sistem` / `Terang` / `Gelap`) di Pengaturan.

## Elevation & Depth
Datar menggunakan perbedaan nada permukaan (*tonal layering*) dan border hangat tipis (`#E4DFD4` terang / `#263530` gelap) tanpa bayangan jatuh tebal.

## Shapes
- Hero Summary Card: `20px` radius.
- Kartu & Banner: `16px` radius.
- Tombol & Input: `14px` / `12px` radius dengan target sentuh minimal `48×48 dp`.
- Pill Status & Chip: `999px` radius.

## Components
- **Hero Summary Card**: Menampilkan ID kotak, pill `Online`/`Offline`, ringkasan kondisi hari ini, dan strip `Terakhir dibuka` + `Sinkron`.
- **Timeline Schedule List**: Jam `HH:MM WIB` di sisi kiri, ikon sekat di tengah, dan `StatusBadge` di sisi kanan.
- **Theme Switcher**: Tombol 1-ketuk di header + `SegmentedButton<ThemeMode>` persisten di Pengaturan.

## Do's and Don'ts
### Do:
- **Do** gunakan warna dari `Theme.of(context).colorScheme` dan `MediMindColors` agar mode Terang & Gelap tetap sinkron.
- **Do** gunakan `tabularFigures` pada angka jam, tanggal, dan persentase.

### Don't:
- **Don't** kembali memakai warna abu-abu standar `#F8FAFC` / `Colors.white` atau kartu bersarang (*nested cards*).
- **Don't** memakai border satu sisi sebagai hiasan pada kotak peringatan atau dokumen.
