import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// On-device measles skin rash classifier. Contract: uint8 [1,224,224,3] in -> float32 [1,2] softmax out
/// (labels.txt order: measles, normal). Normalisation lives inside the model (MobileNetV2 preprocessing).
class MeaslesDetector {
  static const size = 224;
  late final Interpreter _interp;
  late final IsolateInterpreter _iso; // inference off the UI thread
  late final int _measlesIdx;

  static Future<MeaslesDetector> load() async {
    final d = MeaslesDetector();
    d._interp = await Interpreter.fromAsset('assets/models/measles_int8.tflite', options: InterpreterOptions()..threads = 4);
    d._iso = await IsolateInterpreter.create(address: d._interp.address);
    d._measlesIdx = (await rootBundle.loadString('assets/models/labels.txt')).split('\n').indexOf('measles');
    return d;
  }

  /// Decode + centre-crop + resize to 224x224 RGB bytes.
  static Uint8List preprocess(Uint8List jpeg) {
    final src = img.bakeOrientation(img.decodeImage(jpeg)!);
    final side = src.width < src.height ? src.width : src.height;
    final crop = img.copyCrop(src, x: (src.width - side) ~/ 2, y: (src.height - side) ~/ 2, width: side, height: side);
    final r = img.copyResize(crop, width: size, height: size, interpolation: img.Interpolation.linear);
    return r.getBytes(order: img.ChannelOrder.rgb);
  }

  /// Returns measles confidence 0..1 and inference wall time.
  Future<(double, Duration)> infer(Uint8List rgb224) async {
    final out = [List<double>.filled(2, 0)];
    final sw = Stopwatch()..start();
    await _iso.run(rgb224.reshape([1, size, size, 3]), out);
    return (out[0][_measlesIdx], sw.elapsed);
  }

  void close() {
    _iso.close();
    _interp.close();
  }
}
