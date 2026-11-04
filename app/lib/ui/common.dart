import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/risk.dart';

/// Design system from proposal §2.1.5: primary #46DFB3, therapeutic red #FF5252, Plus Jakarta Sans,
/// ≥14sp text, ≥48dp touch targets, every colour paired with an icon + label (colour-blind safe).
class C {
  static const primary = Color(0xFF46DFB3);
  static const primaryDark = Color(0xFF0E7C66); // AA contrast on white for text/icons
  static const ink = Color(0xFF0F2A2E);
  static const muted = Color(0xFF51666A);
  static const bg = Color(0xFFF4FBF9);
  static const wireframeBg = Color(0xFFA5A5A5);
  static const cardBg = Colors.white;
  static const safe = Color(0xFF1FA67A);
  static const warning = Color(0xFFFFB300);
  static const critical = Color(0xFFFF5252);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.primary, primary: C.primaryDark, surface: Colors.white);
  const big = Size(48, 56);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: C.bg,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontWeight: FontWeight.w800, color: C.ink),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, color: C.ink),
      titleMedium: TextStyle(fontWeight: FontWeight.w700, color: C.ink),
      bodyLarge: TextStyle(fontSize: 16, color: C.ink),
      bodyMedium: TextStyle(fontSize: 14, color: C.ink),
      bodySmall: TextStyle(fontSize: 14, color: C.muted),
      labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(backgroundColor: C.bg, foregroundColor: C.ink, elevation: 0, centerTitle: false,
        titleTextStyle: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 20, fontWeight: FontWeight.w800, color: C.ink)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: big, backgroundColor: C.primaryDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: big,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), side: const BorderSide(color: C.primaryDark, width: 1.5))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0x1A0F2A2E)))),
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );
}

extension LevelUi on RiskLevel {
  Color get color => switch (this) { RiskLevel.safe => C.safe, RiskLevel.warning => C.warning, RiskLevel.critical => C.critical };
  Color get onColor => this == RiskLevel.warning ? C.ink : Colors.white;
  IconData get icon => switch (this) {
        RiskLevel.safe => Icons.check_circle_rounded,
        RiskLevel.warning => Icons.warning_amber_rounded,
        RiskLevel.critical => Icons.emergency_rounded,
      };
  String get label => switch (this) { RiskLevel.safe => 'AMAN', RiskLevel.warning => 'WASPADA', RiskLevel.critical => 'KRITIS' };
  String get advice => switch (this) {
        RiskLevel.safe => 'Tidak ada indikasi kuat campak. Lanjutkan skrining rutin dan edukasi kebersihan.',
        RiskLevel.warning => 'Pantau pasien selama 24 jam. Ukur ulang suhu dan periksa mulut kembali besok.',
        RiskLevel.critical => 'Suspek campak. Isolasi segera dan eskalasi ke tenaga medis terdekat.',
      };
}

/// Colour + icon + text chip, never colour alone.
class LevelChip extends StatelessWidget {
  final RiskLevel level;
  const LevelChip(this.level, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: level.color, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(level.icon, size: 18, color: level.onColor),
          const SizedBox(width: 4),
          Text(level.label, style: TextStyle(color: level.onColor, fontWeight: FontWeight.w800, fontSize: 14)),
        ]),
      );
}

class Logo extends StatelessWidget {
  final double? width;
  final double? height;
  final bool white;
  final double size;
  const Logo({super.key, this.width, this.height, this.white = false, this.size = 88});

  @override
  Widget build(BuildContext context) {
    final assetPath = white ? 'assets/images/logo_sensacare_white.png' : 'assets/images/logo_sensacare.png';
    return Image.asset(
      assetPath,
      width: width ?? (height != null ? null : size * 2.2),
      height: height ?? size,
      fit: BoxFit.contain,
      errorBuilder: (ctx, err, stack) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: white ? Colors.white24 : C.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'SensaCare',
          style: TextStyle(
            color: white ? Colors.white : C.ink,
            fontWeight: FontWeight.w800,
            fontSize: (height ?? size) * 0.45,
          ),
        ),
      ),
    );
  }
}

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(m)));

Future<void> haptic([bool strong = false]) => strong ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
