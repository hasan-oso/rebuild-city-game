import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/stage/stage_view.dart';

/// R9: the numbers of assets/config/map_look.json are the defaults of MapLook (a missing file changes nothing),
/// and the look layer stays inside its budget (no particles, a handful of blobs).
void main() {
  test('map_look.json equals the MapLook defaults', () async {
    final file = File('assets/config/map_look.json');
    final raw = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final defaults = MapLook.instance;
    MapLook.instance = MapLook.fromJson(raw);
    final loaded = MapLook.instance;
    MapLook.instance = defaults;
    expect(loaded.shadowAlpha, defaults.shadowAlpha);
    expect(loaded.shadowW, defaults.shadowW);
    expect(loaded.pipMax, defaults.pipMax);
    expect(loaded.pipR, defaults.pipR);
    expect(loaded.groundLight, defaults.groundLight);
    expect(loaded.groundCell, defaults.groundCell);
    expect(loaded.cloudCount, defaults.cloudCount);
    expect(loaded.cloudAlpha, defaults.cloudAlpha);
    expect(loaded.decorMax, defaults.decorMax);
    expect(loaded.warmAlpha, defaults.warmAlpha);
    expect(loaded.dullBelow, defaults.dullBelow);
  });

  test('look budget: few cloud shadows, few decor items per parcel', () {
    final l = MapLook.instance;
    expect(l.cloudCount, lessThanOrEqualTo(4));
    expect(l.decorMax, lessThanOrEqualTo(6));
    expect(l.pipMax, lessThanOrEqualTo(6));
  });
}
