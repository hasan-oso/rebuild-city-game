import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads/ad_service.dart';
import 'audio/music.dart';
import 'audio/sfx.dart';
import 'game/connectivity.dart';
import 'game/engine.dart';
import 'game/save.dart';

/// App-wide settings and services (language, sound) + persistence trigger.
class AppController extends ChangeNotifier {
  AppController({required this.engine, required this.ads, required this.save, this.connectivity});

  final GameEngine engine;
  final AdService ads;
  final GameSave save;

  /// The internet gate (plan 8.1); null = no gate (tests that do not care).
  final ConnectivityMonitor? connectivity;

  /// null = follow the phone's language.
  Locale? get locale {
    final c = engine.s.localeCode;
    return c.isEmpty ? null : Locale(c);
  }

  void setLocale(String code) {
    engine.s.localeCode = code;
    notifyListeners();
    persist();
  }

  void setSound(bool on) {
    engine.s.soundOn = on;
    SfxPlayer.instance.enabled = on;
    notifyListeners();
    persist();
  }

  void setMusic(bool on) {
    engine.s.musicOn = on;
    MusicPlayer.instance.enabled = on;
    notifyListeners();
    persist();
  }

  Future<void> persist() => save.save(engine.s);
}

/// The rewarded ad counters and pacing rules in their own SharedPreferences keys.
class AdCountersStore {
  AdCountersStore._();
  static const String dayKey = 'ads.halfPriceDay';
  static const String countKey = 'ads.halfPriceCount';
  static const String lastKey = 'ads.halfPriceLastMs';
  static const String forcedSinceResetKey = 'ads.forcedSinceReset';
  static const String forcedPlayKey = 'ads.forcedPlay';
  static const String lastActiveEpochMsKey = 'ads.lastActiveEpochMs';
  static const String globalLastKey = 'ads.globalLastRewardedMs';
  static const String todayDayKey = 'ads.todayDayKey';
  static const String todayTotalKey = 'ads.todayTotalRewarded';
  static const String lowMoneyCountKey = 'ads.lowMoneyCount';
  static const String lowMoneyLastKey = 'ads.lowMoneyLastMs';
  static const String adCoinsCountKey = 'ads.adCoinsCount';
  static const String adCoinsLastKey = 'ads.adCoinsLastMs';
  static const String maxObservedKey = 'ads.maxObservedEpochMs';

  static Future<AdCounters> load() async {
    final p = await SharedPreferences.getInstance();
    final c = AdCounters(
      halfPriceDay: p.getString(dayKey) ?? '',
      halfPriceCount: p.getInt(countKey) ?? 0,
      halfPriceLastMs: p.getInt(lastKey) ?? 0,
      forcedSinceReset: p.getDouble(forcedSinceResetKey) ?? 0.0,
      forcedPlay: p.getDouble(forcedPlayKey) ?? 0.0,
      lastActiveEpochMs: p.getInt(lastActiveEpochMsKey) ?? 0,
      globalLastRewardedMs: p.getInt(globalLastKey) ?? 0,
      todayDayKey: p.getString(todayDayKey) ?? '',
      todayTotalRewarded: p.getInt(todayTotalKey) ?? 0,
      lowMoneyCount: p.getInt(lowMoneyCountKey) ?? 0,
      lowMoneyLastMs: p.getInt(lowMoneyLastKey) ?? 0,
      adCoinsCount: p.getInt(adCoinsCountKey) ?? 0,
      adCoinsLastMs: p.getInt(adCoinsLastKey) ?? 0,
      maxObservedEpochMs: p.getInt(maxObservedKey) ?? 0,
    );
    c.onChanged = () => unawaited(save(c));
    return c;
  }

  static Future<void> save(AdCounters c) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(dayKey, c.halfPriceDay);
      await p.setInt(countKey, c.halfPriceCount);
      await p.setInt(lastKey, c.halfPriceLastMs);
      await p.setDouble(forcedSinceResetKey, c.forcedSinceReset);
      await p.setDouble(forcedPlayKey, c.forcedPlay);
      await p.setInt(lastActiveEpochMsKey, c.lastActiveEpochMs);
      if (c.globalLastRewardedMs > 0) await p.setInt(globalLastKey, c.globalLastRewardedMs);
      if (c.todayDayKey.isNotEmpty) await p.setString(todayDayKey, c.todayDayKey);
      if (c.todayTotalRewarded > 0) await p.setInt(todayTotalKey, c.todayTotalRewarded);
      if (c.lowMoneyCount > 0) await p.setInt(lowMoneyCountKey, c.lowMoneyCount);
      if (c.lowMoneyLastMs > 0) await p.setInt(lowMoneyLastKey, c.lowMoneyLastMs);
      if (c.adCoinsCount > 0) await p.setInt(adCoinsCountKey, c.adCoinsCount);
      if (c.adCoinsLastMs > 0) await p.setInt(adCoinsLastKey, c.adCoinsLastMs);
      if (c.maxObservedEpochMs > 0) await p.setInt(maxObservedKey, c.maxObservedEpochMs);
    } catch (_) {
      // best effort: losing the counters only means a fresh daily allowance
    }
  }
}
