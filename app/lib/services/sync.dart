import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/db.dart';

/// Offline-first sync: pushes unsynced rows (anonymised) to the Sensacare API with exponential backoff.
/// ponytail: talks to our Node API (which fans out to PostgreSQL); add Firestore SDK only if a
/// realtime multi-device view is actually needed — it costs Firebase project config + ~5MB APK.
class SyncService {
  final String baseUrl;
  final String deviceId;
  int _attempt = 0;
  Timer? _timer;
  SyncService(this.baseUrl, this.deviceId);

  void start() => _schedule(Duration.zero);
  void stop() => _timer?.cancel();

  void _schedule(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, () async {
      final ok = await syncNow();
      _attempt = ok ? 0 : (_attempt + 1).clamp(0, 8);
      // success → poll every 2 min; failure → 5s,10s,20s ... capped at ~21 min
      _schedule(ok ? const Duration(minutes: 2) : Duration(seconds: 5 << _attempt));
    });
  }

  /// Returns true when the queue is empty afterwards.
  Future<bool> syncNow() async {
    if (!AppDb.isOpen) return false;
    try {
      while (true) {
        final batch = await AppDb.unsynced();
        if (batch.isEmpty) return true;
        final res = await http
            .post(Uri.parse('$baseUrl/api/screenings/batch'),
                headers: {'content-type': 'application/json', 'x-device-id': deviceId},
                body: jsonEncode({'items': batch.map((s) => s.toCloud()).toList()}))
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) return false;
        final accepted = (jsonDecode(res.body)['accepted'] as List).cast<String>();
        if (accepted.isEmpty) return false;
        await AppDb.markSynced(accepted);
      }
    } catch (_) {
      return false; // offline or server down — data stays safe in the local queue
    }
  }
}
