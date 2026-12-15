import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Frame-exact recorder for the media kit: every [frame] advances the fake clock by exactly 1/30 s (33333 / 33334 us
/// alternating, so 30 frames = 1,000,000 us), pumps, captures the RepaintBoundary at pixel ratio 3 (1080x1920 for a
/// 360x640 logical surface) and pipes the raw RGBA to ffmpeg (H.264, yuv420p, CRF 16, constant 30 fps).
/// Environment: FFMPEG (path of the ffmpeg binary), KIT_OUT (output folder).
class Recorder {
  Recorder(this.t, this.key, this.name, {double? pixelRatio, Set<int> pngFrames = const {}})
      : pixelRatio = pixelRatio ?? double.tryParse(Platform.environment['KIT_PR'] ?? '') ?? 3,
        _png = pngFrames;

  final WidgetTester t;
  final GlobalKey key;
  final String name;
  final double pixelRatio;
  final Set<int> _png;

  int frameCount = 0;
  final List<Map<String, Object>> events = [];
  Process? _ff;
  late final String outDir = Platform.environment['KIT_OUT'] ?? 'build/media_kit';
  late final String pngDir = Platform.environment['KIT_PNG'] ?? 'build/media_kit/png';
  int _us = 0;
  final int _every = int.tryParse(Platform.environment['KIT_EVERY'] ?? '') ?? 0;

  String get mp4Path => '$outDir/$name.mp4';

  Future<void> start() async {
    Directory(outDir).createSync(recursive: true);
    Directory(pngDir).createSync(recursive: true);
    final ff = Platform.environment['FFMPEG']!;
    final w = (360 * pixelRatio).round(), h = (640 * pixelRatio).round();
    _ff = await t.runAsync(() => Process.start(ff, [
          '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${w}x$h', '-framerate', '30', '-i', '-',
          '-vf', 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p',
          '-c:v', 'libx264', '-preset', Platform.environment['KIT_PRESET'] ?? 'medium', '-crf', '16', '-r', '30', '-g', '30', '-movflags', '+faststart',
          '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-color_range', 'tv',
          mp4Path,
        ]));
    _ff!.stderr.listen((d) => stderr.add(d));
    _ff!.stdout.drain<void>();
  }

  /// Marks an event at the next frame to be captured (t = frame / 30).
  void event(String what) => events.add({'frame': frameCount, 't': double.parse((frameCount / 30).toStringAsFixed(3)), 'what': what});

  Future<void> _capture() async {
    await t.runAsync(() async {
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: pixelRatio);
      final raw = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      _ff!.stdin.add(raw.buffer.asUint8List());
      await _ff!.stdin.flush();
      if (_png.contains(frameCount) || (_every > 0 && frameCount % _every == 0)) {
        final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
        File('$pngDir/${name}_f${frameCount.toString().padLeft(4, '0')}.png').writeAsBytesSync(png.buffer.asUint8List());
      }
      img.dispose();
    });
  }

  int _clock = 0;

  Future<void> _pumpOne() async {
    _clock++;
    final next = (_clock * 1000000 / 30).floor();
    final d = next - _us;
    _us = next;
    await t.pump(Duration(microseconds: d));
  }

  /// One captured frame: advance 1/30 s, pump, capture.
  Future<void> frame() async {
    await _pumpOne();
    await _capture();
    frameCount++;
  }

  Future<void> frames(int n) async {
    for (var i = 0; i < n; i++) {
      await frame();
    }
  }

  Future<void> seconds(double s) => frames((s * 30).round());

  /// Time passes at the same 1/30 s cadence but nothing is captured (setup before the first frame).
  Future<void> skip(double s) async {
    for (var i = 0; i < (s * 30).round(); i++) {
      await _pumpOne();
    }
  }

  Future<void> finish() async {
    await t.runAsync(() async {
      await _ff!.stdin.close();
      await _ff!.exitCode;
    });
    final f = File('$outDir/$name.json');
    f.writeAsStringSync(const JsonEncoder.withIndent('  ').convert({'name': name, 'frames': frameCount, 'events': events}));
  }
}
