import 'dart:io';
import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/risk.dart';
import '../data/db.dart';
import '../main.dart';
import '../services/ai.dart';
import '../services/ble.dart';
import 'common.dart';
import 'home.dart';

enum _Step { temp, photo, result }

/// Scan flow (proposal flowchart p16): suhu → foto → AI → triase.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanState();
}

class _ScanState extends State<ScanScreen> with WidgetsBindingObserver {
  _Step _step = _Step.temp;
  // ── step 1: temperature ──
  Reading? _reading;
  late final StreamSubscription _bleSub;
  final _nameC = TextEditingController(), _ageC = TextEditingController(), _notesC = TextEditingController();
  String _gender = 'L';
  final _form = GlobalKey<FormState>();
  // ── step 2: photo ──
  CameraController? _cam;
  Uint8List? _photo;
  // ── step 3: result ──
  double? _koplik;
  Duration? _inferMs;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bleSub = App.ble.states.listen((s) {
      if (mounted && _step == _Step.temp && s.last != null) setState(() => _reading = s.last);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bleSub.cancel();
    _cam?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) _cam?.dispose();
  }

  // ── step transitions ──
  Future<void> _toPhoto() async {
    if (!_form.currentState!.validate()) return;
    if (_reading == null) {
      toast(context, 'Hubungkan scanner suhu terlebih dahulu');
      return;
    }
    setState(() => _step = _Step.photo);
    final cams = await availableCameras();
    _cam = CameraController(cams.first, ResolutionPreset.high, enableAudio: false);
    await _cam!.initialize();
    if (mounted) setState(() {});
  }

  Future<void> _capture() async {
    final xf = await _cam!.takePicture();
    final bytes = await File(xf.path).readAsBytes();
    _cam!.dispose();
    _cam = null;
    setState(() => _photo = bytes);
    await _infer();
  }

