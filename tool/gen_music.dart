// Synthesises the game's looping background music as 16-bit mono 11025 Hz WAV
// files in assets/music/. Run from the project root:
//   dart run tool/gen_music.dart
//
// Both tracks are original, written below as note data (beat, length in beats,
// MIDI note). Every note is rendered into a circular buffer, so the tail of a
// note that runs past the end of the loop wraps around to the start: the loop
// point is seamless by construction (no click, no gap). Run with --check to
// also print the loop-seam jump of each track.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int _sr = 11025;

double _hz(num midi) => 440.0 * pow(2, (midi - 69) / 12);

class _Note {
  const _Note(this.beat, this.len, this.midi);
  final double beat;
  final double len;
  final int midi;
}

/// A voice: sine fundamental + [h2] second and [h3] third partial.
void _voice(Float64List buf, double start, double dur, double freq, double amp,
    {double attack = 0.02,
    double release = 0.25,
    double decay = 0,
    double h2 = 0,
    double h3 = 0}) {
  final n = buf.length;
  final total = dur + release;
  final len = (total * _sr).round();
  final s0 = (start * _sr).round();
  for (var i = 0; i < len; i++) {
    final t = i / _sr;
    var env = t < attack ? t / attack : 1.0;
    if (decay > 0) env *= exp(-decay * t);
    if (t > dur) env *= 1 - (t - dur) / release;
    if (env <= 0) continue;
    final p = 2 * pi * freq * t;
    final v = sin(p) + h2 * sin(2 * p) + h3 * sin(3 * p);
    buf[(s0 + i) % n] += amp * env * v;
  }
}

/// Wrapped echo: [taps] are (delay seconds, gain).
Float64List _echo(Float64List x, List<(double, double)> taps) {
  final n = x.length;
  final y = Float64List.fromList(x);
  for (final (d, g) in taps) {
    final k = (d * _sr).round();
    for (var i = 0; i < n; i++) {
      y[(i + k) % n] += g * x[i];
    }
  }
  return y;
}

class _Track {
  const _Track(this.name, this.bpm, this.bars, this.chords, this.melody,
      this.bass, this.pad, this.arp, this.stab);
  final String name;
  final double bpm;
  final int bars;
  final List<List<int>> chords; // per bar: chord tones (MIDI)
  final List<_Note> melody; // beats counted from the loop start
  final List<int> bass; // per bar root (MIDI)
  final double pad; // pad gain
  final double arp; // arpeggio gain (0 = none)
  final double stab; // offbeat chord stab gain (0 = none)
}

List<_Note> _bars(List<List<(double, double, int)>> perBar, {int shift = 0, int from = 0, int to = 1 << 30, int offset = 0}) {
  final out = <_Note>[];
  for (var b = 0; b < perBar.length; b++) {
    if (b < from || b >= to) continue;
    for (final (beat, len, m) in perBar[b]) {
      out.add(_Note((b + offset) * 4 + beat, len, m + shift));
    }
  }
  return out;
}

// ---- calm daytime theme: C major / pentatonic, 80 bpm, 10 bars = 30 s -------
const _calmChords = <List<int>>[
  [60, 64, 67], [57, 60, 64], [57, 60, 65], [59, 62, 67], //  C  Am F  G
  [60, 64, 67], [57, 60, 64], [57, 62, 65], [59, 62, 67], //  C  Am Dm G
  [57, 60, 65], [59, 62, 67], //                              F  G -> back to C
];
const _calmBass = [36, 33, 41, 43, 36, 33, 38, 43, 41, 43];
const _calmMelody = <List<(double, double, int)>>[
  [(0, 1.5, 76), (1.5, 0.5, 74), (2, 2, 72)],
  [(0, 1, 69), (1, 1, 72), (2, 1.5, 76), (3.5, 0.5, 74)],
  [(0, 2, 72), (2, 1, 69), (3, 1, 72)],
  [(0, 1.5, 74), (1.5, 0.5, 79), (2, 2, 76)],
  [(0, 1, 79), (1, 1, 76), (2, 1, 74), (3, 1, 76)],
  [(0, 1.5, 81), (1.5, 0.5, 79), (2, 2, 76)],
  [(0, 1, 74), (1, 1, 77), (2, 1.5, 81), (3.5, 0.5, 79)],
  [(0, 2, 79), (2, 1, 76), (3, 1, 74)],
  [(0, 1, 72), (1, 1, 69), (2, 2, 72)],
  [(0, 2, 74), (2, 1, 71), (3, 1, 74)],
];

// ---- emergency theme: A minor, 120 bpm, 16 bars = 32 s ----------------------
const _emChordsBase = <List<int>>[
  [57, 60, 64], [57, 60, 65], [57, 62, 65], [56, 59, 64], //  Am F Dm E
];
const _emBassBase = [33, 29, 38, 40];
const _emMelodyBase = <List<(double, double, int)>>[
  [(0, 0.5, 81), (0.5, 0.5, 81), (1, 1, 84), (2, 0.5, 83), (2.5, 0.5, 81), (3, 1, 79)],
  [(0, 0.5, 77), (0.5, 0.5, 77), (1, 1, 81), (2, 0.5, 79), (2.5, 0.5, 77), (3, 1, 76)],
  [(0, 0.5, 74), (0.5, 0.5, 77), (1, 1, 81), (2, 2, 79)],
  [(0, 0.5, 76), (0.5, 0.5, 80), (1, 0.5, 83), (1.5, 0.5, 80), (2, 2, 76)],
];

