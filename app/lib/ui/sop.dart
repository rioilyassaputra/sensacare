import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'common.dart';

/// Offline Emergency Isolation Guidance (§2.1.4.7) + Volunteer 15-min Training (§2.2.3) + Emergency Contacts.
class SopScreen extends StatefulWidget {
  final int initialTab;
  const SopScreen({super.key, this.initialTab = 0});
  @override
  State<SopScreen> createState() => _SopState();
}

class _SopState extends State<SopScreen> with SingleTickerProviderStateMixin {
  late final TabController _tc = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
  final Set<int> _checked = {};

  static const _sopSteps = [
    (
      '1. Pemisahan Segera & Jarak Aman (≥ 1 Meter)',
      'Pindahkan pasien suspek campak (skor Kritis >70%) dari tenda utama ke ruang/tenda terpisah dalam waktu <15 menit. Virus campak menular lewat udara (droplet/aerosol) dengan R₀ 12–18.',
      Icons.social_distance_rounded,
    ),
    (
      '2. Alat Pelindung Diri (APD) Minimal Relawan',
      'Wajib gunakan masker medis / N95 dan sarung tangan sekali pakai. Cuci tangan dengan sabun atau hand-rub alkohol 70% sebelum dan sesudah kontak dengan pasien.',
      Icons.masks_rounded,
    ),
    (
      '3. Tata Letak & Ventilasi Tenda Isolasi',
      'Tempatkan tenda isolasi searah hembusan angin keluar dari area pengungsian padat (downwind). Pastikan ventilasi silang terbuka dan jarak antar tempat tidur minimal 1–2 meter.',
      Icons.holiday_village_rounded,
    ),
    (
      '4. Penanganan Awal: Hidrasi, Antipiretik & Vitamin A',
      'Berikan cairan oral (oralit/air matang) untuk cegah dehidrasi akibat demam tinggi. Koordinasikan pemberian dosis Vitamin A sesuai usia (100.000 IU untuk 6–11 bln; 200.000 IU untuk ≥12 bln) bersama tenaga medis.',
      Icons.medication_liquid_rounded,
    ),
    (
      '5. Pelacakan Kontak Erat (Ring Screening)',
      'Lakukan skrining Sensacare pada seluruh anggota keluarga satu tenda, terutama balita (<5 tahun) dan ibu hamil yang belum divaksin MMR.',
      Icons.group_work_rounded,
    ),
    (
      '6. Eskalasi & Evakuasi ke Fasilitas Medis',
      'Segera rujuk ke Puskesmas/RS lapangan jika ditemukan tanda bahaya: sesak napas (pneumonia), kejang, dehidrasi berat, atau penurunan kesadaran.',
      Icons.local_hospital_rounded,
    ),
  ];

  static const _trainingModules = [
    (
      'Mengenali Gejala Prodromal Campak (3C + Demam)',
      '• Demam tinggi (>38,0 °C) yang meningkat bertahap selama 2–4 hari.\n'
          '• Cough (Batuk kering terus-menerus).\n'
          '• Coryza (Pilek / hidung berair).\n'
          '• Conjunctivitis (Mata merah, berair, dan sensitif terhadap cahaya).',
      Icons.thermostat_auto_rounded,
    ),
    (
      'Ciri Khas Ruam Kulit Campak (Maculopapular)',
      '• Muncul berupa bercak kemerahan datar (makula) dan sedikit menonjol (papula) yang saling menyatu (konfluens).\n'
          '• Pola penyebaran khas: mulai dari belakang telinga & batas rambut wajah → leher & dada → punggung, perut, hingga lengan dan tungkai.\n'
          '• Berbeda dari cacar air (chickenpox) yang berupa lenting berisi cairan (vesikel).',
      Icons.blur_circular_rounded,
    ),
    (
      'Standar Pengambilan Foto Kulit (Auto-Torch)',
      '• Gunakan fitur Auto-Torch (lampu kilat menyala konstan) di halaman kamera Sensacare agar warna kemerahan tidak terdistorsi bayangan tenda.\n'
          '• Jarak ideal kamera ke permukaan kulit adalah 10–15 cm.\n'
          '• Pastikan area ruam berada tepat di dalam kotak pemandu tengah layar dan fokus tidak buram.',
      Icons.camera_enhance_rounded,
    ),
    (
      'Membaca Skor Risiko Multimodal Sensacare',
      '• Formula: R = (0,6 × T-score Suhu) + (0,4 × Confidence AI).\n'
          '• AMAN (<30%): Edukasi kebersihan & pantau rutin.\n'
          '• WASPADA (30–70%): Observasi ketat & skrining ulang dalam 24 jam.\n'
          '• KRITIS (>70%): Aktifkan SOP Isolasi Darurat & lapor koordinator.',
      Icons.analytics_outlined,
    ),
  ];

