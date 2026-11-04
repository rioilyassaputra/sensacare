// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sensacare/core/risk.dart';
import 'package:sensacare/services/ai.dart';

void main() {
  test('Multimodal risk formula R = 0.6*T + 0.4*C and level thresholds', () {
    final safe = Risk.of(celsius: 36.6, koplikConfidence: 0.1);
    expect(safe.level, RiskLevel.safe);

    final warn = Risk.of(celsius: 38.0, koplikConfidence: 0.55);
    expect(warn.level, RiskLevel.warning);

    final crit = Risk.of(celsius: 39.5, koplikConfidence: 0.9);
    expect(crit.level, RiskLevel.critical);
    expect(crit.score, greaterThanOrEqualTo(0.7));
  });

  test('MeaslesDetector.preprocess center-crops and resizes to 224x224 RGB', () {
    final src = img.Image(width: 320, height: 240);
    final jpg = Uint8List.fromList(img.encodeJpg(src));
    final rgb = MeaslesDetector.preprocess(jpg);
    expect(rgb.length, 224 * 224 * 3);
  });
}
