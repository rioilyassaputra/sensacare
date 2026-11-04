import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/risk.dart';
import '../data/db.dart';
import '../main.dart';
import 'common.dart';
import 'patient_detail.dart';

/// Field Coordinator Analytics Dashboard (§2.1.4.8) + GPS Hotspot Distribution (Phase 2) + CSV Export.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsState();
}

class _AnalyticsState extends State<AnalyticsScreen> {
  Map<String, int> _stats = {};
  List<(DateTime, int)> _daily = [];
  List<Screening> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!AppDb.isOpen) return;
    final st = await AppDb.stats();
    final d7 = await AppDb.daily(7);
    final list = await AppDb.list();
    if (mounted) {
      setState(() {
        _stats = st;
        _daily = d7;
        _all = list;
        _loading = false;
      });
    }
  }

  Future<void> _exportCsv() async {
    if (_all.isEmpty) return toast(context, 'Belum ada data untuk diekspor');
    final buf = StringBuffer('uuid,waktu_iso,nama_pasien,gender,usia_bulan,suhu_c,measles_conf,skor_risiko,kategori,lat,lng,tersinkronisasi,catatan\n');
    for (final s in _all) {
      final cleanNotes = s.notes.replaceAll('"', '""').replaceAll('\n', ' ');
      buf.writeln('${s.id},${s.at.toIso8601String()},"${s.patientName}",${s.gender},${s.ageMonths},${s.celsius.toStringAsFixed(1)},${s.koplik.toStringAsFixed(3)},${s.score.toStringAsFixed(3)},${s.level.name},${s.lat ?? ""},${s.lng ?? ""},${s.synced},"$cleanNotes"');
    }
    final dir = await AppDb.dir();
    final file = File('${dir.path}/sensacare_export_${DateTime.now().millisecondsSinceEpoch}.csv');
    await file.writeAsString(buf.toString());
    if (mounted) toast(context, 'CSV disimpan: ${file.path.split(Platform.pathSeparator).last} (${_all.length} baris)');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final safe = _stats['safe'] ?? 0;
    final warn = _stats['warning'] ?? 0;
    final crit = _stats['critical'] ?? 0;
    final total = safe + warn + crit;
    final synced = _stats['synced'] ?? 0;
    final pending = _stats['pending'] ?? 0;
    final syncRatio = total == 0 ? 1.0 : synced / total;
    final gpsItems = _all.where((s) => s.lat != null && s.lng != null).toList();
    final todayCount = _daily.isNotEmpty ? _daily.last.$2 : 0;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Analitik Koordinator', style: Theme.of(context).textTheme.titleLarge),
                Text('Hari ini: $todayCount skrining • Total: $total pasien', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
            IconButton.filledTonal(
              tooltip: 'Export CSV',
              onPressed: _exportCsv,
              icon: const Icon(Icons.download_rounded),
            ),
          ]),
          const SizedBox(height: 16),

          // Donut Chart Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Distribusi Risiko Triase', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                Row(children: [
                  SizedBox(
                    width: 130,
                    height: 130,
                    child: CustomPaint(
                      painter: _DonutPainter(safe: safe, warn: warn, crit: crit),
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('$total', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                          Text('Pasien', style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _LegendRow(C.safe, 'Aman (<30%)', safe, total),
                      const SizedBox(height: 10),
                      _LegendRow(C.warning, 'Waspada (30–70%)', warn, total),
                      const SizedBox(height: 10),
                      _LegendRow(C.critical, 'Kritis (>70%)', crit, total),
                    ]),
                  ),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          // 7-Day Bar Chart Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tren Skrining 7 Hari Terakhir', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 16),
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: CustomPaint(painter: _BarChartPainter(_daily)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          // Sync Status Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.cloud_sync_rounded, color: C.primaryDark),
                  const SizedBox(width: 8),
                  Text('Status Sinkronisasi Cloud', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text('${(syncRatio * 100).toInt()}%', style: const TextStyle(fontWeight: FontWeight.w800, color: C.primaryDark)),
                ]),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: syncRatio, minHeight: 10, backgroundColor: C.warning.withValues(alpha: .2), color: C.safe),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Text('Terkirim: $synced • Antrean Offline: $pending', style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      final ok = await App.sync?.syncNow() ?? false;
                      if (!mounted) return;
                      toast(this.context, ok ? 'Sinkronisasi berhasil' : 'Mode offline — data aman di antrean lokal');
                      _load();
                    },
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Sync'),
                  ),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          // GPS Hotspot Map / Distribution Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.location_on_rounded, color: C.critical),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Titik Sebaran Kasus (GPS Hotspot)', style: Theme.of(context).textTheme.titleMedium)),
                  Text('${gpsItems.length} titik', style: Theme.of(context).textTheme.bodySmall),
                ]),
                const SizedBox(height: 12),
                if (gpsItems.isEmpty)
                  Text('Belum ada data lokasi GPS. Aktifkan GPS saat skrining atau muat Data Simulasi di menu Pengaturan.',
                      style: Theme.of(context).textTheme.bodySmall)
                else ...[
                  SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: CustomPaint(painter: _HotspotMapPainter(gpsItems)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final s in gpsItems.take(5))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.place_rounded, color: s.level.color),
                      title: Text('${s.patientName} (${s.level.label})', style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Lat ${s.lat!.toStringAsFixed(4)}, Lng ${s.lng!.toStringAsFixed(4)} • ${s.celsius.toStringAsFixed(1)}°C'),
                      trailing: IconButton(
                        tooltip: 'Buka di Peta',
                        icon: const Icon(Icons.map_outlined, color: C.primaryDark),
                        onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${s.lat},${s.lng}')),
                      ),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s))),
                    ),
                ],
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final Color color;
  final String label;
  final int count, total;
  const _LegendRow(this.color, this.label, this.count, this.total);
  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((count / total) * 100).round();
    return Row(children: [
      Container(width: 14, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
      Text('$count ($pct%)', style: const TextStyle(fontWeight: FontWeight.w800)),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  final int safe, warn, crit;
  _DonutPainter({required this.safe, required this.warn, required this.crit});

  @override
  void paint(Canvas canvas, Size size) {
    final total = safe + warn + crit;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.butt;

    if (total == 0) {
      paint.color = C.muted.withValues(alpha: .2);
      canvas.drawArc(rect.deflate(12), 0, math.pi * 2, false, paint);
      return;
    }

    var start = -math.pi / 2;
    for (final (val, col) in [(safe, C.safe), (warn, C.warning), (crit, C.critical)]) {
      if (val <= 0) continue;
      final sweep = (val / total) * math.pi * 2;
      paint.color = col;
      canvas.drawArc(rect.deflate(12), start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.safe != safe || old.warn != warn || old.crit != crit;
}

class _BarChartPainter extends CustomPainter {
  final List<(DateTime, int)> days;
  _BarChartPainter(this.days);

  static const _dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final maxVal = days.map((e) => e.$2).fold<int>(1, math.max);
    final barW = size.width / (days.length * 1.8);
    final chartH = size.height - 44;

    for (var i = 0; i < days.length; i++) {
      final (dt, count) = days[i];
      final x = (i + 0.5) * (size.width / days.length) - barW / 2;
      final h = math.max(6.0, (count / maxVal) * (chartH - 16));
      final top = chartH - h;

      final bgRect = RRect.fromRectAndRadius(Rect.fromLTWH(x, 12, barW, chartH - 12), const Radius.circular(6));
      canvas.drawRRect(bgRect, Paint()..color = C.primary.withValues(alpha: .15));

      final barRect = RRect.fromRectAndRadius(Rect.fromLTWH(x, top, barW, h), const Radius.circular(6));
      canvas.drawRRect(barRect, Paint()..color = C.primaryDark);

      final valTp = TextPainter(
        text: TextSpan(text: '$count', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: C.ink)),
        textDirection: TextDirection.ltr,
      )..layout();
      valTp.paint(canvas, Offset(x + (barW - valTp.width) / 2, top - 16));

      final lbl = _dayNames[dt.weekday - 1];
      final lblTp = TextPainter(
        text: TextSpan(text: lbl, style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
        textDirection: TextDirection.ltr,
      )..layout();
      lblTp.paint(canvas, Offset(x + (barW - lblTp.width) / 2, chartH + 8));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) => true;
}

class _HotspotMapPainter extends CustomPainter {
  final List<Screening> items;
  _HotspotMapPainter(this.items);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE6F4F1));
    final gridPaint = Paint()
      ..color = C.primaryDark.withValues(alpha: .12)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final lats = items.map((e) => e.lat!).toList();
    final lngs = items.map((e) => e.lng!).toList();
    final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max);
    final minLng = lngs.reduce(math.min), maxLng = lngs.reduce(math.max);
    final dLat = math.max(0.002, maxLat - minLat);
    final dLng = math.max(0.002, maxLng - minLng);

    for (final s in items) {
      final nx = ((s.lng! - minLng) / dLng).clamp(0.0, 1.0);
      final ny = 1.0 - ((s.lat! - minLat) / dLat).clamp(0.0, 1.0);
      final pt = Offset(24 + nx * (size.width - 48), 24 + ny * (size.height - 48));
      canvas.drawCircle(pt, s.level == RiskLevel.critical ? 18 : 12, Paint()..color = s.level.color.withValues(alpha: .28));
      canvas.drawCircle(pt, 6, Paint()..color = s.level.color);
      canvas.drawCircle(pt, 6, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(covariant _HotspotMapPainter old) => true;
}
