import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// GATT contract shared with firmware/sensacare_scanner.ino — keep in sync.
final serviceUuid = Guid('5e7a0001-6b1d-4c2a-9a51-5e45ac0ca2e1');
final readingUuid = Guid('5e7a0002-6b1d-4c2a-9a51-5e45ac0ca2e1');
const deviceName = 'SENSACARE-SCAN';

/// 8-byte notify packet: float32 LE object °C | uint8 battery % | uint8 fw major | uint8 fw minor | uint8 seq.
class Reading {
  final double celsius;
  final int battery, seq;
  final String firmware;
  const Reading(this.celsius, this.battery, this.firmware, this.seq);

  static Reading? parse(List<int> b) {
    if (b.length != 8) return null; // trust boundary: reject malformed packets
    final t = ByteData.sublistView(Uint8List.fromList(b)).getFloat32(0, Endian.little);
    if (!t.isFinite || t < 20 || t > 45) return null; // outside MLX90614 human-body plausibility
    return Reading(t, b[4].clamp(0, 100), '${b[5]}.${b[6]}', b[7]);
  }
}

enum Link { off, scanning, connecting, connected }

class ScannerState {
  final Link link;
  final Reading? last;
  final int? rssi;
  final bool simulated;
  const ScannerState({this.link = Link.off, this.last, this.rssi, this.simulated = false});
  ScannerState copy({Link? link, Reading? last, int? rssi, bool? simulated}) =>
      ScannerState(link: link ?? this.link, last: last ?? this.last, rssi: rssi ?? this.rssi, simulated: simulated ?? this.simulated);
}

/// Single responsibility: own the BLE link and expose readings as a stream (proposal §2.1.6).
class BleScannerService {
  final _state = StreamController<ScannerState>.broadcast();
  ScannerState current = const ScannerState();
  BluetoothDevice? _dev;
  final _subs = <StreamSubscription>[];
  Timer? _ticker;
  bool _wantConnected = false;

  Stream<ScannerState> get states => _state.stream;
  void _emit(ScannerState s) => _state.add(current = s);

  Future<void> pair() async {
    _wantConnected = true;
    _emit(current.copy(link: Link.scanning, simulated: false));
    final found = Completer<BluetoothDevice>();
    final sub = FlutterBluePlus.scanResults.listen((rs) {
      for (final r in rs) {
        if (!found.isCompleted) found.complete(r.device);
      }
    });
    try {
      await FlutterBluePlus.startScan(withServices: [serviceUuid], withNames: [deviceName], timeout: const Duration(seconds: 12));
      _dev = await found.future.timeout(const Duration(seconds: 12));
    } on TimeoutException {
      _emit(current.copy(link: Link.off));
      rethrow;
    } finally {
      await sub.cancel();
      await FlutterBluePlus.stopScan();
    }
    await _connect();
  }

  Future<void> _connect() async {
    final d = _dev!;
    _emit(current.copy(link: Link.connecting));
    // Android bonds with LE Secure Connections (ECDH) when the firmware demands encrypted characteristics.
    await d.connect(license: License.nonprofit, timeout: const Duration(seconds: 15));
    final svc = (await d.discoverServices()).firstWhere((s) => s.uuid == serviceUuid);
    final ch = svc.characteristics.firstWhere((c) => c.uuid == readingUuid);
    _subs.add(ch.onValueReceived.listen((v) {
      final r = Reading.parse(v);
      if (r != null) _emit(current.copy(last: r));
    }));
    await ch.setNotifyValue(true);
    _subs.add(d.connectionState.listen((s) async {
      if (s == BluetoothConnectionState.disconnected && _wantConnected) {
        _emit(current.copy(link: Link.connecting));
        await Future.delayed(const Duration(seconds: 2));
        try {
          await _clear();
          await _connect(); // auto-reconnect
        } catch (_) {
          _emit(current.copy(link: Link.off));
        }
      }
    }));
    _ticker = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        _emit(current.copy(rssi: await d.readRssi()));
      } catch (_) {}
    });
    _emit(current.copy(link: Link.connected));
  }

  /// Demo mode when no hardware is around: plausible readings so the full flow can be shown.
  void simulate({double base = 37.2}) {
    _wantConnected = false;
    _clear();
    final rnd = Random();
    var seq = 0;
    _emit(ScannerState(link: Link.connected, simulated: true, rssi: -55));
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      _emit(current.copy(last: Reading(base + rnd.nextDouble() * 0.3, 87, '1.0', seq++ & 0xff), rssi: -50 - rnd.nextInt(15)));
    });
  }

  void setSimBase(double c) {
    if (current.simulated) simulate(base: c);
  }

  Future<void> _clear() async {
    _ticker?.cancel();
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  Future<void> disconnect() async {
    _wantConnected = false;
    await _clear();
    await _dev?.disconnect();
    _emit(const ScannerState());
  }
}
