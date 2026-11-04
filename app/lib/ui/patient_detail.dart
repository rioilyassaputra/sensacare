import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/risk.dart';
import '../data/db.dart';
import 'common.dart';
import 'sop.dart';
import 'scan.dart';

/// Complete Patient Detail Screen (sesuai ResultDetailScreen & referensi detail pasien)
class PatientDetailScreen extends StatefulWidget {
  final Screening record;
  final VoidCallback? onUpdated;
  const PatientDetailScreen({super.key, required this.record, this.onUpdated});

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  late Screening _s;

  @override
  void initState() {
    super.initState();
    _s = widget.record;
  }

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
        widget.onUpdated?.call();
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
              _DetailRow('UUID Anonim', '${_s.id.substring(0, 13)}…'),
              _DetailRow('Nama Pasien', _s.patientName),
              _DetailRow('Usia', '${_s.ageMonths ~/ 12} thn ${_s.ageMonths % 12} bln (${_s.ageMonths} bln)'),
              _DetailRow('Jenis Kelamin', _s.gender == 'L' ? 'Laki-laki' : 'Perempuan'),
              _DetailRow('Suhu Tubuh', '${_s.celsius.toStringAsFixed(1)} °C'),
              _DetailRow('Measles AI Conf.', '${(_s.koplik * 100).toStringAsFixed(1)}%'),
              _DetailRow('Skor Multimodal', '${(_s.score * 100).toInt()}% (0.6×T + 0.4×C)'),
              _DetailRow('Waktu Periksa',
                  '${_s.at.day}/${_s.at.month}/${_s.at.year} ${_s.at.hour.toString().padLeft(2, '0')}:${_s.at.minute.toString().padLeft(2, '0')}'),
              if (_s.lat != null && _s.lng != null)
                _DetailRow('Koordinat GPS', '${_s.lat!.toStringAsFixed(4)}, ${_s.lng!.toStringAsFixed(4)}'),
              if (_s.notes.isNotEmpty) _DetailRow('Catatan Klinis', _s.notes),
              _DetailRow('Status Cloud', _s.synced ? 'Tersinkronisasi ✓' : 'Tersimpan Lokal (AES-256)'),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label, value;
  const _DetailRow(this.label, this.value);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(color: C.muted, fontSize: 13))),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ]),
      );
}

/// Alias for backwards compatibility with earlier screen routes
class ResultDetailScreen extends StatelessWidget {
  final Screening s;
  const ResultDetailScreen(this.s, {super.key});
  @override
  Widget build(BuildContext context) => PatientDetailScreen(record: s);
}