  Future<void> _infer() async {
    final det = await App.detector();
    final rgb = KoplikDetector.preprocess(_photo!);
    final (conf, dur) = await det.infer(rgb);
    setState(() {
      _koplik = conf;
      _inferMs = dur;
      _step = _Step.result;
    });
    await haptic(true);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    // Save scan image to app documents
    String? imgPath;
    if (_photo != null) {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/scans');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      imgPath = '${dir.path}/${const Uuid().v4()}.jpg';
      await File(imgPath).writeAsBytes(_photo!);
    }
    // Geolocation (best effort)
    double? lat, lng;
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
          final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 5)));
          lat = p.latitude;
          lng = p.longitude;
        }
      }
    } catch (_) {} // location is best-effort, never blocks a save

    final risk = Risk.of(celsius: _reading!.celsius, koplikConfidence: _koplik!);
    final s = Screening(
      id: const Uuid().v4(),
      at: DateTime.now(),
      patientName: _nameC.text.trim(),
      gender: _gender,
      ageMonths: int.parse(_ageC.text.trim()),
      celsius: _reading!.celsius,
      koplik: _koplik!,
      score: risk.score,
      level: risk.level,
      notes: _notesC.text.trim(),
      lat: lat,
      lng: lng,
      imagePath: imgPath,
    );
    await AppDb.save(s);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultDetailScreen(s)));
  }

  // ── build ──
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(['1. Suhu & Data', '2. Foto Mulut', '3. Hasil'][_step.index]),
          leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        ),
        body: switch (_step) {
          _Step.temp => _tempBody(),
          _Step.photo => _photoBody(),
          _Step.result => _resultBody(),
        },
      );

  Widget _tempBody() => Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          // BLE status
          StreamBuilder<ScannerState>(
            stream: App.ble.states,
            initialData: App.ble.current,
            builder: (_, snap) {
              final st = snap.data ?? const ScannerState();
              return Card(
                color: st.link == Link.connected ? C.safe.withValues(alpha: .1) : null,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      Icon(
                          st.link == Link.connected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_searching_rounded,
                          color: st.link == Link.connected ? C.safe : C.muted),
                      const SizedBox(width: 12),
                      Text(switch (st.link) {
                        Link.off => 'Scanner tidak terhubung',
                        Link.scanning => 'Mencari scanner…',
                        Link.connecting => 'Menghubungkan…',
                        Link.connected => st.simulated ? 'Mode simulasi' : 'Scanner terhubung',
                      }),
                      const Spacer(),
                      if (st.link == Link.off) ...[
                        TextButton(onPressed: () => App.ble.simulate(), child: const Text('Demo')),
                        const SizedBox(width: 4),
                        FilledButton.tonal(onPressed: () => App.ble.pair().catchError((e) { if (mounted) toast(context, 'Scanner tidak ditemukan'); }), child: const Text('Hubungkan')),
                      ],
                    ]),
                    if (st.last != null) ...[
                      const SizedBox(height: 12),
                      Text('${st.last!.celsius.toStringAsFixed(1)} °C',
                          style: TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: st.last!.celsius > 38 ? C.critical : C.ink)),
                      if (st.rssi != null) Text('Sinyal: ${st.rssi} dBm • Baterai: ${st.last!.battery}%', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
              controller: _nameC, textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama pasien', prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Wajib diisi' : null),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextFormField(
                  controller: _ageC, keyboardType: TextInputType.number, maxLength: 3,
                  decoration: const InputDecoration(labelText: 'Usia (bulan)', prefixIcon: Icon(Icons.cake_outlined)),
                  validator: (v) => (v == null || int.tryParse(v) == null || int.parse(v) < 0) ? 'Angka valid' : null),
            ),
            const SizedBox(width: 14),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'L', label: Text('L')), ButtonSegment(value: 'P', label: Text('P'))],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
          ]),
          const SizedBox(height: 14),
          TextFormField(
              controller: _notesC, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)', prefixIcon: Icon(Icons.notes_rounded))),
          const SizedBox(height: 28),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: _toPhoto,
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.camera_alt_rounded), SizedBox(width: 8), Text('Lanjut → Foto Mulut')]),
          ),
        ]),
      );

  Widget _photoBody() {
    if (_cam == null || !_cam!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(children: [
      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(18), child: CameraPreview(_cam!))),
      Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const Text('Arahkan kamera ke rongga mulut pasien. Pastikan pencahayaan cukup.', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(200, 64), shape: const StadiumBorder()),
            onPressed: _capture,
            child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.camera_rounded, size: 28), SizedBox(width: 8), Text('Ambil Foto')]),
          ),
        ]),
      ),
    ]);
  }

  Widget _resultBody() {
    final risk = Risk.of(celsius: _reading!.celsius, koplikConfidence: _koplik!);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Center(child: LevelChip(risk.level)),
      const SizedBox(height: 16),
      Center(child: Text('Skor Risiko: ${(risk.score * 100).toInt()}%', style: Theme.of(context).textTheme.headlineMedium)),
      const SizedBox(height: 12),
      Card(
        color: risk.level.color.withValues(alpha: .1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(risk.level.icon, color: risk.level.color, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(risk.level.advice, style: Theme.of(context).textTheme.bodyLarge)),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      Text('Detail', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      _InfoTile(Icons.thermostat_rounded, 'Suhu', '${_reading!.celsius.toStringAsFixed(1)} °C', _reading!.celsius > 38 ? C.critical : C.safe),
      _InfoTile(Icons.center_focus_strong_rounded, 'Koplik confidence', '${(_koplik! * 100).toInt()}%', _koplik! > 0.5 ? C.critical : C.safe),
      _InfoTile(Icons.timer_outlined, 'Inferensi', '${_inferMs!.inMilliseconds} ms', C.muted),
      const SizedBox(height: 24),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        onPressed: _saving ? null : _save,
        child: _saving
            ? const Row(mainAxisSize: MainAxisSize.min, children: [SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)), SizedBox(width: 12), Text('Menyimpan…')])
            : const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.save_rounded), SizedBox(width: 8), Text('Simpan Hasil')]),
      ),
    ]);
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _InfoTile(this.icon, this.label, this.value, this.color);
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: color),
        title: Text(label),
        trailing: Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: color)),
      );
}
