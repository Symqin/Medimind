import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/mm_widgets.dart';
import 'pairing_screen.dart';

/// Layar 7: Setelan (profil, tampilan, kotak terpasang, lepas pairing, keluar).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final AppController controller;
  final ThemeController themeController;

  Future<bool> _konfirmasi(
    BuildContext context, {
    required String judul,
    required String isi,
    required String aksi,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
              minimumSize: const Size(64, 48),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(aksi),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final mm = context.mm;
    final user = controller.user;
    final device = controller.device;
    final busy = controller.isBusy;
    final nama = (user?.nama ?? '').trim();
    final inisial = nama.isEmpty ? '?' : nama.characters.first.toUpperCase();
    final online = device?.isOnlineSekarang() ?? false;

    return MMPage(
      title: 'Setelan',
      children: [
        MMCard(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  inisial,
                  style: text.titleLarge?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama.isEmpty ? 'Tanpa nama' : nama,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      user?.email ?? '-',
                      style: text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (controller.isDemoMode)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: mm.sunken,
                    borderRadius: BorderRadius.circular(MediMindRadius.pill),
                  ),
                  child: Text('Mode demo', style: text.labelMedium),
                ),
            ],
          ),
        ),
        const SectionTitle('Tampilan'),
        MMCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tema', style: text.titleSmall),
              const SizedBox(height: 4),
              Text('Ikuti pengaturan HP, atau pilih terang atau gelap.', style: text.bodySmall),
              const SizedBox(height: 14),
              SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  ),
                  textStyle: WidgetStatePropertyAll(
                    text.labelMedium?.copyWith(fontSize: 13),
                  ),
                ),
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('Sistem', maxLines: 1, softWrap: false),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Terang', maxLines: 1, softWrap: false),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Gelap', maxLines: 1, softWrap: false),
                  ),
                ],
                selected: {themeController.mode},
                onSelectionChanged: (m) => themeController.setMode(m.first),
              ),
            ],
          ),
        ),
        const SectionTitle('Kotak obat'),
        MMCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
                child: Row(
                  children: [
                    const MediMindMark(size: 44),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device?.id ?? 'Tidak ada kotak',
                            style: text.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: tabularFigures,
                            ),
                          ),
                          Text(
                            device == null
                                ? 'Hubungkan kotak untuk mulai memantau'
                                : '${online ? 'Online' : 'Offline'} · terakhir aktif ${formatTerakhirAktif(device.lastSeen).toLowerCase()}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (device != null)
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: online ? mm.online : mm.menunggu.solid,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              _Aksi(
                icon: Icons.add_link_rounded,
                label: 'Tambah atau ganti kotak',
                onTap: busy
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PairingScreen(
                              controller: controller,
                              themeController: themeController,
                              allowBack: true,
                            ),
                          ),
                        ),
              ),
              const Divider(height: 1, indent: 58),
              _Aksi(
                icon: Icons.link_off_rounded,
                label: 'Lepas pairing kotak',
                destructive: true,
                onTap: (busy || device == null)
                    ? null
                    : () async {
                        final ok = await _konfirmasi(
                          context,
                          judul: 'Lepas pairing kotak?',
                          isi:
                              'Kotak ini akan dilepas dari akun Anda. Untuk menghubungkannya lagi, Anda perlu kode pairing baru dari layar kotak. Jadwal dan riwayat tetap tersimpan di akun.',
                          aksi: 'Lepas pairing',
                        );
                        if (!ok) return;
                        final berhasil = await controller.unpairCurrentDevice();
                        if (!berhasil && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(controller.errorMessage ??
                                'Kotak gagal dilepas. Coba lagi.'),
                          ));
                        }
                      },
              ),
            ],
          ),
        ),
        const SectionTitle('Akun'),
        MMCard(
          padding: EdgeInsets.zero,
          child: _Aksi(
            icon: Icons.logout_rounded,
            label: 'Keluar',
            destructive: true,
            onTap: busy
                ? null
                : () async {
                    final ok = await _konfirmasi(
                      context,
                      judul: 'Keluar dari akun?',
                      isi: 'Masuk lagi dengan email atau akun Google untuk kembali memantau kotak.',
                      aksi: 'Keluar',
                    );
                    if (!ok) return;
                    await controller.logout();
                    final pesan = controller.errorMessage;
                    if (pesan != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(pesan)),
                      );
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _Aksi extends StatelessWidget {
  const _Aksi({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.onSurface;
    return ListTile(
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: Icon(icon, color: destructive ? scheme.error : scheme.onSurfaceVariant),
      title: Text(
        label,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
      trailing: destructive
          ? null
          : Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}
