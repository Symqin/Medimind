import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import 'pairing_screen.dart';

/// Layar 7: Pengaturan (tampilan tema, profil keluarga, lepas pairing kotak, keluar akun).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final AppController controller;
  final ThemeController themeController;

  Future<void> _konfirmasiLepasPairing(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lepas Pairing Kotak?'),
        content: const Text(
          'Kotak obat ini akan dilepas dari akun Anda dan perlu dipasangkan ulang dengan kode pairing jika ingin dihubungkan kembali. Jadwal dan riwayat Anda tetap tersimpan di akun ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Lepas Pairing'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await controller.unpairCurrentDevice();
    }
  }

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda harus masuk kembali menggunakan Email atau akun Google untuk memantau kotak obat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await controller.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = controller.user;
    final device = controller.device;
    final busy = controller.isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Tampilan Aplikasi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tema Warna',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih tampilan terang (Warm Linen), gelap (Obsidian Pine), atau ikuti pengaturan sistem HP.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 18),
                        label: Text('Sistem'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                        label: Text('Terang'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                        label: Text('Gelap'),
                      ),
                    ],
                    selected: {themeController.mode},
                    onSelectionChanged: (modes) {
                      themeController.setMode(modes.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Profil Keluarga',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  color: colors.onPrimaryContainer,
                ),
              ),
              title: Text(
                user?.nama ?? '-',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(user?.email ?? '-'),
              trailing: Chip(
                label: Text(controller.isDemoMode ? 'Mode Demo' : 'Firebase'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Perangkat Kotak Obat',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.medical_services_outlined),
                  title: const Text('Kotak Terpasang'),
                  subtitle: Text(
                    device == null
                        ? 'Tidak ada kotak'
                        : '${device.id} (${device.online ? "Online" : "Offline"})',
                    style: const TextStyle(fontFeatures: tabularFigures),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.add_link_rounded),
                  title: const Text('Tambah / Ganti Kotak'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: busy
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PairingScreen(
                                controller: controller,
                                themeController: themeController,
                                allowBack: true,
                              ),
                            ),
                          );
                        },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.link_off_rounded,
                    color: colors.error,
                  ),
                  title: Text(
                    'Lepas Pairing Kotak',
                    style: TextStyle(color: colors.error),
                  ),
                  onTap: (busy || device == null)
                      ? null
                      : () => _konfirmasiLepasPairing(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Sesi Akun',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(Icons.logout_rounded, color: colors.error),
              title: Text(
                'Keluar',
                style: TextStyle(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: busy ? null : () => _konfirmasiKeluar(context),
            ),
          ),
        ],
      ),
    );
  }
}