_Track _calm() => _Track('calm', 80, 10, _calmChords, _bars(_calmMelody), _calmBass, 0.30, 0.16, 0);

_Track _emergency() {
  final chords = <List<int>>[];
  final bass = <int>[];
  final melody = <_Note>[];
  for (var phrase = 0; phrase < 4; phrase++) {
    chords.addAll(_emChordsBase);
    bass.addAll(_emBassBase);
    // phrase 0: rhythm only; 1 and 3: lead; 2: lead an octave up
    if (phrase == 1 || phrase == 3) melody.addAll(_bars(_emMelodyBase, offset: phrase * 4));
    if (phrase == 2) melody.addAll(_bars(_emMelodyBase, shift: 12, offset: phrase * 4));
  }
  return _Track('emergency', 120, 16, chords, melody, bass, 0.16, 0, 0.22);
}

Float64List _render(_Track t) {
  final beat = 60.0 / t.bpm;
  final bar = beat * 4;
  final n = (t.bars * bar * _sr).round();
  final body = Float64List(n);
  final lead = Float64List(n);

  for (var b = 0; b < t.bars; b++) {
    final s = b * bar;
    final chord = t.chords[b];
    // pad: slow swell on each chord, tails wrap into the next bar
    for (final m in chord) {
      _voice(body, s, bar * 0.9, _hz(m), t.pad / chord.length * 1.6,
          attack: 0.6, release: bar * 0.45, h2: 0.15);
    }
    // bass: triangle-ish (sine + partials)
    final root = t.bass[b];
    if (t.stab > 0) {
      // emergency: driving eighth pulse, octave jump on the off eighths
      for (var e = 0; e < 8; e++) {
        final m = root + (e % 2 == 1 ? 12 : 0);
        _voice(body, s + e * beat / 2, beat * 0.38, _hz(m), e % 2 == 1 ? 0.13 : 0.2,
            attack: 0.008, release: 0.08, h2: 0.4, h3: 0.15, decay: 5);
      }
      // offbeat chord stabs
      for (final bt in [1.5, 3.5]) {
        for (final m in chord) {
          _voice(body, s + bt * beat, beat * 0.3, _hz(m + 12), t.stab / 3,
              attack: 0.006, release: 0.1, h2: 0.3, decay: 7);
        }
      }
    } else {
      for (final bt in [0.0, 2.0]) {
        _voice(body, s + bt * beat, beat * 1.7, _hz(root), 0.26,
            attack: 0.03, release: 0.3, h2: 0.35, h3: 0.1, decay: 0.8);
      }
    }
    // arpeggio: soft plucks, eight per bar over the chord tones
    if (t.arp > 0) {
      const order = [0, 1, 2, 1, 0, 1, 2, 1];
      for (var e = 0; e < 8; e++) {
        _voice(body, s + e * beat / 2, beat * 0.5, _hz(chord[order[e]] + 12), t.arp,
            attack: 0.01, release: 0.35, h2: 0.2, decay: 4.5);
      }
    }
  }

  for (final m in t.melody) {
    final isEm = t.stab > 0;
    _voice(lead, m.beat * beat, m.len * beat * (isEm ? 0.8 : 0.95), _hz(m.midi), isEm ? 0.3 : 0.34,
        attack: isEm ? 0.012 : 0.03,
        release: isEm ? 0.25 : 0.6,
        h2: isEm ? 0.3 : 0.18,
        h3: isEm ? 0.12 : 0.04,
        decay: isEm ? 2.0 : 0.9);
  }
  final echoed = _echo(lead, t.stab > 0
      ? [(beat * 0.75, 0.3), (beat * 1.5, 0.14)]
      : [(beat * 0.75, 0.32), (beat * 1.5, 0.18), (beat * 2.25, 0.08)]);

  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    out[i] = body[i] + echoed[i];
  }
  var peak = 0.0;
  for (final v in out) {
    peak = max(peak, v.abs());
  }
  final g = 0.6 / peak;
  for (var i = 0; i < n; i++) {
    out[i] *= g;
  }
  return out;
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
  bd.setUint32(16, 16, Endian.little);
  bd.setUint16(20, 1, Endian.little);
  bd.setUint16(22, 1, Endian.little);
  bd.setUint32(24, _sr, Endian.little);
  bd.setUint32(28, _sr * 2, Endian.little);
  bd.setUint16(32, 2, Endian.little);
  bd.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  bd.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = max(-32768, min(32767, (samples[i] * 32767).round()));
    bd.setInt16(44 + i * 2, v, Endian.little);
  }
  return bd.buffer.asUint8List();
}

void main(List<String> args) {
  final dir = Directory('assets/music')..createSync(recursive: true);
  for (final t in [_calm(), _emergency()]) {
    final s = _render(t);
    final file = File('${dir.path}/${t.name}.wav');
    file.writeAsBytesSync(_wav(s));
    // Seam: the step from the last sample to the first, against the largest
    // step anywhere inside the track. A click would be a much bigger jump.
    var maxStep = 0.0;
    for (var i = 1; i < s.length; i++) {
      maxStep = max(maxStep, (s[i] - s[i - 1]).abs());
    }
    final seam = (s.first - s.last).abs();
    stdout.writeln('${file.path}: ${s.length} samples, '
        '${(s.length / _sr).toStringAsFixed(2)} s, ${file.lengthSync()} bytes, '
        'seam step ${seam.toStringAsFixed(5)} vs max inner step ${maxStep.toStringAsFixed(5)}');
  }
}
