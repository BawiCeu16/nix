import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';

class _WorkerRequest {
  final int id;
  final dynamic Function(dynamic) fn;
  final dynamic arg;

  const _WorkerRequest(this.id, this.fn, this.arg);
}

class _WorkerResponse {
  final int id;
  final Object? result;
  final Object? error;

  const _WorkerResponse(this.id, {this.result, this.error});
}

void _workerEntryPoint(SendPort mainSendPort) {
  final workerReceivePort = ReceivePort();
  mainSendPort.send(workerReceivePort.sendPort);

  workerReceivePort.listen((message) {
    if (message is _WorkerRequest) {
      try {
        final output = message.fn(message.arg);
        mainSendPort.send(_WorkerResponse(message.id, result: output));
      } catch (e) {
        mainSendPort.send(_WorkerResponse(message.id, error: e));
      }
    }
  });
}

/// Pure-Dart vibrant dominant ARGB seed color extractor running on RGBA pixel bytes.
///
/// Designed for parallel execution on a background [Isolate].
int? quantizeSeedArgbFromRgba(Uint8List rgbaBytes) {
  final pixelCount = rgbaBytes.length ~/ 4;
  if (pixelCount <= 0) return null;

  // Quantize into 36 hue bins (10-degree buckets) plus a neutral fallback sum.
  final binScores = List<double>.filled(36, 0.0);
  final binR = List<double>.filled(36, 0.0);
  final binG = List<double>.filled(36, 0.0);
  final binB = List<double>.filled(36, 0.0);

  double neutralR = 0;
  double neutralG = 0;
  double neutralB = 0;
  double neutralWeight = 0;

  final int stride = pixelCount > 2400 ? (pixelCount ~/ 2400) : 1;
  for (int i = 0; i < pixelCount; i += stride) {
    final int offset = i * 4;
    final int a = rgbaBytes[offset + 3];
    if (a < 128) continue;

    final int r = rgbaBytes[offset];
    final int g = rgbaBytes[offset + 1];
    final int b = rgbaBytes[offset + 2];

    final double rn = r / 255.0;
    final double gn = g / 255.0;
    final double bn = b / 255.0;

    final double maxC = rn > gn ? (rn > bn ? rn : bn) : (gn > bn ? gn : bn);
    final double minC = rn < gn ? (rn < bn ? rn : bn) : (gn < bn ? gn : bn);
    final double delta = maxC - minC;
    final double l = (maxC + minC) * 0.5;
    final double s = delta <= 1e-5
        ? 0.0
        : delta / (1.0 - (2.0 * l - 1.0).abs());

    // Favor well-saturated, non-clipped colors while keeping gentle fallback pixels.
    if (s < 0.14 || l < 0.08 || l > 0.92) {
      final w = (1.0 - (l - 0.5).abs() * 1.4).clamp(0.1, 1.0);
      neutralWeight += w;
      neutralR += r * w;
      neutralG += g * w;
      neutralB += b * w;
      continue;
    }

    double hue;
    if (maxC == rn) {
      hue = ((gn - bn) / delta) % 6.0;
    } else if (maxC == gn) {
      hue = ((bn - rn) / delta) + 2.0;
    } else {
      hue = ((rn - gn) / delta) + 4.0;
    }
    hue *= 60.0;
    if (hue < 0) hue += 360.0;

    final int bin = ((hue / 10.0).floor()) % 36;
    final double midLumBias = 1.0 - (l - 0.52).abs() * 0.85;
    final double weight = (0.35 + s * 2.2) * midLumBias.clamp(0.25, 1.0);

    binScores[bin] += weight;
    binR[bin] += r * weight;
    binG[bin] += g * weight;
    binB[bin] += b * weight;
  }

  int bestBin = -1;
  double bestScore = 0.0;
  for (int b = 0; b < 36; b++) {
    if (binScores[b] > bestScore) {
      bestScore = binScores[b];
      bestBin = b;
    }
  }

  if (bestBin != -1 && bestScore > 0.0) {
    final int r = (binR[bestBin] / bestScore).round().clamp(0, 255);
    final int g = (binG[bestBin] / bestScore).round().clamp(0, 255);
    final int b = (binB[bestBin] / bestScore).round().clamp(0, 255);
    return (0xFF << 24) | (r << 16) | (g << 8) | b;
  }

  if (neutralWeight > 0.0) {
    final int r = (neutralR / neutralWeight).round().clamp(0, 255);
    final int g = (neutralG / neutralWeight).round().clamp(0, 255);
    final int b = (neutralB / neutralWeight).round().clamp(0, 255);
    return (0xFF << 24) | (r << 16) | (g << 8) | b;
  }

  return null;
}

