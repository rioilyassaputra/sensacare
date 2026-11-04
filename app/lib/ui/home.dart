import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/risk.dart';
import '../data/db.dart';
import '../main.dart';
import 'analytics.dart';
import 'common.dart';
import 'history.dart';
import 'scan.dart';
import 'settings.dart';
import 'sop.dart';

/// Main shell with 5 tabs: Beranda, Riwayat, Analitik, SOP & Edukasi, Pengaturan (Wireframe L.5).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  Map<String, int> _stats = {};
  String? _officer;
  int _tab = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!AppDb.isOpen) return;
    final s = await AppDb.stats(since: DateTime.now().subtract(const Duration(days: 30)));
    final o = await Sec.officer();
    if (mounted) {
      setState(() {
        _stats = s;
        _officer = o;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = (_stats['safe'] ?? 0) + (_stats['warning'] ?? 0) + (_stats['critical'] ?? 0);
    return Scaffold(
      body: [
        _dashboard(total),
        const HistoryScreen(),
        const AnalyticsScreen(),
        const SopScreen(),
        const SettingsScreen(),
      ][_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 0) _load();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.history_rounded), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Analitik'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'SOP'),
          NavigationDestination(icon: Icon(Icons.settings_rounded), label: 'Pengaturan'),
        ],
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
                _load();
              },
              icon: const Icon(Icons.center_focus_strong_rounded),
              label: const Text('Skrining Baru'),
              backgroundColor: C.primaryDark,
              foregroundColor: Colors.white,
            )
          : null,
    );
  }

  Widget _dashboard(int total) => SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            // Header row
            Row(children: [
              const Logo(size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Halo, ${_officer ?? "Petugas"}', style: Theme.of(context).textTheme.titleLarge),
                  Text('Edge-AI Offline Aktif • $total pasien (30 hari)', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: C.primary.withValues(alpha: .25), borderRadius: BorderRadius.circular(12)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.bolt_rounded, size: 16, color: C.primaryDark),
                  SizedBox(width: 4),
                  Text('TFLite Int8', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.primaryDark)),
                ]),
              ),
            ]),
            const SizedBox(height: 20),

            // 3 Triage Summary Cards
            Row(children: [
              _StatCard('Aman', _stats['safe'] ?? 0, C.safe, Icons.check_circle_rounded, onTap: () => setState(() => _tab = 1)),
              const SizedBox(width: 10),
              _StatCard('Waspada', _stats['warning'] ?? 0, C.warning, Icons.warning_amber_rounded, onTap: () => setState(() => _tab = 1)),
              const SizedBox(width: 10),
              _StatCard('Kritis', _stats['critical'] ?? 0, C.critical, Icons.emergency_rounded, onTap: () => setState(() => _tab = 1)),
            ]),
            const SizedBox(height: 16),

            // Quick Action Hero Banner (2-tap humanitarian access §1.2.5)
            Card(
              color: C.primary.withValues(alpha: .18),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Aksi Cepat Posko Darurat', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
                          _load();
                        },
                        icon: const Icon(Icons.camera_alt_rounded),
                        label: const Text('Mulai Skrining'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _tab = 3),
                        icon: const Icon(Icons.shield_rounded, color: C.critical),
                        label: const Text('SOP Isolasi'),
                      ),
                    ),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 14),

            // Cloud Sync Status Pill
            Card(
              child: ListTile(
                leading: const Icon(Icons.cloud_upload_rounded, color: C.primaryDark),
                title: Text('Tersinkronisasi: ${_stats['synced'] ?? 0} data'),
                subtitle: Text((_stats['pending'] ?? 0) > 0
                    ? '${_stats['pending']} data dalam antrean lokal terenkripsi (SQLCipher)'
                    : 'Semua data lokal telah tersinkronisasi'),
                trailing: IconButton(
                  tooltip: 'Buka Analitik',
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => setState(() => _tab = 2),
                ),
              ),
            ),
            const SizedBox(height: 22),

            _RecentList(onRefresh: _load),
            const SizedBox(height: 72),
          ]),
        ),
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _StatCard(this.label, this.value, this.color, this.icon, {required this.onTap});
  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: color, size: 26, semanticLabel: label),
                const SizedBox(height: 8),
                Text('$value', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
                const SizedBox(height: 2),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        ),
      );
}

class _RecentList extends StatelessWidget {
  final VoidCallback onRefresh;
  const _RecentList({required this.onRefresh});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<Screening>>(
        future: AppDb.list(),
        builder: (_, snap) {
          final items = (snap.data ?? []).take(5).toList();
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.health_and_safety_outlined, size: 56, color: C.muted.withValues(alpha: .5)),
                    const SizedBox(height: 10),
                    Text('Belum ada data skrining', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text('Tekan "Mulai Skrining" atau muat Data Simulasi di menu Pengaturan untuk melihat grafik & riwayat.',
                        textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ),
            );
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Skrining Terakhir', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            for (final s in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ScreeningTile(s, onChanged: onRefresh),
              ),
          ]);
        },
      );
}

