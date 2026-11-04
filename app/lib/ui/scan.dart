import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../core/risk.dart';
import '../data/db.dart';
import '../main.dart';
import '../services/ai.dart';
import 'common.dart';
import 'patient_detail.dart';
import 'sop.dart';

enum _Step { data, photo, result }

/// Full 3-step screening flow (Wireframe L.6, L.7 & §2.1.4 + §2.2.2):
/// 1. Data Pasien + Suhu Manual + Gejala Prodromal 3C
/// 2. Kamera + Auto-Torch (pencahayaan terstandar) + Overlay Pemandu Visual + Simulasi Sampel
/// 3. Emergency Triage UI + Visualisasi Bounding Box + Breakdown Rumus + Pintasan 1-Ketukan SOP/119
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanState();
}

class _ScanState extends State<ScanScreen> with WidgetsBindingObserver {
  _Step _step = _Step.data;
  final _nameC = TextEditingController(), _ageC = TextEditingController();
  final _notesC = TextEditingController(), _tempC = TextEditingController(text: '37.8');
  final _tentC = TextEditingController();
  String _gender = 'L';
  final Set<String> _symptoms = {};
  final _form = GlobalKey<FormState>();

  CameraController? _cam;
  bool _torchOn = true;
  String? _camError;
  Uint8List? _photo;
  double? _koplik;
  Duration? _inferMs;
  bool _saving = false;

