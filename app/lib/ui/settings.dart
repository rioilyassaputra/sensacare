import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../core/risk.dart';
import '../core/security.dart';
import '../data/db.dart';
import '../main.dart';
import 'auth.dart';
import 'common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  String? _officer, _server;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final o = await Security.officer();
    final s = await App.server();
    if (mounted) {
      setState(() {
        _officer = o;
        _server = s;
      });
    }
  }

  Future<void> _editServer() async {
    final c = TextEditingController(text: _server);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Server Sinkronisasi'),
        content: TextField(controller: c, decoration: const InputDecoration(labelText: 'URL', hintText: 'https://api.sensacare.id')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (v != null && v.isNotEmpty) {
      await (await SharedPreferences.getInstance()).setString('server', v);
      await App.startSync();
      _load();
    }
  }

  /// Seeds realistic field-screening records (Boyolali refugee camp scenario) for instant demo/testing.
  Future<void> _seedDemoData() async {
    final now = DateTime.now();
    const samples = [
      ('An. Rafi Pratama', 'L', 18, 39.2, 0.88, -7.5305, 110.5958, 'Posko/Tenda: Sektor A - Tenda 02 | Gejala: Batuk (Cough), Mata Merah (Conjunctivitis), Belum Vaksin MMR', 0, false),
      ('An. Siti Aisyah', 'P', 32, 38.9, 0.81, -7.5318, 110.5972, 'Posko/Tenda: Sektor A - Tenda 05 | Gejala: Batuk (Cough), Pilek (Coryza) | Ruam mulai dari belakang telinga', 0, false),
      ('An. Bagas Saputra', 'L', 48, 37.9, 0.54, -7.5290, 110.5940, 'Posko/Tenda: Sektor B - Tenda 11 | Gejala: Pilek (Coryza) | Observasi 24 jam', 1, true),
      ('An. Nabila Putri', 'P', 14, 38.1, 0.46, -7.5331, 110.5985, 'Posko/Tenda: Sektor B - Tenda 08 | Gejala: Batuk (Cough)', 2, true),
      ('An. Dimas Aditya', 'L', 60, 36.7, 0.11, -7.5282, 110.5929, 'Posko/Tenda: Sektor C - Tenda 01 | Kondisi sehat, sudah vaksin MMR', 2, true),
      ('An. Kirana Dewi', 'P', 27, 36.8, 0.08, -7.5340, 110.5961, 'Posko/Tenda: Sektor C - Tenda 04 | Skrining rutin door-to-door', 3, true),
      ('An. Fajar Nugroho', 'L', 11, 39.4, 0.91, -7.5311, 110.5964, 'Posko/Tenda: Sektor A - Tenda 03 | Gejala: Batuk (Cough), Pilek (Coryza), Mata Merah (Conjunctivitis) | Diisolasi', 4, true),
      ('An. Lestari Wulandari', 'P', 42, 36.6, 0.09, -7.5299, 110.5935, 'Posko/Tenda: Sektor C - Tenda 09 | Aman', 5, true),
    ];
    for (final (name, gender, age, temp, conf, lat, lng, notes, daysAgo, synced) in samples) {
      final r = Risk.of(celsius: temp, koplikConfidence: conf);
      await AppDb.save(Screening(
        id: const Uuid().v4(),
        at: now.subtract(Duration(days: daysAgo, hours: daysAgo + 1)),
        patientName: name,
        gender: gender,
        ageMonths: age,
        celsius: temp,
        koplik: conf,
        score: r.score,
        level: r.level,
        notes: notes,
        lat: lat,
        lng: lng,
        synced: synced,
      ));
    }
    if (mounted) toast(context, '8 data simulasi lapangan berhasil ditambahkan!');
  }

  Future<void> _logout() async {
    await App.lock();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Future<void> _wipe() async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Hapus Semua Data?'),
            content: const Text(
                'PIN, kunci enkripsi, dan seluruh data skrining lokal akan dihapus permanen. Tindakan ini tidak bisa dibatalkan.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
              TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Hapus Semua', style: TextStyle(color: C.critical))),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    await Security.wipe();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RegisterScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Pengaturan & Keamanan', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),

          Card(
            child: ListTile(
              leading: const Icon(Icons.badge_outlined, color: C.primaryDark),
              title: const Text('Petugas Lapangan Aktif'),
              subtitle: Text('${_officer ?? "—"} • Enkripsi SQLCipher AES-256 (PBKDF2 100k)'),
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_outlined, color: C.primaryDark),
              title: const Text('Server Sinkronisasi Cloud'),
              subtitle: Text(_server ?? App.defaultServer),
              trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: _editServer),
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(Icons.sync_rounded, color: C.primaryDark),
              title: const Text('Sinkronisasi Sekarang'),
              subtitle: const Text('Kirim data anonim (UUID) yang masih di antrean offline'),
              onTap: () async {
                final ok = await App.sync?.syncNow() ?? false;
                if (!mounted) return;
                toast(this.context, ok ? 'Sinkronisasi berhasil' : 'Mode offline — data tetap aman di perangkat');
              },
            ),
          ),
          const SizedBox(height: 12),

          Card(
            color: C.primary.withValues(alpha: .15),
            child: ListTile(
              leading: const Icon(Icons.science_rounded, color: C.primaryDark),
              title: const Text('Muat Data Simulasi Posko (Demo)', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Isi 8 sampel pasien (Aman, Waspada, Kritis + GPS) untuk uji grafik Analitik & Hotspot'),
              onTap: _seedDemoData,
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline_rounded, color: C.primaryDark),
              title: const Text('Tentang Sensacare'),
              subtitle: const Text('v1.0.0 • FIT Competition 2026 • Universitas Boyolali'),
              onTap: () => launchUrl(Uri.parse('https://uby.ac.id')),
            ),
          ),
          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.lock_outlined),
            label: const Text('Kunci Aplikasi (Tutup Database)'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _wipe,
            icon: const Icon(Icons.delete_forever_rounded, color: C.critical),
            label: const Text('Hapus Semua Data Darurat (Wipe)', style: TextStyle(color: C.critical)),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52), side: const BorderSide(color: C.critical)),
          ),
        ]),
      );
}
