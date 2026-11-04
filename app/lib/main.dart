import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'core/security.dart';
import 'services/ai.dart';
import 'services/sync.dart';
import 'ui/auth.dart';
import 'ui/common.dart';

/// App-wide services. ponytail: plain singletons + setState — add Riverpod when screens share mutable state.
class App {
  static MeaslesDetector? _detector;
  static Future<MeaslesDetector> detector() async => _detector ??= await MeaslesDetector.load();
  static SyncService? sync;
  static const defaultServer = 'http://10.0.2.2:8080';

  static Future<String> server() async => (await SharedPreferences.getInstance()).getString('server') ?? defaultServer;

  static Future<void> startSync() async {
    final p = await SharedPreferences.getInstance();
    final dev = p.getString('device_id') ?? const Uuid().v4();
    await p.setString('device_id', dev);
    sync?.stop();
    sync = SyncService(await server(), dev)..start();
  }

  static Future<void> lock() async { sync?.stop(); }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SensacareApp());
}

class SensacareApp extends StatelessWidget {
  const SensacareApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sensacare',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: MediaQuery.of(c).textScaler.clamp(minScaleFactor: 1.0)),
          child: child!,
        ),
        home: const SplashScreen(),
      );
}

typedef Sec = Security;