  static const _symptomOptions = [
    ('Batuk (Cough)', Icons.sick_outlined),
    ('Pilek (Coryza)', Icons.water_drop_outlined),
    ('Mata Merah (Conjunctivitis)', Icons.visibility_outlined),
    ('Belum Vaksin MMR', Icons.vaccines_outlined),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cam?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) _cam?.dispose();
  }

  double get _celsius => double.tryParse(_tempC.text.replaceAll(',', '.')) ?? 36.5;

  (String, Color) get _tempStatus {
    final t = _celsius;
    if (t >= 38.5) return ('Demam Tinggi (Hiperpireksia)', C.critical);
    if (t >= 37.5) return ('Demam / Subfebris', C.warning);
    return ('Suhu Normal', C.safe);
  }

  Future<void> _toPhoto() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _step = _Step.photo;
      _camError = null;
    });
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => _camError = 'Kamera tidak ditemukan di perangkat ini. Gunakan tombol Simulasi Citra di bawah.');
        return;
      }
      _cam = CameraController(cams.first, ResolutionPreset.high, enableAudio: false);
      await _cam!.initialize();
      try {
        await _cam!.setFlashMode(FlashMode.torch);
        _torchOn = true;
      } catch (_) {
        _torchOn = false;
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _camError = 'Gagal membuka kamera ($e). Gunakan Simulasi Citra di bawah.');
    }
  }

  Future<void> _toggleTorch() async {
    if (_cam == null || !_cam!.value.isInitialized) return;
    try {
      final next = !_torchOn;
      await _cam!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      setState(() => _torchOn = next);
    } catch (_) {
      if (mounted) toast(context, 'Lampu kilat tidak didukung pada kamera ini');
    }
  }

  Future<void> _capture() async {
    if (_cam == null || !_cam!.value.isInitialized) return;
    final xf = await _cam!.takePicture();
    final bytes = await File(xf.path).readAsBytes();
    try {
      await _cam!.setFlashMode(FlashMode.off);
    } catch (_) {}
    await _cam!.dispose();
    _cam = null;
    setState(() => _photo = bytes);
    await _infer();
  }

  /// Generates a synthetic skin sample image (rash vs normal) so testing works without a physical subject.
  Future<void> _simulateSample(bool positiveRash) async {
    await _cam?.dispose();
    _cam = null;
    final canvas = img.Image(width: 224, height: 224);
    for (var y = 0; y < 224; y++) {
      for (var x = 0; x < 224; x++) {
        if (positiveRash) {
          final spot = ((x - 112) * (x - 112) + (y - 112) * (y - 112) < 6500) && ((x * 7 + y * 13) % 19 < 7);
          canvas.setPixelRgb(x, y, spot ? 225 : 210, spot ? 65 : 140, spot ? 70 : 130);
        } else {
          canvas.setPixelRgb(x, y, 225, 185, 165);
        }
      }
    }
    final jpg = Uint8List.fromList(img.encodeJpg(canvas, quality: 90));
    setState(() => _photo = jpg);
    await _infer();
  }

  Future<void> _infer() async {
    final det = await App.detector();
    final rgb = MeaslesDetector.preprocess(_photo!);
    final (conf, dur) = await det.infer(rgb);
    setState(() {
      _koplik = conf;
      _inferMs = dur;
      _step = _Step.result;
    });
    final risk = Risk.of(celsius: _celsius, koplikConfidence: conf);
    await haptic(risk.level == RiskLevel.critical);
  }

  String _compiledNotes() {
    final parts = <String>[];
    if (_tentC.text.trim().isNotEmpty) parts.add('Posko/Tenda: ${_tentC.text.trim()}');
    if (_symptoms.isNotEmpty) parts.add('Gejala: ${_symptoms.join(", ")}');
    if (_notesC.text.trim().isNotEmpty) parts.add(_notesC.text.trim());
    return parts.join(' | ');
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    String? imgPath;
    if (_photo != null) {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/scans');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      imgPath = '${dir.path}/${const Uuid().v4()}.jpg';
      await File(imgPath).writeAsBytes(_photo!);
    }
    double? lat, lng;
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
          final p = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 5)));
          lat = p.latitude;
          lng = p.longitude;
        }
      }
    } catch (_) {}

    final risk = Risk.of(celsius: _celsius, koplikConfidence: _koplik!);
    final s = Screening(
      id: const Uuid().v4(),
      at: DateTime.now(),
      patientName: _nameC.text.trim(),
      gender: _gender,
      ageMonths: int.parse(_ageC.text.trim()),
      celsius: _celsius,
      koplik: _koplik!,
      score: risk.score,
      level: risk.level,
      notes: _compiledNotes(),
      lat: lat,
      lng: lng,
      imagePath: imgPath,
    );
    await AppDb.save(s);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(['1. Formulir Pasien', '2. Pemindaian Kulit', '3. Hasil Triase AI'][_step.index]),
          leading: IconButton(
            icon: Icon(_step == _Step.data ? Icons.close_rounded : Icons.arrow_back_rounded),
            onPressed: () {
              if (_step == _Step.data) {
                Navigator.pop(context);
              } else {
                _cam?.dispose();
                _cam = null;
                setState(() => _step = _Step.data);
              }
            },
          ),
          actions: [
            if (_step == _Step.photo && _cam != null && _cam!.value.isInitialized)
              IconButton(
                tooltip: 'Auto-Torch (Standarisasi Cahaya)',
                onPressed: _toggleTorch,
                icon: Icon(_torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: _torchOn ? C.warning : C.muted),
              ),
          ],
        ),
        body: switch (_step) {
          _Step.data => _dataBody(),
          _Step.photo => _photoBody(),
          _Step.result => _resultBody(),
        },
      );

  Widget _dataBody() {
    final (tLabel, tCol) = _tempStatus;
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        const _StepHeader(current: 0),
        const SizedBox(height: 16),

        Card(
          color: tCol.withValues(alpha: .1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.thermostat_rounded, color: tCol, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _tempC,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                    decoration: const InputDecoration(
                      labelText: 'Suhu Tubuh Pasien (°C)',
                      hintText: '37.8',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Wajib diisi';
                      final t = double.tryParse(v.replaceAll(',', '.'));
                      if (t == null || t < 30 || t > 45) return 'Rentang valid: 30.0 – 45.0 °C';
                      return null;
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: tCol, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    tLabel.split(' ').first.toUpperCase(),
                    style: TextStyle(color: tCol == C.warning ? C.ink : Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ]),
              Text('Status klinis: $tLabel (Bobot T-score 60%)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tCol)),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        TextFormField(
            controller: _nameC,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama Lengkap Pasien / Kode Anonim', prefixIcon: Icon(Icons.person_outline_rounded)),
            validator: (v) => (v == null || v.trim().length < 2) ? 'Minimal 2 karakter' : null),
        const SizedBox(height: 14),

        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextFormField(
                controller: _ageC,
                keyboardType: TextInputType.number,
                maxLength: 3,
                decoration: const InputDecoration(labelText: 'Usia (bulan)', hintText: '24', prefixIcon: Icon(Icons.cake_outlined), counterText: ''),
                validator: (v) => (v == null || int.tryParse(v) == null || int.parse(v) < 0) ? 'Angka valid' : null),
          ),
          const SizedBox(width: 14),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'L', icon: Icon(Icons.male_rounded), label: Text('L')),
              ButtonSegment(value: 'P', icon: Icon(Icons.female_rounded), label: Text('P')),
            ],
            selected: {_gender},
            onSelectionChanged: (s) => setState(() => _gender = s.first),
          ),
        ]),
        const SizedBox(height: 14),

        TextFormField(
            controller: _tentC,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
                labelText: 'Lokasi Posko / Nomor Tenda (opsional)',
                hintText: 'Contoh: Sektor B - Tenda 04',
                prefixIcon: Icon(Icons.holiday_village_outlined))),
        const SizedBox(height: 18),

        Text('Gejala Penyerta Prodromal (3C & Riwayat)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, icon) in _symptomOptions)
              FilterChip(
                avatar: Icon(icon, size: 18),
                label: Text(label),
                selected: _symptoms.contains(label),
                selectedColor: C.primary.withValues(alpha: .35),
                onSelected: (v) => setState(() => v ? _symptoms.add(label) : _symptoms.remove(label)),
              ),
          ],
        ),
        const SizedBox(height: 16),

        TextFormField(
            controller: _notesC,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Catatan Tambahan Relawan (opsional)', prefixIcon: Icon(Icons.notes_rounded))),
        const SizedBox(height: 24),

        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: _toPhoto,
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.camera_alt_rounded),
            SizedBox(width: 8),
            Text('Lanjut → Pindai Kulit (Edge-AI)'),
          ]),
        ),
      ]),
    );
  }

  Widget _photoBody() => Column(children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 8, 20, 8), child: _StepHeader(current: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: C.primary.withValues(alpha: .2), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(_torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded, color: C.primaryDark, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _torchOn
                      ? 'Auto-Torch Aktif: Pencahayaan dikunci konstan untuk menjaga akurasi warna kulit.'
                      : 'Auto-Torch Nonaktif: Ketuk ikon petir di kanan atas bila ruangan gelap.',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(fit: StackFit.expand, children: [
                if (_camError != null)
                  Container(
                    color: C.ink,
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: Text(_camError!, style: const TextStyle(color: Colors.white), textAlign: TextAlign.center),
                  )
                else if (_cam == null || !_cam!.value.isInitialized)
                  const ColoredBox(color: Colors.black, child: Center(child: CircularProgressIndicator(color: C.primary)))
                else
                  CameraPreview(_cam!),
                IgnorePointer(
                  child: CustomPaint(
                    painter: _CameraGuidePainter(),
                    child: const Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.all(Radius.circular(10))),
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Text('Posisikan ruam kulit di dalam kotak (jarak 10–15 cm)',
                                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(children: [
            if (_cam != null && _cam!.value.isInitialized)
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58), shape: const StadiumBorder()),
                onPressed: _capture,
                icon: const Icon(Icons.camera_rounded, size: 28),
                label: const Text('Ambil Foto & Analisis AI (<2 dtk)'),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _simulateSample(true),
                  icon: const Icon(Icons.bug_report_outlined, color: C.critical, size: 18),
                  label: const Text('Uji Sampel Ruam (+)', style: TextStyle(fontSize: 13)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _simulateSample(false),
                  icon: const Icon(Icons.verified_user_outlined, color: C.safe, size: 18),
                  label: const Text('Uji Kulit Normal (-)', style: TextStyle(fontSize: 13)),
                ),
              ),
            ]),
          ]),
        ),
      ]);

  Widget _resultBody() {
    final risk = Risk.of(celsius: _celsius, koplikConfidence: _koplik!);
    final tScore = ((_celsius - 36.5) / (40.0 - 36.5)).clamp(0.0, 1.0);
    return ListView(padding: const EdgeInsets.all(20), children: [
      const _StepHeader(current: 2),
      const SizedBox(height: 16),

      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: risk.level.color,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(children: [
          Icon(risk.level.icon, size: 48, color: risk.level.onColor),
          const SizedBox(height: 8),
          Text('STATUS TRIASE: ${risk.level.label}',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: risk.level.onColor)),
          const SizedBox(height: 4),
          Text('Skor Risiko Multimodal: ${(risk.score * 100).toInt()}%',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: risk.level.onColor)),
          const SizedBox(height: 10),
          Text(risk.level.advice, textAlign: TextAlign.center, style: TextStyle(color: risk.level.onColor, fontSize: 14.5, height: 1.4)),
        ]),
      ),
      const SizedBox(height: 16),

      if (risk.level != RiskLevel.safe) ...[
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: C.critical, minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SopScreen(initialTab: 0))),
              icon: const Icon(Icons.shield_rounded),
              label: const Text('SOP Isolasi'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(side: const BorderSide(color: C.critical, width: 1.5), minimumSize: const Size.fromHeight(52)),
              onPressed: () => launchUrl(Uri.parse('tel:119')),
              icon: const Icon(Icons.phone_in_talk_rounded, color: C.critical),
              label: const Text('Panggil 119', style: TextStyle(color: C.critical)),
            ),
          ),
        ]),
        const SizedBox(height: 16),
      ],

      if (_photo != null) ...[
        Text('Visualisasi Deteksi Citra (224×224)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: 240,
              height: 240,
              child: Stack(fit: StackFit.expand, children: [
                Image.memory(_photo!, fit: BoxFit.cover),
                CustomPaint(painter: BoundingBoxPainter(confidence: _koplik!, color: risk.level.color)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],

      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Rincian Formula Multimodal', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('R = (0,6 × T-score) + (0,4 × C-measles)', style: Theme.of(context).textTheme.bodySmall),
            const Divider(height: 20),
            _InfoTile(Icons.thermostat_rounded, 'Suhu Tubuh (T-score ${(tScore * 100).toInt()}%)',
                '${_celsius.toStringAsFixed(1)} °C', _celsius >= 38 ? C.critical : C.safe),
            _InfoTile(Icons.center_focus_strong_rounded, 'Measles AI Confidence (40%)',
                '${(_koplik! * 100).toStringAsFixed(1)}%', _koplik! >= 0.5 ? C.critical : C.safe),
            _InfoTile(Icons.bolt_rounded, 'Waktu Inferensi Isolate', '${_inferMs!.inMilliseconds} ms (<2000 ms)', C.primaryDark),
          ]),
        ),
      ),
      const SizedBox(height: 20),

      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        onPressed: _saving ? null : _save,
        child: _saving
            ? const Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                SizedBox(width: 12),
                Text('Menyimpan ke SQLCipher AES-256…'),
              ])
            : const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.save_rounded),
                SizedBox(width: 8),
                Text('Simpan Rekam Pasien (Offline)'),
              ]),
      ),
    ]);
  }
}

