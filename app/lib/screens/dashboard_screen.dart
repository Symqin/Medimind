import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import '../utils/date_format_id.dart';
import '../widgets/device_state_view.dart';
import '../widgets/mm_widgets.dart';
import '../widgets/status_badge.dart';

/// Layar 3: "Hari ini" — status 3 sekat realtime, online/offline, terakhir dibuka, dan mute buzzer.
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
  Timer? _ticker;

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    // Memperbarui penanda "sekarang" dan teks "sinkron x menit lalu".
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final belumSiap = tampilanKotakBelumSiap(context, controller);
    final device = controller.device;
    if (belumSiap != null || device == null) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _Header(
              controller: controller,
              themeController: widget.themeController,
              now: now,
            ),
              const SizedBox(height: 20),
              ?belumSiap,
            ],
          ),
        ),
      );
    }

    final todayKey = formatTanggalKey(now);
    final entriHariIni = <Sekat, EntriRiwayat>{
      for (final e in device.riwayat.where((e) => e.tanggal == todayKey))
        e.sekat: e,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _Header(
              controller: controller,
              themeController: widget.themeController,
              now: now,
            ),
            const SizedBox(height: 20),
            _TodayCard(controller: controller, device: device, now: now),
            const SectionTitle('Dosis hari ini'),
            MMCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < Sekat.values.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 74, endIndent: 20),
                    _DoseRow(
                      sekat: Sekat.values[i],
                      device: device,
                      entri: entriHariIni[Sekat.values[i]],
                    ),
                  ],
                ],
              ),
            ),
            if (controller.isDemoMode) ...[
              const SectionTitle('Simulasi demo'),
              _DemoSimulator(controller: controller),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.controller,
    required this.themeController,
    required this.now,
  });

  final AppController controller;
  final ThemeController themeController;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final nama = (controller.user?.nama ?? '').trim();
    final sapaan = nama.isEmpty ? 'Halo' : 'Halo, $nama';

    return Row(
      children: [
        const MediMindMark(size: 44),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sapaan,
                style: text.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                formatTanggalLengkap(formatTanggalKey(now)),
                style: text.bodySmall?.copyWith(fontFeatures: tabularFigures),
              ),
            ],
          ),
        ),
        if (controller.isDemoMode) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: context.mm.sunken,
              borderRadius: BorderRadius.circular(MediMindRadius.pill),
            ),
            child: Text('Mode demo', style: text.labelMedium),
          ),
          const SizedBox(width: 4),
        ],
        IconButton(
          tooltip: 'Ubah tema terang/gelap',
          onPressed: () => themeController.toggle(theme.brightness),
          icon: Icon(
            theme.brightness == Brightness.dark
                ? Icons.light_mode_rounded
                : Icons.dark_mode_rounded,
          ),
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.controller,
    required this.device,
    required this.now,
  });

  final AppController controller;
  final PerangkatMediMind device;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final mm = context.mm;

    final status = device.status;
    final sekatAlarm =
        Sekat.values.where((s) => status[s] == StatusSekat.waktunyaMinum).toList();
    final selesai = Sekat.values
        .where((s) =>
            status[s] == StatusSekat.tepatWaktu ||
            status[s] == StatusSekat.terlambat)
        .length;
    final terlewat =
        Sekat.values.where((s) => status[s] == StatusSekat.terlewat).length;
    // Sekat yang jadwalnya baru diubah setelah jendela hari ini lewat tidak dihitung hari ini.
    final besok =
        Sekat.values.where((s) => device.berlakuBesok(s, sekarang: now)).toList();
    final total = 3 - besok.length;
    final berikutnya = Sekat.values
        .where((s) => status[s] == StatusSekat.menunggu && !besok.contains(s))
        .toList();

    final adaAlarm = sekatAlarm.isNotEmpty;
    final String judul;
    if (adaAlarm) {
      judul = 'Waktunya minum obat ${_gabung(sekatAlarm)}';
    } else if (total == 0) {
      judul = 'Jadwal baru mulai berlaku besok';
    } else if (selesai == total && terlewat == 0) {
      judul = 'Semua dosis hari ini sudah diminum';
    } else {
      judul = '$selesai dari $total dosis sudah diminum';
    }

    final String keterangan;
    if (adaAlarm) {
      keterangan =
          'Kotak sedang berbunyi. Dosis tercatat saat sekat ${_gabung(sekatAlarm)} dibuka.';
    } else if (berikutnya.isNotEmpty) {
      final s = berikutnya.first;
      keterangan = terlewat > 0
          ? '$terlewat dosis terlewat · Berikutnya ${s.label} pukul ${device.jadwal[s]}.'
          : 'Berikutnya ${s.label} pukul ${device.jadwal[s]}.';
    } else if (terlewat > 0) {
      keterangan =
          '$terlewat dosis terlewat hari ini. Besok mulai pukul ${device.jadwal[Sekat.pagi]}.';
    } else {
      keterangan = 'Jadwal hari ini selesai. Besok mulai pukul ${device.jadwal[Sekat.pagi]}.';
    }
    final catatanBesok = besok.isEmpty
        ? null
        : '${_gabung(besok)} diatur setelah jam minumnya lewat, jadi baru dihitung mulai besok pukul ${besok.map((s) => device.jadwal[s]).join(', ')}.';

    final online = device.isOnlineSekarang();
    final terakhir = device.terakhirDibuka;
    final String teksTerakhir;
    if (terakhir == null) {
      teksTerakhir = 'Belum ada sekat yang dibuka';
    } else if (terakhir.tanggal == formatTanggalKey(now)) {
      teksTerakhir = 'Terakhir dibuka: ${terakhir.sekat.label}, ${terakhir.jam}';
    } else {
      teksTerakhir =
          'Terakhir dibuka: ${terakhir.sekat.label}, ${formatTanggalLengkap(terakhir.tanggal)} ${terakhir.jam}';
    }

    return MMCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      borderColor: adaAlarm ? mm.waktunyaMinum.border : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                decoration: BoxDecoration(
                  color: mm.sunken,
                  borderRadius: BorderRadius.circular(MediMindRadius.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: online ? mm.online : mm.menunggu.solid,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${online ? 'Online' : 'Offline'} · ${device.id}',
                      style: text.labelMedium?.copyWith(fontFeatures: tabularFigures),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Sinkron ${formatTerakhirAktif(device.lastSeen).toLowerCase()}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            judul,
            style: text.headlineMedium?.copyWith(
              color: adaAlarm ? mm.waktunyaMinum.foreground : scheme.onSurface,
              fontFeatures: tabularFigures,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            total == 0 ? catatanBesok! : keterangan,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (catatanBesok != null && total > 0) ...[
            const SizedBox(height: 12),
            NoteBox(
              text: catatanBesok,
              icon: Icons.event_repeat_rounded,
              pair: mm.menunggu,
            ),
          ],
          const SizedBox(height: 20),
          DayRail(
            jadwal: device.jadwal,
            now: now,
            statusOf: (s) => mm.untukStatus(status[s]),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.lock_open_rounded, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  teksTerakhir,
                  style: text.bodySmall?.copyWith(fontFeatures: tabularFigures),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _BuzzerControl(controller: controller, device: device, adaAlarm: adaAlarm),
        ],
      ),
    );
  }
}

