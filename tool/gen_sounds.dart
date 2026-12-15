// Synthesises the game's short sound effects as 16-bit mono 22050 Hz WAV files
// in assets/sfx/. Run from the project root:
//   dart run tool/gen_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int _sampleRate = 22050;
const double _fadeSec = 0.005; // 5 ms fade-in/out avoids clicks

enum _Wave { sine, triangle, square }

/// One oscillator note. Times are in seconds. [glide] sweeps the pitch
/// geometrically from [freq] to [glide] over [dur]. [decay] is the exponential
/// decay rate (1/s).
class _Tone {
  const _Tone(this.start, this.dur, this.freq, this.glide, this.wave, this.amp,
      this.decay);

  final double start;
  final double dur;
  final double freq;
  final double? glide;
  final _Wave wave;
  final double amp;
  final double decay;
}

/// Seeded white noise through a one-pole low-pass whose cutoff sweeps
/// geometrically from [cutoff] to [cutoffEnd] over [dur] (Hz). Has a 20 ms
/// attack and an exponential [decay] (1/s).
class _Noise {
  const _Noise(this.start, this.dur, this.cutoff, this.cutoffEnd, this.amp,
      this.decay, this.seed);

  final double start;
  final double dur;
  final double cutoff;
  final double cutoffEnd;
  final double amp;
  final double decay;
  final int seed;
}

class _Sound {
  const _Sound(this.name, this.seconds, this.peak, this.tones,
      {this.noises = const []});

  final String name;
  final double seconds;
  final double peak; // normalised peak amplitude, kept <= 0.6
  final List<_Tone> tones;
  final List<_Noise> noises;
}

_Tone _tone(double start, double dur, double freq,
        {double? glide,
        _Wave wave = _Wave.sine,
        double amp = 1,
        double decay = 0}) =>
    _Tone(start, dur, freq, glide, wave, amp, decay);

/// Triangle plus a quiet square, for a brass-like note.
List<_Tone> _brass(double start, double dur, double freq, {double decay = 4}) =>
    [
      _tone(start, dur, freq, wave: _Wave.triangle, amp: 0.6, decay: decay),
      _tone(start, dur, freq, wave: _Wave.square, amp: 0.15, decay: decay),
    ];

/// Triangle lead plus a quieter octave-up sine, for a bright bell-like note.
List<_Tone> _bell(double start, double dur, double freq, {double decay = 6}) =>
    [
      _tone(start, dur, freq, wave: _Wave.triangle, amp: 0.6, decay: decay),
      _tone(start, dur, freq * 2, amp: 0.2, decay: decay + 4),
    ];

/// Eight quickening square blips with octave shimmer, then a high sparkle.
List<_Tone> _cascade() {
  const pitches = [
    1319.0, 1760.0, 1568.0, 2093.0, 1760.0, 2349.0, 2093.0, 2637.0,
  ];
  final tones = <_Tone>[];
  var t = 0.0;
  for (var k = 0; k < pitches.length; k++) {
    tones.add(_tone(t, 0.12, pitches[k],
        wave: _Wave.square, amp: 0.5, decay: 25));
    tones.add(_tone(t, 0.10, pitches[k] * 2, amp: 0.15, decay: 30));
    t += 0.1 * pow(0.85, k);
  }
  tones.add(_tone(0.52, 0.28, 2637, amp: 0.4, decay: 10));
  return tones;
}

