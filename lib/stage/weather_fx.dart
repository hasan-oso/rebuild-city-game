import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Single rain particle in the weather FX system.
class RainParticle {
  RainParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.length,
    required this.alpha,
    this.slant = -0.15,
  });

  double x;
  double y;
  double speed;
  double length;
  double alpha;
  double slant;

  void advance(double dt, Size size) {
    y += speed * dt;
    x += slant * speed * dt;
    if (y > size.height + length) {
      y = -length - math.Random().nextDouble() * 20;
      x = math.Random().nextDouble() * (size.width + 100) - 50;
    }
    if (x < -60) {
      x = size.width + 20;
    } else if (x > size.width + 60) {
      x = -20;
    }
  }
}

/// Weather effects state tracking rain, storm dimming, and fire glow.
/// Rain particles are strictly capped at [maxRainParticles] (150), independent
/// from the FxBudget money effect cap.
class WeatherFxState extends ChangeNotifier {
  WeatherFxState({
    double rainIntensity = 0.0,
    double stormDimming = 0.0,
    double fireGlow = 0.0,
  })  : _rainIntensity = rainIntensity.clamp(0.0, 1.0),
        _stormDimming = stormDimming.clamp(0.0, 1.0),
        _fireGlow = fireGlow.clamp(0.0, 1.0) {
    if (_rainIntensity > 0) {
      _syncParticleCount();
    }
  }

  /// Hard cap on rain particles: strictly <= 150 particles.
  static const int maxRainParticles = 150;

  double _rainIntensity = 0.0;
  double _stormDimming = 0.0;
  double _fireGlow = 0.0;
  final List<RainParticle> _particles = [];
  final math.Random _rng = math.Random(42);

  double get rainIntensity => _rainIntensity;
  double get stormDimming => _stormDimming;
  double get fireGlow => _fireGlow;

  List<RainParticle> get particles => List.unmodifiable(_particles);
  int get particleCount => _particles.length;

  /// Configure rain intensity (0.0 to 1.0).
  void setRain(double intensity) {
    _rainIntensity = intensity.clamp(0.0, 1.0);
    _syncParticleCount();
    notifyListeners();
  }

  /// Configure storm ambient dimming (0.0 to 1.0).
  void setStorm(double dimming) {
    _stormDimming = dimming.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Configure fire glow overlay intensity (0.0 to 1.0).
  void setFire(double glow) {
    _fireGlow = glow.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Clear all weather overlays.
  void clear() {
    _rainIntensity = 0.0;
    _stormDimming = 0.0;
    _fireGlow = 0.0;
    _particles.clear();
    notifyListeners();
  }

  void _syncParticleCount({Size size = const Size(800, 600)}) {
    final target = (_rainIntensity * maxRainParticles).round().clamp(0, maxRainParticles);
    while (_particles.length < target && _particles.length < maxRainParticles) {
      _particles.add(_createParticle(size));
    }
    if (_particles.length > target) {
      _particles.removeRange(target, _particles.length);
    }
  }

  RainParticle _createParticle(Size size) {
    return RainParticle(
      x: _rng.nextDouble() * (size.width + 100) - 50,
      y: _rng.nextDouble() * (size.height + 60) - 30,
      speed: 400 + _rng.nextDouble() * 260,
      length: 12 + _rng.nextDouble() * 10,
      alpha: 0.35 + _rng.nextDouble() * 0.35,
      slant: -0.15 - _rng.nextDouble() * 0.1,
    );
  }

  /// Explicitly adds particles up to [count], strictly obeying [maxRainParticles].
  void spawnParticles(int count, {Size size = const Size(800, 600)}) {
    final available = math.max(0, maxRainParticles - _particles.length);
    final toAdd = math.min(count, available);
    for (var i = 0; i < toAdd; i++) {
      _particles.add(_createParticle(size));
    }
    if (toAdd > 0) notifyListeners();
  }

  /// Update particle motion for frame delta [dt].
  void update(double dt, {Size size = const Size(800, 600)}) {
    if (_rainIntensity > 0) {
      _syncParticleCount(size: size);
      for (final p in _particles) {
        p.advance(dt, size);
      }
      notifyListeners();
    } else if (_particles.isNotEmpty) {
      _particles.clear();
      notifyListeners();
    }
  }
}

/// High-performance CustomPainter for storm darkening, fire glow, and rain streaks.
class WeatherPainter extends CustomPainter {
  WeatherPainter({
    required this.state,
    this.time = 0.0,
    super.repaint,
  });

  final WeatherFxState state;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // 1. Ambient dimming / darkening overlay for storms
    if (state.stormDimming > 0) {
      final dimAlpha = (0.42 * state.stormDimming).clamp(0.0, 0.75);
      final dimPaint = Paint()..color = const Color(0xFF0E1726).withValues(alpha: dimAlpha);
      canvas.drawRect(Offset.zero & size, dimPaint);

      // Subtle atmospheric vignette
      final rect = Offset.zero & size;
      final vignettePaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.9,
          colors: [
            Colors.transparent,
            const Color(0xFF050B14).withValues(alpha: 0.3 * state.stormDimming),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, vignettePaint);
    }

    // 2. Fire glow overlay for fire disasters (warm subtle glow with gentle flicker)
    if (state.fireGlow > 0) {
      final flicker = 0.88 + 0.12 * math.sin(time * 3.8) * math.cos(time * 2.1);
      final glowAlpha = (0.28 * state.fireGlow * flicker).clamp(0.0, 0.6);
      final rect = Offset.zero & size;
      final glowPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.0, 0.6),
          radius: 1.1,
          colors: [
            const Color(0xFFFF6D00).withValues(alpha: glowAlpha),
            const Color(0xFFDD2C00).withValues(alpha: glowAlpha * 0.7),
            Colors.transparent,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, glowPaint);
    }

    // 3. Rain particles overlay: capped at strictly <= 150 particles
    final count = math.min(state.particles.length, WeatherFxState.maxRainParticles);
    if (count > 0) {
      final rainPaint = Paint()
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;

      for (var i = 0; i < count; i++) {
        final p = state.particles[i];
        final pAlpha = (p.alpha * (state.rainIntensity > 0 ? 1.0 : 0.5)).clamp(0.0, 1.0);
        rainPaint.color = const Color(0xFFBCE0FD).withValues(alpha: pAlpha);
        final start = Offset(p.x, p.y);
        final end = Offset(p.x + p.slant * p.length, p.y + p.length);
        canvas.drawLine(start, end, rainPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WeatherPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.time != time ||
        oldDelegate.state.particleCount != state.particleCount ||
        oldDelegate.state.stormDimming != state.stormDimming ||
        oldDelegate.state.fireGlow != state.fireGlow ||
        oldDelegate.state.rainIntensity != state.rainIntensity;
  }
}

/// Non-blocking weather FX overlay widget.
class WeatherFxView extends StatelessWidget {
  const WeatherFxView({
    super.key,
    required this.state,
    this.time = 0.0,
    this.repaint,
  });

  final WeatherFxState state;
  final double time;
  final Listenable? repaint;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: WeatherPainter(
            state: state,
            time: time,
            repaint: repaint ?? state,
          ),
        ),
      ),
    );
  }
}
