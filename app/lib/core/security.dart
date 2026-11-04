import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/db.dart';

/// PIN → SQLCipher key via PBKDF2-SHA256 (100k iterations). 5 wrong PINs → key material + DB wiped.
class Security {
  static const maxAttempts = 5;
  static const _salt = 'salt', _fails = 'fails', _officer = 'officer';

  static Future<String> _derive(String pin, List<int> salt) => Isolate.run(() async {
        final k = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 100000, bits: 256)
            .deriveKey(secretKey: SecretKey(utf8.encode(pin)), nonce: salt);
        return (await k.extractBytes()).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      });

  static Future<bool> registered() async => (await SharedPreferences.getInstance()).containsKey(_salt);
  static Future<String?> officer() async => (await SharedPreferences.getInstance()).getString(_officer);
  static Future<int> remaining() async => maxAttempts - ((await SharedPreferences.getInstance()).getInt(_fails) ?? 0);

  static Future<void> register(String officer, String pin) async {
    final p = await SharedPreferences.getInstance();
    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    await AppDb.destroy(); // fresh registration = fresh encrypted store
    await AppDb.open(await _derive(pin, salt));
    await p.setString(_salt, base64Encode(salt));
    await p.setString(_officer, officer);
    await p.setInt(_fails, 0);
  }

  /// Returns null on success, otherwise an error message for the UI.
  static Future<String?> unlock(String pin) async {
    final p = await SharedPreferences.getInstance();
    final salt = base64Decode(p.getString(_salt)!);
    try {
      await AppDb.open(await _derive(pin, salt)); // wrong key → SQLCipher throws "file is not a database"
      await p.setInt(_fails, 0);
      return null;
    } on Exception {
      final fails = (p.getInt(_fails) ?? 0) + 1;
      if (fails >= maxAttempts) {
        await wipe();
        return 'PIN salah $maxAttempts kali. Kunci & data lokal dihapus demi keamanan.';
      }
      await p.setInt(_fails, fails);
      return 'PIN salah. Sisa percobaan: ${maxAttempts - fails}';
    }
  }

  static Future<void> wipe() async {
    await AppDb.destroy();
    await (await SharedPreferences.getInstance()).clear();
    final imgs = Directory('${(await AppDb.dir()).path}/scans');
    if (imgs.existsSync()) imgs.deleteSync(recursive: true);
  }
}