final _sounds = <_Sound>[
  // Soft click: quick downward triangle with a faint high sine.
  _Sound('tap', 0.08, 0.35, [
    _tone(0, 0.08, 900, glide: 700, wave: _Wave.triangle, decay: 45),
    _tone(0, 0.05, 1800, amp: 0.3, decay: 80),
  ]),
  // Bright coin blip: two square notes (B5 then E6) with a sine shimmer.
  _Sound('collect', 0.25, 0.55, [
    _tone(0, 0.07, 988, wave: _Wave.square, amp: 0.8, decay: 12),
    _tone(0.07, 0.18, 1319, wave: _Wave.square, amp: 0.8, decay: 14),
    _tone(0.07, 0.18, 2637, amp: 0.2, decay: 18),
  ]),
  // Thud (falling sine) then a rising C5-E5-G5 chime.
  _Sound('build', 0.7, 0.55, [
    _tone(0, 0.35, 140, glide: 55, decay: 9),
    _tone(0.12, 0.5, 523, wave: _Wave.triangle, amp: 0.5, decay: 6),
    _tone(0.22, 0.46, 659, wave: _Wave.triangle, amp: 0.45, decay: 6),
    _tone(0.32, 0.38, 784, wave: _Wave.triangle, amp: 0.4, decay: 7),
  ]),
  // Rising 3-note arpeggio C5-E5-G5 with octave overtones.
  _Sound('upgrade', 0.5, 0.55, [
    _tone(0, 0.24, 523, wave: _Wave.triangle, decay: 8),
    _tone(0.13, 0.24, 659, wave: _Wave.triangle, decay: 8),
    _tone(0.26, 0.24, 784, wave: _Wave.triangle, decay: 8),
    _tone(0, 0.24, 1046, amp: 0.2, decay: 10),
    _tone(0.13, 0.24, 1318, amp: 0.2, decay: 10),
    _tone(0.26, 0.24, 1568, amp: 0.2, decay: 10),
  ]),
  // Sparkly chime: quick high bell notes with a fifth-up partial.
  _Sound('gold', 1.0, 0.5, [
    _tone(0.00, 1.00, 1318.5, amp: 0.6, decay: 8),
    _tone(0.00, 0.40, 1977, amp: 0.15, decay: 16),
    _tone(0.08, 0.92, 1760, amp: 0.6, decay: 8),
    _tone(0.16, 0.84, 2093, amp: 0.6, decay: 8),
    _tone(0.26, 0.74, 2637, amp: 0.6, decay: 8),
    _tone(0.38, 0.62, 2349, amp: 0.6, decay: 8),
    _tone(0.50, 0.50, 3136, amp: 0.6, decay: 8),
    _tone(0.50, 0.25, 4704, amp: 0.15, decay: 14),
  ]),
  // Short fanfare G4-C5-E5-G5 then a held C6.
  _Sound('vip', 0.9, 0.55, [
    ..._brass(0.00, 0.15, 392),
    ..._brass(0.15, 0.15, 523),
    ..._brass(0.30, 0.15, 659),
    ..._brass(0.45, 0.15, 784),
    ..._brass(0.60, 0.30, 1046, decay: 3),
  ]),
  // Coin cascade.
  _Sound('claim', 0.8, 0.55, [
    ..._cascade(),
  ]),
  // Celebratory fanfare: C5-E5-G5-C6 arpeggio, then a held C major chord.
  _Sound('stage', 1.9, 0.55, [
    ..._brass(0.0, 0.20, 523),
    ..._brass(0.2, 0.20, 659),
    ..._brass(0.4, 0.20, 784),
    ..._brass(0.6, 0.35, 1046),
    _tone(1.0, 0.9, 1046, wave: _Wave.triangle, amp: 0.4, decay: 2.5),
    _tone(1.0, 0.9, 1319, wave: _Wave.triangle, amp: 0.4, decay: 2.5),
    _tone(1.0, 0.9, 1568, wave: _Wave.triangle, amp: 0.4, decay: 2.5),
    _tone(1.3, 0.6, 2093, amp: 0.3, decay: 6),
  ]),
  // Soft low buzz: falling triangle plus a quiet low square.
  _Sound('error', 0.25, 0.45, [
    _tone(0, 0.25, 180, glide: 150, wave: _Wave.triangle, amp: 0.6, decay: 4),
    _tone(0, 0.25, 90, wave: _Wave.square, amp: 0.2, decay: 5),
  ]),
  // Rising blip for combo steps.
  _Sound('combo', 0.15, 0.5, [
    _tone(0, 0.15, 600, glide: 1400, wave: _Wave.triangle, amp: 0.6, decay: 8),
    _tone(0, 0.15, 1200, glide: 2800, amp: 0.25, decay: 10),
  ]),
  // Soft paper flip: a short noise swish, bright at the start and falling.
  _Sound('page', 0.25, 0.35, [], noises: [
    _Noise(0, 0.25, 7000, 1200, 1, 14, 1),
  ]),
  // Bright rising jingle C5-E5-G5-C6, then a sparkle of high bell notes.
  _Sound('achievement', 1.1, 0.55, [
    ..._bell(0.00, 0.22, 523),
    ..._bell(0.13, 0.22, 659),
    ..._bell(0.26, 0.22, 784),
    ..._bell(0.39, 0.70, 1046, decay: 3),
    _tone(0.55, 0.20, 2093, glide: 2637, amp: 0.25, decay: 12),
    _tone(0.65, 0.20, 2637, glide: 3136, amp: 0.25, decay: 12),
    _tone(0.75, 0.20, 3136, glide: 4186, amp: 0.25, decay: 12),
    _tone(0.85, 0.25, 4186, amp: 0.2, decay: 14),
  ]),
  // Rising glissando C5 up to G6, a detuned copy for beating shimmer, then
  // a short bright chord.
  _Sound('milestone', 0.8, 0.5, [
    _tone(0.00, 0.60, 523, glide: 1568, wave: _Wave.triangle, amp: 0.6,
        decay: 2),
    _tone(0.00, 0.60, 529, glide: 1576, wave: _Wave.triangle, amp: 0.3,
        decay: 2),
    _tone(0.00, 0.60, 1046, glide: 3136, amp: 0.15, decay: 3),
    _tone(0.60, 0.20, 2093, amp: 0.45, decay: 9),
    _tone(0.60, 0.20, 2637, amp: 0.3, decay: 9),
    _tone(0.60, 0.20, 3136, amp: 0.2, decay: 12),
  ]),
  // Round 9 moment cues. Stamp: a soft wooden thud with a small bell on top (medium celebration, 0.3 s).
  _Sound('stamp', 0.3, 0.5, [
    _tone(0, 0.18, 220, glide: 90, decay: 14),
    _tone(0.06, 0.24, 1046, wave: _Wave.triangle, amp: 0.35, decay: 10),
    _tone(0.06, 0.2, 1568, amp: 0.15, decay: 14),
  ]),
  // Fanfare: warm rising chord swell with a bell sparkle on the top (big celebration, 1.5 s).
  _Sound('fanfare', 1.5, 0.55, [
    ..._brass(0.00, 0.22, 392),
    ..._brass(0.18, 0.22, 523),
    ..._brass(0.36, 0.22, 659),
    _tone(0.54, 0.95, 523, wave: _Wave.triangle, amp: 0.5, decay: 2.2),
    _tone(0.54, 0.95, 659, wave: _Wave.triangle, amp: 0.5, decay: 2.2),
    _tone(0.54, 0.95, 784, wave: _Wave.triangle, amp: 0.5, decay: 2.2),
    _tone(0.54, 0.95, 1046, amp: 0.2, decay: 3),
    _tone(0.80, 0.5, 2093, amp: 0.25, decay: 7),
    _tone(0.95, 0.5, 2637, amp: 0.2, decay: 8),
  ]),
  // Deny: a gentle double bonk (an unaffordable tap; kind, not a buzz), 0.2 s.
  _Sound('deny', 0.2, 0.4, [
    _tone(0, 0.09, 330, glide: 260, wave: _Wave.triangle, decay: 18),
    _tone(0.09, 0.11, 262, glide: 200, wave: _Wave.triangle, decay: 18),
  ]),
];