class _ScreeningTile extends StatelessWidget {
  final Screening s;
  final VoidCallback onChanged;
  const _ScreeningTile(this.s, {required this.onChanged});
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: CircleAvatar(backgroundColor: s.level.color.withValues(alpha: .2), child: Icon(s.level.icon, color: s.level.color)),
          title: Text(s.patientName, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
          subtitle: Text('${s.celsius.toStringAsFixed(1)} °C • ${(s.koplik * 100).toInt()}% campak • ${_ago(s.at)}'),
          trailing: LevelChip(s.level),
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s)));
            onChanged();
          },
        ),
      );
}

String _ago(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

/// Complete Patient Detail & Edit Screen (§2.1.4.6 Offline Patient Registry).
class ResultDetailScreen extends StatefulWidget {
  final Screening s;
  const ResultDetailScreen(this.s, {super.key});
  @override
  State<ResultDetailScreen> createState() => _ResultDetailState();
}

class _ResultDetailState extends State<ResultDetailScreen> {
  late Screening _s = widget.s;

  Future<void> _editNotes() async {
    final nameC = TextEditingController(text: _s.patientName);
    final notesC = TextEditingController(text: _s.notes);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Data Pasien'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Nama Pasien')),
          const SizedBox(height: 12),
          TextField(controller: notesC, maxLines: 3, decoration: const InputDecoration(labelText: 'Catatan / Tindak Lanjut')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (saved == true && nameC.text.trim().isNotEmpty) {
      final updated = Screening(
        id: _s.id,
        at: _s.at,
        patientName: nameC.text.trim(),
        gender: _s.gender,
        ageMonths: _s.ageMonths,
        celsius: _s.celsius,
        koplik: _s.koplik,
        score: _s.score,
        level: _s.level,
        notes: notesC.text.trim(),
        lat: _s.lat,
        lng: _s.lng,
        imagePath: _s.imagePath,
        synced: false,
      );
      await AppDb.save(updated);
      if (mounted) {
        setState(() => _s = updated);
        toast(context, 'Perubahan disimpan ke database terenkripsi');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImg = _s.imagePath != null && File(_s.imagePath!).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Rekam Pasien'),
        actions: [
          IconButton(tooltip: 'Edit Catatan', onPressed: _editNotes, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: _s.level.color, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Icon(_s.level.icon, size: 42, color: _s.level.onColor),
            const SizedBox(height: 6),
            Text('STATUS: ${_s.level.label} (${(_s.score * 100).toInt()}%)',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _s.level.onColor)),
            const SizedBox(height: 8),
            Text(_s.level.advice, textAlign: TextAlign.center, style: TextStyle(color: _s.level.onColor)),
          ]),
        ),
        const SizedBox(height: 16),

        if (_s.level != RiskLevel.safe) ...[
          Row(children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: C.critical),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SopScreen(initialTab: 0))),
                icon: const Icon(Icons.shield_rounded),
                label: const Text('Buka SOP Isolasi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse('tel:119')),
                icon: const Icon(Icons.call_rounded, color: C.critical),
                label: const Text('Panggil 119', style: TextStyle(color: C.critical)),
              ),
            ),
          ]),
          const SizedBox(height: 16),
        ],

        if (hasImg) ...[
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                width: 220,
                height: 220,
                child: Stack(fit: StackFit.expand, children: [
                  Image.file(File(_s.imagePath!), fit: BoxFit.cover),
                  CustomPaint(painter: BoundingBoxPainter(confidence: _s.koplik, color: _s.level.color)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              _Row('UUID Anonim', '${_s.id.substring(0, 13)}…'),
              _Row('Nama Pasien', _s.patientName),
              _Row('Usia', '${_s.ageMonths ~/ 12} thn ${_s.ageMonths % 12} bln (${_s.ageMonths} bln)'),
              _Row('Jenis Kelamin', _s.gender == 'L' ? 'Laki-laki' : 'Perempuan'),
              _Row('Suhu Tubuh', '${_s.celsius.toStringAsFixed(1)} °C'),
              _Row('Measles AI Conf.', '${(_s.koplik * 100).toStringAsFixed(1)}%'),
              _Row('Skor Multimodal', '${(_s.score * 100).toInt()}% (0.6×T + 0.4×C)'),
              _Row('Waktu Periksa',
                  '${_s.at.day}/${_s.at.month}/${_s.at.year} ${_s.at.hour.toString().padLeft(2, '0')}:${_s.at.minute.toString().padLeft(2, '0')}'),
              if (_s.lat != null && _s.lng != null)
                _Row('Koordinat GPS', '${_s.lat!.toStringAsFixed(4)}, ${_s.lng!.toStringAsFixed(4)}'),
              if (_s.notes.isNotEmpty) _Row('Catatan Klinis', _s.notes),
              _Row('Status Cloud', _s.synced ? 'Tersinkronisasi ✓' : 'Tersimpan Lokal (AES-256)'),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 135, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
        ]),
      );
}