/// Persistent parallel worker isolate pool for heavy CPU work (library parsing,
/// LRC/JSON processing, and artwork palette quantization) off the UI thread.
class BackgroundWorker {
  BackgroundWorker._();

  static final bool _isTestEnv = Platform.environment.containsKey(
    'FLUTTER_TEST',
  );

  static Isolate? _isolate;
  static SendPort? _sendPort;
  static ReceivePort? _receivePort;
  static Future<SendPort>? _spawnFuture;
  static int _nextRequestId = 1;
  static final Map<int, Completer<dynamic>> _pending = {};

  static Future<SendPort> _ensureWorker() {
    if (_sendPort != null) return Future.value(_sendPort!);
    if (_spawnFuture != null) return _spawnFuture!;

    final readyCompleter = Completer<SendPort>();
    _spawnFuture = readyCompleter.future;

    final receivePort = ReceivePort();
    _receivePort = receivePort;

    receivePort.listen((message) {
      if (message is SendPort) {
        _sendPort = message;
        if (!readyCompleter.isCompleted) {
          readyCompleter.complete(message);
        }
      } else if (message is _WorkerResponse) {
        final completer = _pending.remove(message.id);
        if (completer != null && !completer.isCompleted) {
          if (message.error != null) {
            completer.completeError(message.error!);
          } else {
            completer.complete(message.result);
          }
        }
      }
    });

    Isolate.spawn(
          _workerEntryPoint,
          receivePort.sendPort,
          debugName: 'NixBackgroundWorker',
        )
        .then((isolate) {
          _isolate = isolate;
        })
        .catchError((Object error, StackTrace stack) {
          _spawnFuture = null;
          _receivePort?.close();
          _receivePort = null;
          if (!readyCompleter.isCompleted) {
            readyCompleter.completeError(error, stack);
          }
        });

    return _spawnFuture!;
  }

  /// Executes a top-level or static function [task] with [message] in a
  /// persistent background isolate (falling back inline in Web/test runners).
  static Future<R> run<Q, R>(R Function(Q message) task, Q message) async {
    if (kIsWeb || _isTestEnv) {
      return task(message);
    }

    try {
      final port = await _ensureWorker();
      final int id = _nextRequestId++;
      final completer = Completer<dynamic>();
      _pending[id] = completer;

      port.send(_WorkerRequest(id, (dynamic arg) => task(arg as Q), message));
      final result = await completer.future;
      return result as R;
    } catch (_) {
      return compute(task, message);
    }
  }

  /// Decodes compressed image [bytes] at low resolution using the engine codec
  /// and extracts its vibrant dominant seed color ARGB int in the background isolate.
  static Future<int?> extractSeedArgbFromEncodedBytes(Uint8List bytes) async {
    if (kIsWeb || _isTestEnv || bytes.isEmpty) {
      return null;
    }

    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 48,
        targetHeight: 48,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (byteData == null) return null;

      final rgbaBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      return await run(quantizeSeedArgbFromRgba, rgbaBytes);
    } catch (_) {
      return null;
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  /// Disposes the persistent worker isolate cleanly (e.g., on app teardown).
  static void dispose() {
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(StateError('BackgroundWorker disposed'));
      }
    }
    _pending.clear();
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _sendPort = null;
    _spawnFuture = null;
    _receivePort?.close();
    _receivePort = null;
  }
}