String _gabung(List<Sekat> list) {
  final labels = list.map((s) => s.label).toList();
  if (labels.length <= 1) return labels.join();
  return '${labels.sublist(0, labels.length - 1).join(', ')} dan ${labels.last}';
}

class _BuzzerControl extends StatelessWidget {
  const _BuzzerControl({
    required this.controller,
    required this.device,
    required this.adaAlarm,
  });

  final AppController controller;
  final PerangkatMediMind device;
  final bool adaAlarm;

  Future<void> _mute(BuildContext context) async {
    final ok = await controller.muteBuzzer();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Perintah diamkan buzzer dikirim ke kotak'
              : (controller.errorMessage ?? 'Gagal mengirim perintah. Coba lagi.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sudahDiam = adaAlarm && device.muteBuzzer;
    final bisaDiamkan = adaAlarm && !device.muteBuzzer && !controller.isBusy;

    final String bantuan;
    if (!adaAlarm) {
      bantuan = 'Buzzer diam. Tombol aktif saat alarm berbunyi.';
    } else if (sudahDiam) {
      bantuan = 'Buzzer sudah diam. LED tetap berkedip sampai sekat dibuka.';
    } else {
      bantuan = 'Hanya mematikan bunyi. LED tetap berkedip sampai sekat dibuka.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: bisaDiamkan ? () => _mute(context) : null,
          icon: Icon(sudahDiam ? Icons.volume_off_rounded : Icons.notifications_off_rounded),
          label: Text(sudahDiam ? 'Buzzer sudah diam' : 'Diamkan buzzer'),
        ),
        const SizedBox(height: 8),
        Text(bantuan, textAlign: TextAlign.center, style: text.bodySmall),
      ],
    );
  }
}