double _osc(_Wave w, double phase) {
  final f = phase - phase.floorToDouble(); // position within one cycle, 0..1
  return switch (w) {
    _Wave.sine => sin(2 * pi * f),
    _Wave.triangle => f < 0.5 ? 4 * f - 1 : 3 - 4 * f,
    _Wave.square => f < 0.5 ? 1.0 : -1.0,
  };
}

Float64List _render(_Sound s) {
  final n = (s.seconds * _sampleRate).round();
  final out = Float64List(n);
  final fadeN = (_fadeSec * _sampleRate).round();

  for (final t in s.tones) {
    final start = (t.start * _sampleRate).round();
    final len = (t.dur * _sampleRate).round();
    var phase = 0.0;
    for (var i = 0; i < len && start + i < n; i++) {
      final freq = t.glide == null
          ? t.freq
          : t.freq * pow(t.glide! / t.freq, i / len).toDouble();
      phase += freq / _sampleRate;
      var env = exp(-t.decay * i / _sampleRate);
      if (i < fadeN) env *= i / fadeN;
      if (len - 1 - i < fadeN) env *= (len - 1 - i) / fadeN;
      out[start + i] += _osc(t.wave, phase) * t.amp * env;
    }
  }

  for (final nz in s.noises) {
    _addNoise(out, nz);
  }

  // Fade the clip edges too, so nothing starts or stops abruptly.
  for (var i = 0; i < fadeN && i < n; i++) {
    final g = i / fadeN;
    out[i] *= g;
    out[n - 1 - i] *= g;
  }
  return out;
}

