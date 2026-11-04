import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/security.dart';
import '../main.dart';
import 'common.dart';
import 'home.dart';

/// Splash Screen (Wireframe L.1 & Low-Fidelity Splash)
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
    await Future.delayed(const Duration(milliseconds: 1400));
    final p = await SharedPreferences.getInstance();
    final next = !(p.getBool('onboarded') ?? false)
        ? const OnboardingScreen()
        : (await Security.registered() ? const LoginScreen() : const RegisterScreen());
    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFA5A5A5),
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Logo(height: 72, white: true),
                      const SizedBox(height: 14),
                      Container(
                        width: 140,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .85),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: 100,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .6),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: 36,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 180,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E0E0),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// 3-Slide Onboarding (Wireframe on_Boarding)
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
      'Catat suhu tubuh & gejala prodromal 3C (Batuk, Pilek, Mata Merah) dengan cepat di lokasi pengungsian tanpa internet.',
    ),
    (
      Icons.center_focus_strong_rounded,
      'Deteksi Ruam Kulit Edge-AI',
      'Arahkan kamera dengan Auto-Torch ke kulit pasien. Model MobileNetV2 Int8 (98.67% akurasi) mendeteksi ruam campak langsung di ponsel.',
    ),
    (
      Icons.emergency_rounded,
      'Triase & SOP Isolasi Instan',
      'Hasil Aman / Waspada / Kritis langsung muncul bersama SOP isolasi darurat, analitik koordinator, dan enkripsi SQLCipher AES-256.',
    ),
  ];

  Future<void> _done() async {
    await (await SharedPreferences.getInstance()).setBool('onboarded', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => FutureBuilder<bool>(
          future: Security.registered(),
          builder: (_, s) => s.data == true ? const LoginScreen() : const RegisterScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_i];
    return Scaffold(
      backgroundColor: const Color(0xFFA5A5A5),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 48),
                      const Logo(height: 54, white: true),
                      TextButton(
                        onPressed: _done,
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('Lewati', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 170,
                    height: 6,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9D9),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: 120,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD9D9D9).withValues(alpha: .7),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pc,
                onPageChanged: (i) => setState(() => _i = i),
                children: [
                  for (final p in _pages)
                    Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.rotate(
                            angle: -0.12,
                            child: Container(
                              width: 220,
                              height: 150,
                              decoration: BoxDecoration(
                                color: const Color(0xFFD9D9D9).withValues(alpha: .5),
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                          Transform.rotate(
                            angle: 0.08,
                            child: Container(
                              width: 240,
                              height: 160,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8E8E8),
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: const [
                                  BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4)),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(p.$1, size: 68, color: C.primaryDark),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Sensacare AI',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: C.primaryDark.withValues(alpha: .7),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                boxShadow: [
                  BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, -4)),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var k = 0; k < _pages.length; k++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.only(right: 6),
                          width: k == _i ? 28 : 8,
                          height: 7,
                          decoration: BoxDecoration(
                            color: k == _i ? C.primaryDark : const Color(0xFFD9D9D9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    page.$2,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: C.ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    page.$3,
                    style: const TextStyle(
                      fontSize: 14,
                      color: C.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: const Color(0xFFEDEDED),
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _i > 0
                              ? () => _pc.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut)
                              : _done,
                          child: Text(
                            _i > 0 ? 'Sebelumnya' : 'Lewati',
                            style: const TextStyle(color: C.ink, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: C.primaryDark,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: () => _i == _pages.length - 1
                              ? _done()
                              : _pc.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                          child: Text(
                            _i == _pages.length - 1 ? 'Mulai' : 'Lanjut',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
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
      ),
    );
  }
}

String? _pinRule(String? v) => (v == null || !RegExp(r'^\d{6}$').hasMatch(v)) ? 'PIN harus 6 digit angka' : null;

/// Register Screen (Wireframe regester)
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends State<RegisterScreen> {
  final _f = GlobalKey<FormState>();
  final _name = TextEditingController(), _unit = TextEditingController();
  final _pin = TextEditingController(), _pin2 = TextEditingController();
  bool _agree = true;
  bool _obscurePin = true;
  bool _obscurePin2 = true;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_agree) {
      toast(context, 'Setujui protokol privasi relawan terlebih dahulu');
      return;
    }
    if (!_f.currentState!.validate()) return;
    setState(() => _busy = true);
    final label = _unit.text.trim().isEmpty ? _name.text.trim() : '${_name.text.trim()} (${_unit.text.trim()})';
    await Security.register(label, _pin.text);
    await App.startSync();
    if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFA5A5A5),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Column(
                  children: [
                    const Logo(height: 56, white: true),
                    const SizedBox(height: 8),
                    Container(
                      width: 180,
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9D9D9),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 130,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9D9D9).withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                    boxShadow: [
                      BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, -4)),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                    child: Form(
                      key: _f,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Column(
                              children: [
                                Text(
                                  'Registrasi Relawan',
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: C.ink,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Enkripsi Database Pasien (SQLCipher AES-256)',
                                  style: TextStyle(fontSize: 13, color: C.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Nama Lengkap Relawan / Medis',
                              hintText: 'Contoh: dr. Budi Santoso',
                              prefixIcon: const Icon(Icons.person_outline_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF999999)),
                              ),
                            ),
                            validator: (v) => (v == null || v.trim().length < 3) ? 'Minimal 3 karakter' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _unit,
                            textCapitalization: TextCapitalization.words,
                            decoration: InputDecoration(
                              labelText: 'Instansi / Posko Pengungsian',
                              hintText: 'Contoh: PMI Posko Pengungsian Boyolali',
                              prefixIcon: const Icon(Icons.apartment_rounded),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF999999)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pin,
                            obscureText: _obscurePin,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: 'Buat PIN Keamanan (6 Digit)',
                              counterText: '',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePin ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                onPressed: () => setState(() => _obscurePin = !_obscurePin),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF999999)),
                              ),
                            ),
                            validator: _pinRule,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pin2,
                            obscureText: _obscurePin2,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: 'Konfirmasi PIN 6 Digit',
                              counterText: '',
                              prefixIcon: const Icon(Icons.verified_user_outlined),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePin2 ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                onPressed: () => setState(() => _obscurePin2 = !_obscurePin2),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(color: Color(0xFF999999)),
                              ),
                            ),
                            validator: (v) => v != _pin.text ? 'PIN konfirmasi tidak sama' : null,
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: () => setState(() => _agree = !_agree),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _agree,
                                  onChanged: (v) => setState(() => _agree = v ?? false),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                ),
                                const Expanded(
                                  child: Text(
                                    'Saya menyetujui perlindungan privasi data pasien pengungsi offline.',
                                    style: TextStyle(fontSize: 12.5, color: C.ink),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              backgroundColor: C.primaryDark,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                      SizedBox(width: 10),
                                      Text('Mengamankan Database…'),
                                    ],
                                  )
                                : const Text('Daftar & Masuk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: TextButton(
                              onPressed: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                              ),
                              child: const Text('Sudah punya PIN? Masuk di sini', style: TextStyle(color: C.muted)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Login Screen (Wireframe Login)
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _pin = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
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
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFA5A5A5),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Column(
                  children: [
                    const Logo(height: 58, white: true),
                    const SizedBox(height: 8),
                    Container(
                      width: 170,
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9D9D9),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 120,
                      height: 5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9D9D9).withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
                    boxShadow: [
                      BoxShadow(color: Colors.black26, blurRadius: 14, offset: Offset(0, -4)),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'Buka Kunci Posko',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: C.ink,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _officer == null ? 'Masukkan PIN 6 digit petugas.' : 'Petugas: $_officer',
                                style: const TextStyle(fontSize: 13, color: C.muted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFFA8A8A8), width: 1.5),
                            borderRadius: BorderRadius.circular(14),
                            color: const Color(0xFFF9F9F9),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.person_pin_rounded, color: C.muted),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _officer ?? 'Petugas Relawan Aktif',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: C.ink),
                                ),
                              ),
                              const Icon(Icons.check_circle_rounded, color: C.safe, size: 20),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _pin,
                          obscureText: _obscure,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          autofocus: true,
                          style: const TextStyle(fontSize: 20, letterSpacing: 8, fontWeight: FontWeight.w700),
                          decoration: InputDecoration(
                            labelText: 'PIN 6 Digit',
                            errorText: _err,
                            counterText: '',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFA8A8A8), width: 1.5),
                            ),
                          ),
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => setState(() => _remember = !_remember),
                          child: Row(
                            children: [
                              Checkbox(
                                value: _remember,
                                onChanged: (v) => setState(() => _remember = v ?? false),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                              const Text('Ingat sesi ini di perangkat posko', style: TextStyle(fontSize: 13, color: C.ink)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            backgroundColor: C.primaryDark,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _busy ? null : _submit,
                          child: _busy
                              ? const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                                    SizedBox(width: 10),
                                    Text('Membuka Enkripsi…'),
                                  ],
                                )
                              : const Text('Buka Aplikasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const RegisterScreen()),
                            ),
                            child: const Text('Daftar Petugas Baru / Ganti Akun', style: TextStyle(color: C.muted)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