  static const _contacts = [
    ('PSC 119 — Ambulans & Gawat Darurat Nasional', '119', 'Layanan darurat medis 24 jam Kementerian Kesehatan RI'),
    ('Posko KLB & Surveilans Dinkes / Puskesmas', '1500567', 'Halo Kemenkes — Pelaporan Kejadian Luar Biasa (KLB) Campak'),
    ('Pusdalops BNPB (Penanggulangan Bencana)', '117', 'Koordinasi logistik tenda isolasi & evakuasi bencana'),
    ('Markas Palang Merah Indonesia (PMI)', '0217992325', 'Dukungan relawan medis lapangan & ambulans kemanusiaan'),
  ];

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isStandalone = Navigator.canPop(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOP Isolasi & Edukasi'),
        automaticallyImplyLeading: isStandalone,
        bottom: TabBar(
          controller: _tc,
          labelColor: C.primaryDark,
          indicatorColor: C.primaryDark,
          tabs: const [
            Tab(icon: Icon(Icons.shield_rounded), text: 'SOP Isolasi'),
            Tab(icon: Icon(Icons.school_rounded), text: 'Pelatihan'),
            Tab(icon: Icon(Icons.phone_in_talk_rounded), text: 'Darurat'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tc,
        children: [
          _buildSopTab(),
          _buildTrainingTab(),
          _buildContactTab(),
        ],
      ),
    );
  }

  Widget _buildSopTab() => ListView(padding: const EdgeInsets.all(20), children: [
        Card(
          color: C.critical.withValues(alpha: .1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              const Icon(Icons.emergency_rounded, color: C.critical, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Protokol Isolasi Darurat (Offline)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: C.critical)),
                  const SizedBox(height: 4),
                  Text('Centang setiap langkah di bawah ini saat menangani pasien berkategori KRITIS (${_checked.length}/${_sopSteps.length} selesai).',
                      style: Theme.of(context).textTheme.bodySmall),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _sopSteps.length; i++) ...[
          Card(
            child: CheckboxListTile(
              value: _checked.contains(i),
              activeColor: C.primaryDark,
              onChanged: (v) => setState(() => v == true ? _checked.add(i) : _checked.remove(i)),
              secondary: CircleAvatar(
                backgroundColor: _checked.contains(i) ? C.safe.withValues(alpha: .15) : C.primary.withValues(alpha: .2),
                child: Icon(_sopSteps[i].$3, color: _checked.contains(i) ? C.safe : C.primaryDark),
              ),
              title: Text(_sopSteps[i].$1, style: TextStyle(fontWeight: FontWeight.w700, decoration: _checked.contains(i) ? TextDecoration.lineThrough : null)),
              subtitle: Padding(padding: const EdgeInsets.only(top: 6), child: Text(_sopSteps[i].$2)),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_checked.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => setState(_checked.clear),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Reset Checklist untuk Pasien Berikutnya'),
          ),
      ]);

  Widget _buildTrainingTab() => ListView(padding: const EdgeInsets.all(20), children: [
        Card(
          color: C.primary.withValues(alpha: .15),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(children: [
              Icon(Icons.timer_outlined, color: C.primaryDark, size: 28),
              SizedBox(width: 12),
              Expanded(
                child: Text('Modul Pelatihan Cepat Relawan (<15 Menit)\nPanduan praktis tanpa koneksi internet untuk relawan non-medis di posko bencana.',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        for (final (title, body, icon) in _trainingModules) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(icon, color: C.primaryDark, size: 26),
                  const SizedBox(width: 10),
                  Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
                ]),
                const Divider(height: 20),
                Text(body, style: const TextStyle(height: 1.5, fontSize: 14.5)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ]);

  Widget _buildContactTab() => ListView(padding: const EdgeInsets.all(20), children: [
        Text('Jalur Eskalasi & Kontak Darurat', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text('Ketuk tombol panggil untuk menghubungi posko rujukan terdekat secara langsung.', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        for (final (name, phone, desc) in _contacts) ...[
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: CircleAvatar(backgroundColor: C.critical.withValues(alpha: .15), child: const Icon(Icons.call_rounded, color: C.critical)),
              title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('$desc\nNomor: $phone'),
              isThreeLine: true,
              trailing: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: C.critical, minimumSize: const Size(96, 48)),
                onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                icon: const Icon(Icons.phone_forwarded_rounded, size: 18),
                label: Text(phone),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ]);
}
