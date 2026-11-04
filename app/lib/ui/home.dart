import 'dart:async';

import 'package:flutter/material.dart';

import '../data/db.dart';
import '../main.dart';
import 'common.dart';
import 'scan.dart';
import 'history.dart';
import 'settings.dart';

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
    if (mounted) setState(() { _stats = s; _officer = o; });
  }

  @override
  Widget build(BuildContext context) {
    final total = (_stats['safe'] ?? 0) + (_stats['warning'] ?? 0) + (_stats['critical'] ?? 0);
    return Scaffold(
      body: [_dashboard(total), const HistoryScreen(), const SettingsScreen()][_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.history_rounded), label: 'Riwayat'),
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
              label: const Text('Skrining'),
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
            Text('Halo, ${_officer ?? "Petugas"}', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text('30 hari terakhir • $total skrining', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 24),
            Row(children: [
              _StatCard('Aman', _stats['safe'] ?? 0, C.safe, Icons.check_circle_rounded),
              const SizedBox(width: 12),
              _StatCard('Waspada', _stats['warning'] ?? 0, C.warning, Icons.warning_amber_rounded),
              const SizedBox(width: 12),
              _StatCard('Kritis', _stats['critical'] ?? 0, C.critical, Icons.emergency_rounded),
            ]),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  const Icon(Icons.cloud_upload_rounded, color: C.primaryDark),
                  const SizedBox(width: 12),
                  Text('Tersinkronisasi: ${_stats['synced'] ?? 0}', style: Theme.of(context).textTheme.bodyMedium),
                  const Spacer(),
                  if ((_stats['pending'] ?? 0) > 0) ...[
                    Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: C.warning.withValues(alpha: .2), borderRadius: BorderRadius.circular(8)),
                        child: Text('${_stats['pending']} antri', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.warning))),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 24),
            _RecentList(onRefresh: _load),
          ]),
        ),
      );
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;
  const _StatCard(this.label, this.value, this.color, this.icon);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: color, size: 28, semanticLabel: label),
              const SizedBox(height: 10),
              Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 2),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ]),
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
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.health_and_safety_outlined, size: 64, color: C.muted.withValues(alpha: .4)),
                  const SizedBox(height: 12),
                  Text('Belum ada skrining', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Text('Tekan tombol Skrining untuk memulai', style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            );
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Skrining Terakhir', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            for (final s in items) _ScreeningTile(s),
          ]);
        },
      );
}

class _ScreeningTile extends StatelessWidget {
  final Screening s;
  const _ScreeningTile(this.s);
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(backgroundColor: s.level.color.withValues(alpha: .2), child: Icon(s.level.icon, color: s.level.color)),
          title: Text(s.patientName, overflow: TextOverflow.ellipsis),
          subtitle: Text('${s.celsius.toStringAsFixed(1)} °C • ${(s.koplik * 100).toInt()}% campak • ${_ago(s.at)}'),
          trailing: LevelChip(s.level),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s))),
        ),
      );
}

String _ago(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  return '${diff.inDays} hari lalu';
}

/// Detail / result screen.
class ResultDetailScreen extends StatelessWidget {
  final Screening s;
  const ResultDetailScreen(this.s, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hasil Skrining')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Center(child: LevelChip(s.level)),
          const SizedBox(height: 16),
          Center(child: Text('Skor Risiko: ${(s.score * 100).toInt()}%', style: Theme.of(context).textTheme.headlineMedium)),
          const SizedBox(height: 8),
          Card(
            color: s.level.color.withValues(alpha: .1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(s.level.icon, color: s.level.color, size: 28),
                const SizedBox(width: 12),
                Expanded(child: Text(s.level.advice, style: Theme.of(context).textTheme.bodyLarge)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          _Row('Nama', s.patientName),
          _Row('Usia', '${s.ageMonths ~/ 12} tahun ${s.ageMonths % 12} bulan'),
          _Row('Gender', s.gender == 'L' ? 'Laki-laki' : 'Perempuan'),
          _Row('Suhu', '${s.celsius.toStringAsFixed(1)} °C'),
          _Row('Measles confidence', '${(s.koplik * 100).toInt()}%'),
          _Row('Waktu', '${s.at.day}/${s.at.month}/${s.at.year} ${s.at.hour}:${s.at.minute.toString().padLeft(2, '0')}'),
          if (s.notes.isNotEmpty) _Row('Catatan', s.notes),
          _Row('Sinkronisasi', s.synced ? 'Ya ✓' : 'Menunggu'),
        ]),
      );
}

class _Row extends StatelessWidget {
  final String label, value;
  const _Row(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          SizedBox(width: 140, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge)),
        ]),
      );
}
