import 'dart:convert';

import 'package:flutter/services.dart';

/// Where the parcels and districts of a stage sit in frame px (from `assets/stages/stageN/city.json`, schema v2:
/// `parcels[{i, size, district, anchor, rect}]`, `districts[{id, anchor, rect, signAnchor}]`). The home screen uses it
/// to move the camera to a parcel / district ("Show me", a bought district). Missing or old files give no points.
class ParcelPoints {
  const ParcelPoints(this._parcels, this._districts, this._signs);

  /// No points (a stage whose art is not v2 yet, or a failed load).
  static const ParcelPoints empty = ParcelPoints({}, {}, {});

  final Map<int, Offset> _parcels;
  final Map<String, Offset> _districts;
  final Map<String, Offset> _signs;

  /// Ground anchor of parcel [i] (frame px), null when unknown.
  Offset? parcel(int i) => _parcels[i];

  /// Centre of district [id], and where its "for sale" board stands.
  Offset? district(String id) => _districts[id];
  Offset? sign(String id) => _signs[id];

  bool get isEmpty => _parcels.isEmpty && _districts.isEmpty;

  static Offset? _pt(Object? v) {
    if (v is List && v.length >= 2 && v[0] is num && v[1] is num) return Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
    return null;
  }

  /// Parses a v2 `city.json` text (anything else gives [empty]).
  static ParcelPoints parse(String text) {
    try {
      final j = json.decode(text);
      if (j is! Map<String, dynamic> || j['version'] != 2) return empty;
      final parcels = <int, Offset>{};
      for (final p in (j['parcels'] as List? ?? const [])) {
        if (p is! Map<String, dynamic>) continue;
        final i = p['i'];
        final a = _pt(p['anchor']);
        if (i is int && a != null) parcels[i] = a;
      }
      final districts = <String, Offset>{};
      final signs = <String, Offset>{};
      for (final d in (j['districts'] as List? ?? const [])) {
        if (d is! Map<String, dynamic>) continue;
        final id = d['id'];
        if (id is! String) continue;
        final a = _pt(d['anchor']);
        final s = _pt(d['signAnchor']);
        if (a != null) districts[id] = a;
        if (s != null) signs[id] = s;
      }
      return ParcelPoints(parcels, districts, signs);
    } catch (_) {
      return empty;
    }
  }

  /// Loads the points of [stage] (1-based asset folder). Never throws.
  static Future<ParcelPoints> load(int stage, {AssetBundle? bundle}) async {
    try {
      return parse(await (bundle ?? rootBundle).loadString('assets/stages/stage$stage/city.json'));
    } catch (_) {
      return empty;
    }
  }
}
