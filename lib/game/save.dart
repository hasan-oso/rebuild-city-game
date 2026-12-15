import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'state.dart';

/// v3 (Mayor Campaign): a new key, so every older save is simply never read (fresh start for everybody).
const kSaveKey = 'omranha.save.v3';

/// Where the save string lives. Swap for [MemorySaveStore] in tests.
abstract class SaveStore {
  Future<String?> read();
  Future<void> write(String data);
}

class PrefsSaveStore implements SaveStore {
  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(kSaveKey);

  @override
  Future<void> write(String data) async =>
      (await SharedPreferences.getInstance()).setString(kSaveKey, data);
}

class MemorySaveStore implements SaveStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
}

class GameSave {
  GameSave(this.cfg, this.store);
  final EconomyConfig cfg;
  final SaveStore store;

  /// Loads the saved state, or a fresh one when missing, corrupt or from another save version
  /// (v1, v2 and unknown versions are ignored, the player starts a new game).
  Future<GameState> load() async {
    try {
      final raw = await store.read();
      if (raw != null && raw.isNotEmpty) {
        return GameState.fromJson(cfg, json.decode(raw) as Map<String, dynamic>);
      }
    } catch (_) {
      // Corrupt save: start fresh rather than crash.
    }
    return GameState(cfg)..guide = 0;
  }

  Future<void> save(GameState s, {DateTime? now}) async {
    s.lastSavedMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    await store.write(json.encode(s.toJson()));
  }
}
