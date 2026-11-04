import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/security.dart';
import '../main.dart';
import 'common.dart';
import 'home.dart';

/// Splash Screen (Wireframe L.1)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final p = await SharedPreferences.getInstance();
    final next = !(p.getBool('onboarded') ?? false)
        ? const OnboardingScreen()
        : (await Security.registered() ? const LoginScreen() : const RegisterScreen());
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.primary,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(34)),
                child: const Logo(size: 96)),
            const SizedBox(height: 20),
            const Text('sensacare', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: C.ink, letterSpacing: -.5)),
            const SizedBox(height: 6),
            const Text('Deteksi Dini Campak • Edge-AI Offline',
                style: TextStyle(fontSize: 15, color: C.ink, fontWeight: FontWeight.w600)),
            const SizedBox(height: 40),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: C.ink)),
          ]),
        ),
      );
}

/// 3-Slide Onboarding (Wireframe L.2)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _i = 0;
  static const _pages = [
    (
      Icons.thermostat_auto_rounded,
      'Skrining Multimodal Cepat',
      'Catat suhu tubuh & gejala 3C (Batuk, Pilek, Mata Merah) dengan cepat di lokasi pengungsian tanpa perlu internet.',
    ),
    (
      Icons.center_focus_strong_rounded,
      'Deteksi Ruam Kulit Edge-AI',
      'Arahkan kamera dengan Auto-Torch ke kulit pasien. Model MobileNetV2 Int8 mendeteksi ruam campak dalam < 2 detik langsung di ponsel.',
    ),
    (
      Icons.emergency_rounded,
      'Triase & SOP Isolasi Instan',
      'Hasil Aman / Waspada / Kritis langsung muncul bersama protokol isolasi darurat, analitik koordinator, dan enkripsi AES-256.',
    ),
  ];

  Future<void> _done() async {
    await (await SharedPreferences.getInstance()).setBool('onboarded', true);
    if (!mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => FutureBuilder(
                future: Security.registered(),
                builder: (_, s) => s.data == true ? const LoginScreen() : const RegisterScreen())));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _done, child: const Text('Lewati'))),
            Expanded(
              child: PageView(
                controller: _pc,
                onPageChanged: (i) => setState(() => _i = i),
                children: [
                  for (final (icon, t, d) in _pages)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(color: C.primary.withValues(alpha: .25), shape: BoxShape.circle),
                            child: Icon(icon, size: 92, color: C.primaryDark)),
                        const SizedBox(height: 32),
                        Text(t, style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(d, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
                      ]),
                    ),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < _pages.length; k++)
                AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.all(4),
                    width: k == _i ? 28 : 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: k == _i ? C.primaryDark : C.muted.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(5))),
            ]),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () => _i == _pages.length - 1
                    ? _done()
                    : _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                child: Text(_i == _pages.length - 1 ? 'Mulai Gunakan Sensacare' : 'Lanjut'),
              ),
            ),
          ]),
        ),
      );
}

class _AuthScaffold extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;
  const _AuthScaffold({required this.title, required this.subtitle, required this.children});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const SizedBox(height: 20),
            Row(children: [
              const Logo(size: 58),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('sensacare', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.ink)),
                Text('Humanitarian Edge-AI Triage', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ]),
            const SizedBox(height: 28),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(subtitle, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: C.muted)),
            const SizedBox(height: 24),
            ...children,
          ]),
        ),
      );
}

String? _pinRule(String? v) => (v == null || !RegExp(r'^\d{6}$').hasMatch(v)) ? 'PIN harus 6 digit angka' : null;

/// Register Screen (Wireframe L.3)
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final _f = GlobalKey<FormState>();
  final _name = TextEditingController(), _unit = TextEditingController();
  final _pin = TextEditingController(), _pin2 = TextEditingController();
  bool _busy = false;

  Future<void> _submit() async {
    if (!_f.currentState!.validate()) return;
    setState(() => _busy = true);
    final label = _unit.text.trim().isEmpty ? _name.text.trim() : '${_name.text.trim()} (${_unit.text.trim()})';
    await Security.register(label, _pin.text);
    await App.startSync();
    if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
        title: 'Registrasi Petugas',
        subtitle: 'Buat identitas relawan & PIN 6 digit untuk mengenkripsi database pasien lokal (SQLCipher AES-256).',
        children: [
          Form(
            key: _f,
            child: Column(children: [
              TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Lengkap Relawan / Medis', prefixIcon: Icon(Icons.badge_outlined)),
                  validator: (v) => (v == null || v.trim().length < 3) ? 'Minimal 3 karakter' : null),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _unit,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Instansi / Posko (opsional)',
                      hintText: 'Contoh: PMI Boyolali / BNPB',
                      prefixIcon: Icon(Icons.medical_services_outlined))),
              const SizedBox(height: 14),
              TextFormField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Buat PIN Keamanan (6 digit)', prefixIcon: Icon(Icons.lock_outline)),
                  validator: _pinRule),
              const SizedBox(height: 8),
              TextFormField(
                  controller: _pin2,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(labelText: 'Konfirmasi PIN 6 digit', prefixIcon: Icon(Icons.verified_user_outlined)),
                  validator: (v) => v != _pin.text ? 'PIN tidak sama' : null),
            ]),
          ),
          const SizedBox(height: 8),
          const _Note('Kunci enkripsi diturunkan via PBKDF2-SHA256 (100.000 iterasi). 5× gagal PIN = data lokal dihapus otomatis.'),
          const SizedBox(height: 20),
          FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const _Spinner('Mengamankan Database…') : const Text('Daftar & Masuk')),
        ],
      );
}

/// Login Screen (Wireframe L.4)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _pin = TextEditingController();
  String? _err, _officer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Security.officer().then((o) => setState(() => _officer = o));
  }

  Future<void> _submit() async {
    if (_pinRule(_pin.text) != null) return setState(() => _err = _pinRule(_pin.text));
    setState(() => _busy = true);
    final err = await Security.unlock(_pin.text);
    if (!mounted) return;
    if (err == null) {
      await App.startSync();
      if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
      return;
    }
    if (!await Security.registered()) {
      if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RegisterScreen()), (_) => false);
      if (mounted) toast(context, err);
      return;
    }
    setState(() {
      _busy = false;
      _err = err;
      _pin.clear();
    });
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
        title: 'Buka Kunci Posko',
        subtitle: _officer == null ? 'Masukkan PIN 6 digit petugas.' : 'Petugas terdaftar: $_officer',
        children: [
          TextField(
            controller: _pin,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofocus: true,
            style: const TextStyle(fontSize: 24, letterSpacing: 12, fontWeight: FontWeight.w700),
            decoration: InputDecoration(labelText: 'PIN 6 Digit', errorText: _err, prefixIcon: const Icon(Icons.lock_outline)),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const _Spinner('Membuka SQLCipher…') : const Text('Buka Aplikasi')),
          const SizedBox(height: 12),
          const _Note('Data pasien tersimpan secara offline dengan enkripsi SQLCipher AES-256.'),
        ],
      );
}

class _Note extends StatelessWidget {
  final String text;
  const _Note(this.text);
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.shield_outlined, size: 20, color: C.primaryDark),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ]);
}

class _Spinner extends StatelessWidget {
  final String label;
  const _Spinner(this.label);
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
        const SizedBox(width: 12),
        Text(label),
      ]);
}
