import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// On-device Koplik's-spots classifier. Contract: uint8 [1,224,224,3] in → float32 [1,2] softmax out
/// (labels.txt order). Normalisation lives inside the model (see ml/train.py).
class KoplikDetector {
  static const size = 224;
  late final Interpreter _interp;
  late final IsolateInterpreter _iso; // inference off the UI thread (proposal §2.1.4 tahap 3)
  late final int _koplikIdx;

  static Future<KoplikDetector> load() async {
    final d = KoplikDetector();
    d._interp = await Interpreter.fromAsset('assets/models/koplik_int8.tflite', options: InterpreterOptions()..threads = 4);
    d._iso = await IsolateInterpreter.create(address: d._interp.address);
    d._koplikIdx = (await rootBundle.loadString('assets/models/labels.txt')).split('\n').indexOf('koplik');
    return d;
  }

  /// Decode + centre-crop + resize to 224×224 RGB bytes. Pure function — runs fine in an isolate.
  static Uint8List preprocess(Uint8List jpeg) {
    final src = img.bakeOrientation(img.decodeImage(jpeg)!);
    final side = src.width < src.height ? src.width : src.height;
    final crop = img.copyCrop(src, x: (src.width - side) ~/ 2, y: (src.height - side) ~/ 2, width: side, height: side);
    final r = img.copyResize(crop, width: size, height: size, interpolation: img.Interpolation.linear);
    return r.getBytes(order: img.ChannelOrder.rgb);
  }

  /// Returns Koplik confidence 0..1 and inference wall time.
  Future<(double, Duration)> infer(Uint8List rgb224) async {
    final out = [List<double>.filled(2, 0)];
    final sw = Stopwatch()..start();
    await _iso.run(rgb224.reshape([1, size, size, 3]), out);
    return (out[0][_koplikIdx], sw.elapsed);
  }

  void close() {
    _iso.close();
    _interp.close();
  }
}
