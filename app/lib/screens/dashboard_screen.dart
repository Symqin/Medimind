import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/status_badge.dart';

/// Layar 3: Dashboard status 3 sekat realtime, online/offline, terakhir dibuka, & mute buzzer.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final AppController controller;
  final ThemeController themeController;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Timer? _statusTimer;

  AppController get controller => widget.controller;
  ThemeController get themeController => widget.themeController;

  @override
  void initState() {
    super.initState();
    _statusTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final device = controller.device;

    if (device == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final terakhirDibuka = device.terakhirDibuka;
    final teksTerakhirDibuka = terakhirDibuka == null
        ? 'Belum ada catatan buka sekat'
        : '${terakhirDibuka.sekat.label} • ${formatTanggalLengkap(terakhirDibuka.tanggal)} ${terakhirDibuka.jam}';

    final adaAlarm = Sekat.values.any(
      (s) => device.status[s] == StatusSekat.waktunyaMinum,
    );
    final adaTerlewat = Sekat.values.any(
      (s) => device.status[s] == StatusSekat.terlewat,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/icon/medimind_logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'MediMind',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (controller.isDemoMode)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Chip(
                label: Text('Demo'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          IconButton(
            tooltip: 'Ubah tema terang/gelap',
            onPressed: () => themeController.toggle(theme.brightness),
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _buildHeroSummaryCard(context, device, teksTerakhirDibuka),
          const SizedBox(height: 14),
          _buildBuzzerControlCard(
            context,
            device: device,
            adaAlarm: adaAlarm,
          ),
          if (adaTerlewat) ...[
            const SizedBox(height: 12),
            _buildTerlewatBanner(context),
          ],
          const SizedBox(height: 22),
          Text(
            'Jadwal & Status Hari Ini',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (var idx = 0; idx < Sekat.values.length; idx++) ...[
                  if (idx > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                  _buildTimelineSekatRow(context, device, Sekat.values[idx]),
                ],
              ],
            ),
          ),
          if (controller.isDemoMode) ...[
            const SizedBox(height: 20),
            _buildDemoSimulator(context),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroSummaryCard(
    BuildContext context,
    PerangkatMediMind device,
    String teksTerakhirDibuka,
  ) {
    final theme = Theme.of(context);
    final palette =
        theme.extension<MediMindColors>() ?? MediMindColors.light;

    final selesai = Sekat.values
        .where(
          (s) =>
              device.status[s] == StatusSekat.tepatWaktu ||
              device.status[s] == StatusSekat.terlambat,
        )
        .length;
    final sekatAlarm = Sekat.values
        .where((s) => device.status[s] == StatusSekat.waktunyaMinum)
        .toList();

    final headlineText = sekatAlarm.isNotEmpty
        ? 'Waktunya Minum: Sekat ${sekatAlarm.map((s) => s.label).join(', ')}'
        : '$selesai dari 3 dosis diminum hari ini';

    final onlineAktif = device.isOnlineSekarang();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.heroBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.heroBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.medical_services_rounded,
                size: 18,
                color: palette.heroMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kotak ${device.id}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.heroMuted,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: palette.heroChipBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: onlineAktif
                          ? const Color(0xFF6EE7B7)
                          : palette.heroMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      onlineAktif ? 'Online' : 'Offline',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.heroForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            headlineText,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: palette.heroForeground,
              fontWeight: FontWeight.bold,
              fontFeatures: tabularFigures,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.heroChipBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lock_open_rounded,
                      size: 15,
                      color: palette.heroMuted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Terakhir dibuka: $teksTerakhirDibuka',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.heroForeground,
                          fontFeatures: tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.sync_rounded,
                      size: 15,
                      color: palette.heroMuted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Sinkron: ${formatTerakhirAktif(device.lastSeen)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.heroMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuzzerControlCard(
    BuildContext context, {
    required PerangkatMediMind device,
    required bool adaAlarm,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette =
        theme.extension<MediMindColors>() ?? MediMindColors.light;
    final sudahDiam = adaAlarm && device.muteBuzzer;
    final canMute = adaAlarm && !controller.isBusy && !device.muteBuzzer;
    final buttonLabel = sudahDiam ? 'Buzzer Sudah Diam' : 'Diamkan Buzzer';

    Future<void> onMutePressed() async {
      final ok = await controller.muteBuzzer();
      if (!context.mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perintah diamkan buzzer dikirim ke kotak'),
          ),
        );
      }
    }

    if (adaAlarm) {
      final pair = palette.waktunyaMinum;

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pair.container,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: pair.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  sudahDiam
                      ? Icons.volume_off_rounded
                      : Icons.notifications_active_rounded,
                  color: pair.foreground,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sudahDiam
                            ? 'Alarm Aktif (Buzzer Diam)'
                            : 'Alarm Buzzer Berbunyi',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: pair.foreground,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sudahDiam
                            ? 'Buzzer sudah didiamkan; LED tetap berkedip sampai sekat dibuka.'
                            : 'Hanya mematikan bunyi buzzer; LED tetap berkedip sampai sekat dibuka.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: pair.foreground.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: canMute ? onMutePressed : null,
              icon: const Icon(Icons.volume_off_rounded),
              label: Text(buttonLabel),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.volume_off_rounded,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kontrol Buzzer',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tidak ada alarm berbunyi. Aktif otomatis saat status Waktunya minum.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: null,
              icon: const Icon(Icons.volume_off_rounded),
              label: const Text('Diamkan Buzzer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTerlewatBanner(BuildContext context) {
    final theme = Theme.of(context);
    final palette =
        theme.extension<MediMindColors>() ?? MediMindColors.light;
    final pair = palette.terlewat;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pair.container,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pair.border),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: pair.foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Ada dosis obat yang terlewat hari ini.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: pair.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineSekatRow(
    BuildContext context,
    PerangkatMediMind device,
    Sekat sekat,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pair = warnaSekat(context, sekat);
    final status = device.status[sekat];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device.jadwal[sekat],
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontFeatures: tabularFigures,
                  ),
                ),
                Text(
                  'WIB',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: pair.container,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: pair.border),
            ),
            child: Icon(ikonUntukSekat(sekat), size: 20, color: pair.foreground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Sekat ${sekat.label}',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge.sekat(status),
        ],
      ),
    );
  }

  Widget _buildDemoSimulator(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Simulasi Demo (Pengujian Lokal)',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ubah status sekat Malam untuk menguji tampilan & notifikasi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('Waktunya minum'),
                  onPressed: () => controller.simulasiStatus(
                    Sekat.malam,
                    StatusSekat.waktunyaMinum,
                  ),
                ),
                ActionChip(
                  label: const Text('Tepat waktu'),
                  onPressed: () => controller.simulasiStatus(
                    Sekat.malam,
                    StatusSekat.tepatWaktu,
                  ),
                ),
                ActionChip(
                  label: const Text('Terlewat'),
                  onPressed: () => controller.simulasiStatus(
                    Sekat.malam,
                    StatusSekat.terlewat,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