/// Adds one noise burst into [out]. Each sample is a seeded random value run
/// through a one-pole low-pass that is re-tuned as the burst goes on.
void _addNoise(Float64List out, _Noise nz) {
  final rng = Random(nz.seed);
  final start = (nz.start * _sampleRate).round();
  final len = (nz.dur * _sampleRate).round();
  final attackN = (0.02 * _sampleRate).round();
  var y = 0.0;
  for (var i = 0; i < len && start + i < out.length; i++) {
    final cutoff =
        nz.cutoff * pow(nz.cutoffEnd / nz.cutoff, i / len).toDouble();
    final a = 1 - exp(-2 * pi * cutoff / _sampleRate);
    y += a * (rng.nextDouble() * 2 - 1 - y);
    var env = exp(-nz.decay * i / _sampleRate);
    if (i < attackN) env *= i / attackN;
    out[start + i] += y * nz.amp * env;
  }
}

void _normalize(Float64List buf, double peak) {
  var maxAbs = 0.0;
  for (final v in buf) {
    maxAbs = max(maxAbs, v.abs());
  }
  if (maxAbs == 0) return;
  final g = peak / maxAbs;
  for (var i = 0; i < buf.length; i++) {
    buf[i] *= g;
  }
}

Uint8List _wav(Float64List samples) {
  final dataLen = samples.length * 2;
  final bd = ByteData(44 + dataLen);

  void ascii(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      bd.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bd.setUint32(4, 36 + dataLen, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bd.setUint32(16, 16, Endian.little); // fmt chunk size
  bd.setUint16(20, 1, Endian.little); // PCM
  bd.setUint16(22, 1, Endian.little); // mono
  bd.setUint32(24, _sampleRate, Endian.little);
  bd.setUint32(28, _sampleRate * 2, Endian.little); // byte rate
  bd.setUint16(32, 2, Endian.little); // block align
  bd.setUint16(34, 16, Endian.little); // bits per sample
  ascii(36, 'data');
  bd.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = max(-32768, min(32767, (samples[i] * 32767).round()));
    bd.setInt16(44 + i * 2, v, Endian.little);
  }
  return bd.buffer.asUint8List();
}

void main() {
  final dir = Directory('assets/sfx')..createSync(recursive: true);
  for (final s in _sounds) {
    final samples = _render(s);
    _normalize(samples, s.peak);
    final file = File('${dir.path}/${s.name}.wav');
    file.writeAsBytesSync(_wav(samples));
    stdout.writeln('${file.path}: ${samples.length} samples, '
        '${(samples.length / _sampleRate).toStringAsFixed(2)} s');
  }
}
