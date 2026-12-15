import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import '../widgets/mm_widgets.dart';

/// Layar 2: Tambah kotak MediMind dengan ID kotak dan kode pairing 6 angka dari layar OLED.
class PairingScreen extends StatefulWidget {
  const PairingScreen({
    super.key,
    required this.controller,
    this.themeController,
    this.allowBack = false,
  });

  final AppController controller;
  final ThemeController? themeController;
  final bool allowBack;

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idController = TextEditingController();
  final _codeController = TextEditingController();

  static final _idRegex = RegExp(r'^MM-[A-Z0-9]{6}$');
  static final _codeRegex = RegExp(r'^\d{6}$');

  @override
  void initState() {
    super.initState();
    // Error dari layar lain (mis. aksi sebelum logout) tidak relevan di sini.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.clearError();
    });
  }

  @override
  void dispose() {
    _idController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.controller.pairDevice(
      _idController.text.trim().toUpperCase(),
      _codeController.text.trim(),
    );
    if (!mounted) return;
    if (ok && widget.allowBack) Navigator.of(context).pop();
  }

  void _isiContohDemo() {
    _idController.text = 'MM-A1B2C3';
    _codeController.text = '482915';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final busy = widget.controller.isBusy;
    final error = widget.controller.errorMessage;
    final notice = widget.controller.noticeMessage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah kotak'),
        actions: [
          if (widget.themeController != null)
            IconButton(
              tooltip: 'Ubah tema terang/gelap',
              onPressed: () => widget.themeController!.toggle(theme.brightness),
              icon: Icon(
                theme.brightness == Brightness.dark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
            ),
          if (!widget.allowBack)
            IconButton(
              tooltip: 'Keluar',
              onPressed: busy ? null : widget.controller.logout,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text('Hubungkan kotak obat', style: text.headlineMedium),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'Nyalakan kotak dan sambungkan ke WiFi. ID kotak dan kode pairing muncul di layar kecil kotak.',
                        style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                    if (notice != null) ...[
                      const SizedBox(height: 16),
                      NoteBox(
                        text: notice,
                        icon: Icons.info_outline_rounded,
                        pair: context.mm.menunggu,
                      ),
                    ],
                    const SizedBox(height: 20),
                    const _OledPreview(),
                    const SizedBox(height: 20),
                    MMCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _idController,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.next,
                            style: text.bodyLarge?.copyWith(fontFeatures: tabularFigures),
                            inputFormatters: [
                              TextInputFormatter.withFunction(
                                (oldV, newV) => newV.copyWith(text: newV.text.toUpperCase()),
                              ),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'ID kotak',
                              hintText: 'MM-A1B2C3',
                              prefixIcon: Icon(Icons.inventory_2_outlined),
                            ),
                            validator: (v) => _idRegex.hasMatch((v ?? '').trim().toUpperCase())
                                ? null
                                : 'Format ID: MM- lalu 6 huruf/angka, contoh MM-A1B2C3.',
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => busy ? null : _submit(),
                            style: text.bodyLarge?.copyWith(
                              fontFeatures: tabularFigures,
                              letterSpacing: 2,
                            ),
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: 'Kode pairing',
                              hintText: '6 angka',
                              prefixIcon: Icon(Icons.pin_outlined),
                              counterText: '',
                            ),
                            validator: (v) => _codeRegex.hasMatch((v ?? '').trim())
                                ? null
                                : 'Masukkan 6 angka kode pairing dari layar kotak.',
                          ),
                          if (error != null) ...[
                            const SizedBox(height: 14),
                            NoteBox.error(context, error),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: busy ? null : _submit,
                            child: busy
                                ? SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: scheme.onPrimary,
                                    ),
                                  )
                                : const Text('Hubungkan kotak'),
                          ),
                          if (widget.controller.isDemoMode) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: busy ? null : _isiContohDemo,
                              icon: const Icon(Icons.auto_fix_high_rounded),
                              label: const Text('Isi contoh demo'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gambaran layar OLED kotak: menunjukkan di mana ID dan kode pairing tampil.
class _OledPreview extends StatelessWidget {
  const _OledPreview();

  @override
  Widget build(BuildContext context) {
    final mm = context.mm;
    final text = Theme.of(context).textTheme;
    const mono = TextStyle(
      fontFamily: 'monospace',
      color: Color(0xFFE8F4FF),
      fontFeatures: tabularFigures,
    );

    return Semantics(
      label: 'Contoh layar kotak: ID kotak MM-A1B2C3, kode pairing 482915',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: mm.sunken,
          borderRadius: BorderRadius.circular(MediMindRadius.card),
        ),
        child: Row(
          children: [
            Container(
              width: 148,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: BoxDecoration(
                color: const Color(0xFF0B0D10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF2B2F36), width: 3),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PAIRING KOTAK', style: mono.copyWith(fontSize: 11)),
                  const SizedBox(height: 6),
                  Text('ID  : MM-A1B2C3', style: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('KODE: 482915', style: mono.copyWith(fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Di layar kotak', style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    'Salin baris ID dan KODE. Tulisan ini muncul selama kotak belum terhubung ke akun.',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
