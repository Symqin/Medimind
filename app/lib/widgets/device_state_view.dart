import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import 'mm_widgets.dart';

/// Tampilan pengganti saat data kotak belum siap: memuat, gagal, atau tidak ditemukan.
/// Mengembalikan `null` bila data kotak sudah siap (layar menampilkan isi biasa).
Widget? tampilanKotakBelumSiap(BuildContext context, AppController controller) {
  switch (controller.statusMuat) {
    case StatusMuatKotak.siap:
      return controller.device == null ? const _Memuat() : null;
    case StatusMuatKotak.memuat:
    case StatusMuatKotak.tidakAda:
      return const _Memuat();
    case StatusMuatKotak.gagal:
      return _Masalah(
        icon: Icons.cloud_off_rounded,
        judul: 'Data kotak belum bisa dimuat',
        pesan: controller.errorMessage ??
            'Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi.',
        controller: controller,
      );
    case StatusMuatKotak.tidakDitemukan:
      return _Masalah(
        icon: Icons.search_off_rounded,
        judul: 'Kotak tidak ditemukan',
        pesan:
            'Data kotak ${controller.user?.primaryDeviceId ?? ''} tidak ada di server. Pastikan kotak menyala dan terhubung ke WiFi, atau hubungkan ulang kotak.',
        controller: controller,
        bolehLepas: true,
      );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 14),
          Text('Memuat data kotak…', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _Masalah extends StatelessWidget {
  const _Masalah({
    required this.icon,
    required this.judul,
    required this.pesan,
    required this.controller,
    this.bolehLepas = false,
  });

  final IconData icon;
  final String judul;
  final String pesan;
  final AppController controller;
  final bool bolehLepas;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final busy = controller.isBusy;
    return MMCard(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icon, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: 14),
          Text(
            judul,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: busy ? null : controller.muatUlangKotak,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
          if (bolehLepas) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: busy ? null : controller.unpairCurrentDevice,
              child: const Text('Lepas dan hubungkan ulang'),
            ),
          ],
        ],
      ),
    );
  }
}
