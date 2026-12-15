import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/theme_controller.dart';
import '../theme/medimind_theme.dart';
import '../widgets/mm_widgets.dart';

/// Layar 1: Masuk dan Daftar akun keluarga (email + kata sandi atau akun Google).
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final AppController controller;
  final ThemeController themeController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isRegister) {
      await widget.controller.register(
        _namaController.text,
        _emailController.text,
        _passwordController.text,
      );
    } else {
      await widget.controller.login(
        _emailController.text,
        _passwordController.text,
      );
    }
  }

  Future<void> _loginDemo() async {
    await widget.controller.login('keluarga@medimind.id', '123456');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;
    final mm = context.mm;
    final isDark = theme.brightness == Brightness.dark;
    final busy = widget.controller.isBusy;
    final error = widget.controller.errorMessage;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 56, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: MediMindMark(size: 60),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text('MediMind', style: text.headlineLarge),
                        ),
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            'Pantau obat keluarga dari kotak MediMind, di mana pun Anda berada.',
                            style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        if (widget.controller.isDemoMode) ...[
                          const SizedBox(height: 16),
                          NoteBox(
                            text: 'Mode demo lokal: Firebase belum terhubung, data hanya contoh.',
                            icon: Icons.info_outline_rounded,
                            pair: mm.menunggu,
                          ),
                        ],
                        const SizedBox(height: 24),
                        MMCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<bool>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment(value: false, label: Text('Masuk')),
                                  ButtonSegment(value: true, label: Text('Daftar')),
                                ],
                                selected: {_isRegister},
                                onSelectionChanged: busy
                                    ? null
                                    : (v) {
                                        widget.controller.clearError();
                                        setState(() => _isRegister = v.first);
                                      },
                              ),
                              const SizedBox(height: 20),
                              if (_isRegister) ...[
                                TextFormField(
                                  controller: _namaController,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.name],
                                  decoration: const InputDecoration(
                                    labelText: 'Nama lengkap',
                                    prefixIcon: Icon(Icons.person_outline_rounded),
                                  ),
                                  validator: (v) => (_isRegister && (v ?? '').trim().isEmpty)
                                      ? 'Isi nama lengkap Anda.'
                                      : null,
                                ),
                                const SizedBox(height: 14),
                              ],
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                  labelText: 'Email',
                                  prefixIcon: Icon(Icons.mail_outline_rounded),
                                ),
                                validator: (v) {
                                  final t = (v ?? '').trim();
                                  return (t.isEmpty || !t.contains('@'))
                                      ? 'Masukkan alamat email yang valid.'
                                      : null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onFieldSubmitted: (_) => busy ? null : _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Kata sandi',
                                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? 'Tampilkan kata sandi'
                                        : 'Sembunyikan kata sandi',
                                    onPressed: () =>
                                        setState(() => _obscurePassword = !_obscurePassword),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ),
                                validator: (v) => (v == null || v.length < 6)
                                    ? 'Kata sandi minimal 6 karakter.'
                                    : null,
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
                                    : Text(_isRegister ? 'Buat akun' : 'Masuk'),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('atau', style: text.bodySmall),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: busy ? null : widget.controller.loginWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor:
                                      isDark ? const Color(0xFF131314) : Colors.white,
                                  foregroundColor:
                                      isDark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F),
                                  side: BorderSide(
                                    color: isDark
                                        ? const Color(0xFF8E918F)
                                        : const Color(0xFF747775),
                                  ),
                                ),
                                icon: Image.asset(
                                  'assets/icon/google_logo.png',
                                  width: 20,
                                  height: 20,
                                  fit: BoxFit.contain,
                                ),
                                label: const Text('Masuk dengan Google'),
                              ),
                              if (widget.controller.isDemoMode && !_isRegister) ...[
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed: busy ? null : _loginDemo,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Masuk dengan Akun Demo'),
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
            Positioned(
              top: 4,
              right: 8,
              child: IconButton(
                tooltip: 'Ubah tema terang/gelap',
                onPressed: () => widget.themeController.toggle(theme.brightness),
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
