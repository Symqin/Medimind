import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';

/// Layar 2: Tambah kotak MediMind menggunakan ID kotak & kode pairing 6 angka.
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
  void dispose() {
    _idController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.controller.pairDevice(
      _idController.text,
      _codeController.text,
    );
    if (!mounted) return;
    if (ok && widget.allowBack) {
      Navigator.of(context).pop();
    }
  }

  void _isiContohDemo() {
    _idController.text = 'MM-A1B2C3';
    _codeController.text = '482915';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final busy = widget.controller.isBusy;
    final error = widget.controller.errorMessage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Kotak MediMind'),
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
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/icon/medimind_logo.png',
                          width: 68,
                          height: 68,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hubungkan Kotak Obat',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Nyalakan kotak MediMind dan pastikan terhubung ke WiFi. '
                      'Lihat ID kotak dan kode pairing 6 angka di layar OLED kotak.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _idController,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontFeatures: tabularFigures),
                      decoration: const InputDecoration(
                        labelText: 'ID Kotak',
                        hintText: 'MM-A1B2C3',
                        prefixIcon: Icon(Icons.qr_code_2_rounded),
                      ),
                      onChanged: (val) {
                        final upper = val.toUpperCase();
                        if (upper != val) {
                          _idController.value = TextEditingValue(
                            text: upper,
                            selection: TextSelection.collapsed(
                              offset: upper.length,
                            ),
                          );
                        }
                      },
                      validator: (value) {
                        final clean = (value ?? '').trim().toUpperCase();
                        if (!_idRegex.hasMatch(clean)) {
                          return 'Format ID harus MM-XXXXXX (contoh: MM-A1B2C3).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => busy ? null : _submit(),
                      style: const TextStyle(fontFeatures: tabularFigures),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Kode Pairing (6 angka)',
                        hintText: '482915',
                        prefixIcon: Icon(Icons.pin_outlined),
                        counterText: '',
                      ),
                      validator: (value) {
                        if (!_codeRegex.hasMatch((value ?? '').trim())) {
                          return 'Masukkan kode pairing 6 digit angka.';
                        }
                        return null;
                      },
                    ),
                    if (widget.controller.isDemoMode) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: busy ? null : _isiContohDemo,
                        icon: const Icon(Icons.auto_fix_high_rounded),
                        label: const Text(
                          'Isi Contoh Demo (MM-A1B2C3 / 482915)',
                        ),
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colors.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: busy ? null : _submit,
                      child: busy
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Text('Hubungkan Kotak'),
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