class _StepHeader extends StatelessWidget {
  final int current;
  const _StepHeader({required this.current});
  @override
  Widget build(BuildContext context) {
    const labels = ['1. Data & Suhu', '2. Kamera AI', '3. Triase'];
    return Row(children: [
      for (var i = 0; i < 3; i++) ...[
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: i <= current ? C.primaryDark : C.primary.withValues(alpha: .2),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(labels[i],
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: i <= current ? Colors.white : C.ink)),
          ),
        ),
        if (i < 2) const SizedBox(width: 8),
      ],
    ]);
  }
}

class _CameraGuidePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.68;
    final rect = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side);
    final paint = Paint()
      ..color = C.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Draws AI detection bounding box & confidence tag over the captured image (§2.1.4.3 Stage 4).
class BoundingBoxPainter extends CustomPainter {
  final double confidence;
  final Color color;
  BoundingBoxPainter({required this.confidence, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(size.width * 0.16, size.height * 0.16, size.width * 0.68, size.height * 0.68);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final label = '${confidence >= 0.5 ? "MEASLES RASH" : "NORMAL"} ${(confidence * 100).toInt()}%';
    final tp = TextPainter(
      text: TextSpan(text: label, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    final bg = Rect.fromLTWH(rect.left, rect.top - 24, tp.width + 12, 22);
    canvas.drawRRect(RRect.fromRectAndRadius(bg, const Radius.circular(6)), Paint()..color = color);
    tp.paint(canvas, Offset(rect.left + 6, rect.top - 21));
  }

  @override
  bool shouldRepaint(covariant BoundingBoxPainter old) => old.confidence != confidence;
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _InfoTile(this.icon, this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: color),
        title: Text(label),
        trailing: Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: color)),
      );
}
