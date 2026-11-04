import 'package:flutter/material.dart';

import '../core/risk.dart';
import '../core/security.dart';
import '../data/db.dart';
import '../main.dart';
import 'analytics.dart';
import 'auth.dart';
import 'common.dart';
import 'history.dart';
import 'patient_detail.dart';
import 'scan.dart';
import 'settings.dart';
import 'sop.dart';

/// Home Screen - Sesuai Wireframe Home_d8e9b7.png
/// Layout:
/// - Top App Bar: Logo SensaCare asli + Action button (SOP / Profile / Logout)
/// - Top 3 Square Summary Cards (Total Skrining, Kasus Campak, Triase Kritis)
/// - Hero Banner: Teks ajakan skrining + Button "Mulai Skrining" + Ilustrasi
/// - Daftar Pasien Terakhir (Vertical List of 4 cards: Avatar bulat, Nama, Posko, Status Pill, Chevron)
/// - Bottom Nav Bar 4 items (Beranda, Riwayat, Analitik, SOP) + Center Raised Circular FAB (Mulai Skrining)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String? _officer;
  List<Screening> _recent = [];
  Map<String, int> _counts = {'total': 0, 'measles': 0, 'critical': 0};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final off = await Security.officer();
    final all = await AppDb.list();
    final total = all.length;
    final measles = all.where((p) => p.koplik >= 0.5).length;
    final critical = all.where((p) => p.level == RiskLevel.critical).length;
    if (mounted) {
      setState(() {
        _officer = off;
        _counts = {'total': total, 'measles': measles, 'critical': critical};
        _recent = all.take(4).toList();
        _loading = false;
      });
    }
  }

  void _openScan() async {
    final res = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const ScanScreen()));
    if (res == true || mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeContent(),
      HistoryScreen(onRecordChanged: _load),
      const AnalyticsScreen(),
      const SopScreen(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        titleSpacing: 16,
        title: const Logo(height: 38), // Logo resmi SensaCare berwarna
        actions: [
          IconButton(
            tooltip: 'Panduan SOP & Triase',
            icon: const Icon(Icons.menu_book_rounded, color: C.primaryDark),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SopScreen())),
          ),
          IconButton(
            tooltip: 'Pengaturan & Keamanan',
            icon: const Icon(Icons.settings_outlined, color: C.ink),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          IconButton(
            tooltip: 'Kunci Sesi',
            icon: const Icon(Icons.lock_outline_rounded, color: C.muted),
            onPressed: () async {
              await App.lock();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
              }
            },
          ),
        ],
      ),
      body: pages[_tab],
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: _openScan,
        backgroundColor: C.primaryDark,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 32, color: Colors.white),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: Colors.white,
        elevation: 8,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _navItem(0, Icons.home_rounded, 'Beranda'),
            _navItem(1, Icons.history_rounded, 'Riwayat'),
            const SizedBox(width: 44), // Space for centered raised FAB
            _navItem(2, Icons.analytics_outlined, 'Analitik'),
            _navItem(3, Icons.shield_outlined, 'SOP'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, String label) {
    final active = _tab == idx;
    return InkWell(
      onTap: () => setState(() => _tab = idx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? C.primaryDark : C.muted, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? C.primaryDark : C.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        children: [
          // Greeting & Officer tag
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Selamat Bertugas,', style: TextStyle(color: C.muted, fontSize: 13)),
                  Text(
                    _officer ?? 'Relawan Lapangan',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: C.ink),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 14, color: C.muted),
                    SizedBox(width: 4),
                    Text('Mode Offline', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: C.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 1. Top 3 Square Summary Cards (Wireframe Home_d8e9b7.png)
          Row(
            children: [
              Expanded(
                child: _summarySquareCard(
                  title: 'Total Skrining',
                  count: _counts['total'] ?? 0,
                  sub: 'Pasien Terdaftar',
                  icon: Icons.people_outline_rounded,
                  color: C.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summarySquareCard(
                  title: 'Suspek Campak',
                  count: _counts['measles'] ?? 0,
                  sub: 'Measles Conf >= 50%',
                  icon: Icons.biotech_rounded,
                  color: C.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _summarySquareCard(
                  title: 'Triase Kritis',
                  count: _counts['critical'] ?? 0,
                  sub: 'Perlu Isolasi/119',
                  icon: Icons.emergency_rounded,
                  color: C.critical,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. Hero Action Banner (Wireframe Dark Banner with Button & Scanner Frame)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF263238), Color(0xFF37474F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Deteksi Dini AI',
                          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Pindai Gejala & Ruam Kulit',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Form 3C, Kamera Torch, dan AI Edge dalam 1 alur cepat.',
                        style: TextStyle(color: Color(0xFFCFD8DC), fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: _openScan,
                        icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                        label: const Text('Mulai Skrining'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: C.ink,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Scanner Frame Illustration Placeholder
                Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: .3), width: 1.5),
                  ),
                  child: const Center(
                    child: Icon(Icons.filter_center_focus_rounded, size: 44, color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // 3. Section Title & View All
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pasien Terakhir',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.ink),
              ),
              TextButton(
                onPressed: () => setState(() => _tab = 1),
                child: const Text('Lihat Semua', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: C.primaryDark)),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // 4. Vertical List of 4 Patient Cards (Avatar bulat, Nama, Posko, Status Pill, Chevron)
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_recent.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.folder_open_rounded, size: 44, color: C.muted),
                  const SizedBox(height: 10),
                  const Text('Belum Ada Rekam Pasien', style: TextStyle(fontWeight: FontWeight.w700, color: C.ink)),
                  const SizedBox(height: 4),
                  const Text('Tekan tombol + di tengah untuk memulai skrining.', style: TextStyle(fontSize: 12, color: C.muted), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _openScan,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Input Pasien Pertama'),
                  ),
                ],
              ),
            )
          else
            ..._recent.map(_patientListRow),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _summarySquareCard({
    required String title,
    required int count,
    required String sub,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: C.ink),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: C.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(fontSize: 9, color: C.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _patientListRow(Screening p) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PatientDetailScreen(record: p, onUpdated: _load)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Avatar bulat
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFEDEDED),
                child: Text(
                  p.patientName.isNotEmpty ? p.patientName[0].toUpperCase() : '?',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: C.ink),
                ),
              ),
              const SizedBox(width: 12),
              // Nama & Umur/Lokasi
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.patientName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: C.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.ageMonths ~/ 12} thn • ${p.notes.isNotEmpty ? p.notes.split('|').first.trim() : "Posko Lapangan"}',
                      style: const TextStyle(fontSize: 12, color: C.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Status Pill badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.level.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  p.level.label,
                  style: TextStyle(color: p.level.color, fontWeight: FontWeight.w800, fontSize: 11),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFBDBDBD)),
            ],
          ),
        ),
      ),
    );
  }
}