class _DoseRow extends StatelessWidget {
  const _DoseRow({required this.sekat, required this.device, this.entri});

  final Sekat sekat;
  final PerangkatMediMind device;
  final EntriRiwayat? entri;

  String _detail() {
    final jam = device.jadwal[sekat];
    final m = menitDariJam(jam);
    // Jendela minum tidak melewati tengah malam (sama dengan firmware): dipotong di 00:00.
    String fmt(int menit) {
      final v = menit.clamp(0, 1440) % 1440;
      return formatJamMenit(v ~/ 60, v % 60);
    }

    switch (device.status[sekat]) {
      case StatusSekat.menunggu:
        if (device.berlakuBesok(sekat)) {
          return 'Jadwal baru · alarm pertama besok $jam';
        }
        // Jam sudah lewat tapi kotak offline: status belum bisa dipastikan.
        if (jamSudahLewat(jam, DateTime.now())) {
          return 'Kotak offline · status belum diperbarui';
        }
        return 'Boleh diminum mulai ${fmt(m - 30)}';
      case StatusSekat.waktunyaMinum:
        return device.muteBuzzer
            ? 'Alarm berjalan, buzzer didiamkan'
            : 'Alarm berbunyi sejak $jam';
      case StatusSekat.tepatWaktu:
      case StatusSekat.terlambat:
        final e = entri;
        if (e == null || e.hasil == HasilRiwayat.terlewat) return 'Sekat sudah dibuka';
        // Jadwal yang dipakai saat dibuka = jam dibuka - selisih. Jika berbeda dari jadwal
        // sekarang, jam baru diatur setelah dosis tercatat dan baru berlaku besok.
        final s = e.selisih;
        if (s != null && menitDariJam(e.jam) - s != m) {
          return 'Dibuka ${e.jam} · jam baru $jam berlaku besok';
        }
        final selisih = formatSelisihMenit(e.selisih, e.hasil);
        return 'Dibuka ${e.jam} · ${selisih.startsWith('+') ? '${selisih.substring(1)} setelah jadwal' : selisih.toLowerCase()}';
      case StatusSekat.terlewat:
        final e = entri;
        if (e != null && e.hasil == HasilRiwayat.terlewat) {
          return 'Tidak dibuka sampai batas waktu';
        }
        return 'Tidak dibuka sampai ${fmt(m + 30)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
        child: Row(
          children: [
            SekatTile(sekat),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sekat.label, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    _detail(),
                    style: text.bodySmall?.copyWith(fontFeatures: tabularFigures),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  device.jadwal[sekat],
                  style: text.titleLarge?.copyWith(fontFeatures: tabularFigures),
                ),
                const SizedBox(height: 6),
                device.berlakuBesok(sekat)
                    ? StatusBadge.berlakuBesok(compact: true)
                    : StatusBadge.sekat(device.status[sekat], compact: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoSimulator extends StatelessWidget {
  const _DemoSimulator({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MMCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ubah status sekat Malam untuk mencoba tampilan dan notifikasi tanpa kotak.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final st in [
                StatusSekat.waktunyaMinum,
                StatusSekat.tepatWaktu,
                StatusSekat.terlewat,
              ])
                ActionChip(
                  avatar: Icon(ikonUntukStatus(st), size: 18),
                  label: Text(st.label),
                  onPressed: () => controller.simulasiStatus(Sekat.malam, st),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
