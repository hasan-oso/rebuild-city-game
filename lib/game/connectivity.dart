import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Plan 8.1: the game needs the internet (ads are the only income). Numbers live in `assets/config/connectivity.json`.
class ConnectivityConfig {
  const ConnectivityConfig({
    this.probeTimeoutSeconds = 3,
    this.pollSeconds = 12,
    this.retrySeconds = 4,
    this.graceSeconds = 8,
    this.hosts = const [ProbeHost('1.1.1.1', 443), ProbeHost('8.8.8.8', 53)],
  });

  /// One probe gives up after this many seconds.
  final double probeTimeoutSeconds;

  /// While playing online: a probe every this many seconds.
  final double pollSeconds;

  /// While the gate is up (or a drop is being confirmed): a probe every this many seconds.
  final double retrySeconds;

  /// A connection lost during play pauses the game only after it stayed lost for this long.
  final double graceSeconds;
  final List<ProbeHost> hosts;

  factory ConnectivityConfig.fromJson(Map<String, dynamic> j) {
    double d(String k, double def) => j[k] is num ? (j[k] as num).toDouble() : def;
    final hs = <ProbeHost>[
      if (j['hosts'] is List)
        for (final h in j['hosts'] as List)
          if (h is Map && h['host'] is String && h['port'] is num) ProbeHost(h['host'] as String, (h['port'] as num).toInt()),
    ];
    const def = ConnectivityConfig();
    return ConnectivityConfig(
      probeTimeoutSeconds: d('probeTimeoutSeconds', def.probeTimeoutSeconds),
      pollSeconds: d('pollSeconds', def.pollSeconds),
      retrySeconds: d('retrySeconds', def.retrySeconds),
      graceSeconds: d('graceSeconds', def.graceSeconds),
      hosts: hs.isEmpty ? def.hosts : hs,
    );
  }

  factory ConnectivityConfig.fromString(String s) => ConnectivityConfig.fromJson(json.decode(s) as Map<String, dynamic>);
}

class ProbeHost {
  const ProbeHost(this.host, this.port);
  final String host;
  final int port;
}

/// Answers "is there internet right now?". Swapped for a fake in tests.
abstract class ConnectivityChecker {
  Future<bool> isOnline();
}

/// `dart:io` probe: a short TCP connect to a well-known address (no new package, no new permission).
class SocketConnectivityChecker implements ConnectivityChecker {
  SocketConnectivityChecker([this.cfg = const ConnectivityConfig()]);
  final ConnectivityConfig cfg;

  @override
  Future<bool> isOnline() async {
    final timeout = Duration(milliseconds: (cfg.probeTimeoutSeconds * 1000).round());
    for (final h in cfg.hosts) {
      try {
        final sock = await Socket.connect(h.host, h.port, timeout: timeout);
        sock.destroy();
        return true;
      } catch (_) {
        // try the next host
      }
    }
    return false;
  }
}

/// Test double: always online unless [online] is switched off.
class FakeConnectivityChecker implements ConnectivityChecker {
  FakeConnectivityChecker({this.online = true});
  bool online;
  int probes = 0;

  @override
  Future<bool> isOnline() async {
    probes++;
    return online;
  }
}

enum ConnectivityPhase { checking, online, blocked }

/// Watches the connection and tells the app when to show the gate.
///  * launch: no connection = the gate at once and the game is never built;
///  * during play: a lost connection must stay lost for [ConnectivityConfig.graceSeconds], then [onBeforePause]
///    (the save) runs and the gate takes the screen; the game resumes by itself when the connection is back.
class ConnectivityMonitor extends ChangeNotifier {
  ConnectivityMonitor({
    required this.checker,
    this.cfg = const ConnectivityConfig(),
    this.onBeforePause,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ConnectivityChecker checker;
  final ConnectivityConfig cfg;

  /// Called (and awaited) once, just before the game pauses behind the gate.
  final Future<void> Function()? onBeforePause;
  final DateTime Function() _clock;

  ConnectivityPhase _phase = ConnectivityPhase.checking;
  ConnectivityPhase get phase => _phase;

  /// True while the gate must cover the game (launch without internet, or a drop that outlasted the grace time).
  bool get blocked => _phase == ConnectivityPhase.blocked;

  /// False until the first successful probe: the game is not built before that.
  bool get hasBeenOnline => _hasBeenOnline;
  bool _hasBeenOnline = false;

  DateTime? _offlineSince;
  DateTime? _lastProbe;
  bool _probing = false;
  Timer? _timer;

  /// True while a drop is confirmed but still inside the grace time (the game keeps running).
  bool get dropPending => _offlineSince != null && !blocked;

  /// One probe now (retry button, app resume, timer). Overlapping calls are ignored.
  Future<void> check() async {
    if (_probing) return;
    _probing = true;
    bool ok;
    try {
      ok = await checker.isOnline();
    } catch (_) {
      ok = false;
    } finally {
      _probing = false;
    }
    final now = _clock();
    _lastProbe = now;
    if (ok) {
      _offlineSince = null;
      _hasBeenOnline = true;
      _set(ConnectivityPhase.online);
      return;
    }
    if (!_hasBeenOnline) {
      _set(ConnectivityPhase.blocked); // launch: no grace, the game does not open
      return;
    }
    _offlineSince ??= now;
    if (!blocked && now.difference(_offlineSince!).inMilliseconds >= cfg.graceSeconds * 1000) {
      try {
        await onBeforePause?.call();
      } catch (_) {}
      _set(ConnectivityPhase.blocked);
    }
  }

  /// The app came back to the front: probe at once.
  void onResume() {
    unawaited(check());
  }

  void _set(ConnectivityPhase p) {
    if (_phase == p) return;
    _phase = p;
    notifyListeners();
  }

  /// Starts the periodic check (one cheap 1 s timer; a probe only when its interval has passed).
  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => poll());
  }

  /// Timer body, also callable from tests: probes when the interval of the current state has passed.
  Future<void> poll() async {
    final last = _lastProbe;
    final interval = (blocked || _offlineSince != null) ? cfg.retrySeconds : cfg.pollSeconds;
    if (last != null && _clock().difference(last).inMilliseconds < interval * 1000) return;
    await check();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
