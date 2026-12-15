import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show ValueNotifier, debugPrint;
import 'package:flutter/services.dart';

import 'world_extend.dart';

/// Plot (building site) as exported by tools/scene_def.py. All points are frame pixels.
class PlotInfo {
  PlotInfo({required this.lane, required this.building, required this.anchor, required this.front, required this.depth});
  final int lane;
  final String building;

  /// Ground centre of the 2x2 pad.
  final Offset anchor;

  /// Front (bottom) corner of the pad.
  final Offset front;
  final double depth;
}

/// Road strip customers of one lane walk along. engine x = -0.06 is [from], x = 1.06 is [to].
class PathInfo {
  PathInfo({required this.lane, required this.from, required this.to, required this.depthFrom, required this.depthTo});
  final int lane;
  final Offset from;
  final Offset to;
  final double depthFrom;
  final double depthTo;

  Offset at(double x) => Offset.lerp(from, to, ((x + 0.06) / 1.12).clamp(0.0, 1.0))!;
  double depthAt(double x) => depthFrom + (depthTo - depthFrom) * ((x + 0.06) / 1.12).clamp(0.0, 1.0);

  /// Sprite direction: 0 = +gx (down-right), 1 = -gx (up-left), 2 = +gy (down-left), 3 = -gy (up-right).
  int heading(int dir) {
    final d = (to - from) * dir.toDouble();
    if (d.dx >= 0) return d.dy >= 0 ? 0 : 3;
    return d.dy >= 0 ? 2 : 1;
  }
}

class SceneInfo {
  SceneInfo({
    required this.stage,
    required this.env,
    required this.frame,
    required this.bgFile,
    required this.playCenter,
    required this.plots,
    required this.paths,
    required this.goldSpots,
    this.margin = Offset.zero,
    this.extend = WorldEdges.fallback,
  });

  final int stage;
  final String env;
  final Size frame;
  final String bgFile;
  final Offset playCenter;
  final List<PlotInfo> plots;
  final List<PathInfo> paths;
  final List<Offset> goldSpots;

  /// How far the old (pre Mayor Campaign) frame sits from the left / top edge of [frame] (`scene.json` -> `margin`;
  /// zero for a frame that has no wild margin).
  final Offset margin;

  /// Flat colours of the four sides the world fades to beyond the baked frame (`scene.json` -> `extend`).
  final WorldEdges extend;

  /// The developed core of the world (the old frame): the default view fits its width, the camera starts on it.
  Rect get coreRect => Rect.fromLTRB(margin.dx, margin.dy, frame.width - margin.dx, frame.height - margin.dy);

  /// Frame point to look at when showing plot [lane] (between the bubble over the roof and the pad front) -
  /// the argument of `StageCameraController.focusOn`.
  Offset plotFocus(int lane) => plots[lane].anchor.translate(0, -150);

  /// Painter depth of a ground point at frame height [y] (the plots' depth values, interpolated over their
  /// anchors) - lets parcels and signs sort with the plots and the walking customers.
  double depthAtY(double y) {
    if (plots.length < 2) return plots.isEmpty ? 0 : plots.first.depth;
    var a = plots.first, b = plots.first;
    for (final p in plots) {
      if (p.anchor.dy < a.anchor.dy) a = p;
      if (p.anchor.dy > b.anchor.dy) b = p;
    }
    final dy = b.anchor.dy - a.anchor.dy;
    if (dy.abs() < 1e-6) return a.depth;
    return a.depth + (y - a.anchor.dy) * (b.depth - a.depth) / dy;
  }

  factory SceneInfo.fromJson(Map<String, dynamic> j) {
    Offset pt(dynamic v) => Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
    final f = j['frame'] as Map<String, dynamic>;
    Offset margin = Offset.zero;
    try {
      if (j['margin'] != null) margin = pt(j['margin']);
    } catch (_) {}
    return SceneInfo(
      stage: (j['stage'] as num).toInt(),
      env: j['env'] as String,
      frame: Size((f['w'] as num).toDouble(), (f['h'] as num).toDouble()),
      bgFile: (j['bg'] as String?) ?? 'bg.webp',
      playCenter: pt(j['playCenter']),
      margin: margin,
      extend: WorldEdges.fromJson(j['extend']),
      plots: [
        for (final p in j['plots'] as List)
          PlotInfo(
            lane: (p['lane'] as num).toInt(),
            building: p['building'] as String,
            anchor: pt(p['anchor']),
            front: pt(p['front']),
            depth: (p['depth'] as num).toDouble(),
          ),
      ],
      paths: [
        for (final p in j['paths'] as List)
          PathInfo(
            lane: (p['lane'] as num).toInt(),
            from: pt(p['from']),
            to: pt(p['to']),
            depthFrom: (p['depthFrom'] as num).toDouble(),
            depthTo: (p['depthTo'] as num).toDouble(),
          ),
      ],
      goldSpots: [for (final g in j['goldSpots'] as List) pt(g)],
    );
  }
}

/// A transparent layer (building form, rubble or district) positioned in frame pixels.
class LayerImage {
  LayerImage(this.image, this.rect, this.decodeScale);
  final Image image;

  /// Frame px: left, top, width, height (as exported, before decoding scale).
  final Rect rect;
  final double decodeScale;

  /// Bytes the decoded picture takes in memory (RGBA).
  int get bytes => image.width * image.height * 4;
}

/// A district of the stage (`city.json` v2 -> `districts`). All points are frame px.
class DistrictInfo {
  DistrictInfo({required this.id, required this.layer, required this.anchor, required this.rect, required this.signAnchor});

  /// `core` | `north` | `south` | `east` | `west`.
  final String id;

  /// Name of its developed layer in [CityArt.layerSpecs] (`d_north`...); null for the core (developed from the start).
  final String? layer;

  /// Centre of its parcels (where the camera looks at it).
  final Offset anchor;

  /// Bounding box of its tiles (camera bounds).
  final Rect rect;

  /// Foot of the "for sale" board that stands on its wild ground.
  final Offset signAnchor;

  bool get isCore => layer == null;
}

/// A building plot of the stage (`city.json` v2 -> `parcels`). Frame px.
class ParcelInfo {
  ParcelInfo({required this.index, required this.size, required this.district, required this.anchor, required this.rect});
  final int index;

  /// `S` | `L`.
  final String size;
  final String district;

  /// Ground centre of the pad (sprites are anchored here).
  final Offset anchor;

  /// Tap rectangle: the central 80 % of the pad, from the tallest sprite down to the pad front.
  final Rect rect;

  bool get isLarge => size == 'L';
}

/// File and position of one picture of `city.json` -> `layers`.
class LayerSpec {
  LayerSpec(this.name, this.file, this.rect);
  final String name;
  final String file;
  final Rect rect;
}

/// Districts and parcels the Blender pipeline described for one stage (assets/stages/stageN/city.json, schema v2).
class CityArt {
  CityArt({required this.districts, required this.parcels, required this.layerSpecs});

  /// No city art (missing, broken or an older schema): no parcels, no districts.
  static final CityArt empty = CityArt(districts: const [], parcels: const [], layerSpecs: const {});

  /// Draw order of the district layers (back to front) = list order of the file.
  final List<DistrictInfo> districts;
  final List<ParcelInfo> parcels;
  final Map<String, LayerSpec> layerSpecs;

  bool get isEmpty => districts.isEmpty && parcels.isEmpty;

  DistrictInfo? district(String id) {
    for (final d in districts) {
      if (d.id == id) return d;
    }
    return null;
  }

  ParcelInfo? parcel(int index) {
    if (index >= 0 && index < parcels.length && parcels[index].index == index) return parcels[index];
    for (final p in parcels) {
      if (p.index == index) return p;
    }
    return null;
  }

  List<ParcelInfo> parcelsOf(String district) => [
        for (final p in parcels)
          if (p.district == district) p,
      ];

  /// Union of the tap rectangles of the parcels of [district] (null when it has none).
  Rect? parcelBox(String district) {
    Rect? r;
    for (final p in parcelsOf(district)) {
      r = r == null ? p.rect : r.expandToInclude(p.rect);
    }
    return r;
  }

  static Offset _pt(dynamic v) => Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
  static Rect _rect(dynamic v) =>
      Rect.fromLTWH((v[0] as num).toDouble(), (v[1] as num).toDouble(), (v[2] as num).toDouble(), (v[3] as num).toDouble());

  /// Lenient: an entry that does not parse is skipped, never an exception; anything that is not schema v2 is [empty].
  factory CityArt.fromJson(Map<String, dynamic> j) {
    if (j['version'] != 2) return empty;
    final districts = <DistrictInfo>[];
    for (final d in (j['districts'] as List? ?? const [])) {
      try {
        final layer = d['layer'];
        districts.add(DistrictInfo(
          id: d['id'] as String,
          layer: layer is String && layer.isNotEmpty ? layer : null,
          anchor: _pt(d['anchor']),
          rect: _rect(d['rect']),
          signAnchor: d['signAnchor'] == null ? _pt(d['anchor']) : _pt(d['signAnchor']),
        ));
      } catch (_) {}
    }
    final parcels = <ParcelInfo>[];
    for (final p in (j['parcels'] as List? ?? const [])) {
      try {
        final size = p['size'] as String;
        if (size != 'S' && size != 'L') continue;
        parcels.add(ParcelInfo(
          index: (p['i'] as num).toInt(),
          size: size,
          district: (p['district'] as String?) ?? 'core',
          anchor: _pt(p['anchor']),
          rect: _rect(p['rect']),
        ));
      } catch (_) {}
    }
    parcels.sort((a, b) => a.index.compareTo(b.index));
    final specs = <String, LayerSpec>{};
    for (final l in (j['layers'] as List? ?? const [])) {
      try {
        final name = l['name'] as String;
        specs[name] = LayerSpec(name, l['file'] as String, _rect([l['x'], l['y'], l['w'], l['h']]));
      } catch (_) {}
    }
    return CityArt(districts: districts, parcels: parcels, layerSpecs: specs);
  }
}

/// Memory rules of the decoded world (the frame is 2400 x 4500 = 43 MB at full size).
abstract final class StageMemory {
  /// Longest side a decoded picture may have (the smallest GPU texture limit of the phones we ship to).
  static const int maxSide = 4096;

  /// Budget of one stage's pictures when everything is loaded: wild frame + plot layers + every district layer.
  static const int budgetBytes = 80 * 1024 * 1024;

  /// Decode scale (decoded px per frame px) that honours the caller's wish [requested] (sharpness for the screen),
  /// the texture limit of the frame and the byte budget of everything the stage may load.
  static double scaleFor({
    required double requested,
    required Size frame,
    required double plotPixels,
    required double districtPixels,
    int budget = budgetBytes,
  }) {
    final wish = requested.clamp(0.25, 1.0).toDouble();
    final side = maxSide / math.max(frame.width, frame.height);
    final total = frame.width * frame.height + plotPixels + districtPixels;
    final fit = total <= 0 ? 1.0 : math.sqrt(budget / 4 / total);
    return math.max(0.1, math.min(wish, math.min(side, fit)));
  }
}

/// Everything one stage needs: the wild background frame, plot layers, scene + city description, and the
/// developed district layers (loaded on demand by [ensureDistrict], only for owned districts).
class StageAssets {
  StageAssets._(this.scene, this.bg, this.layers, this.city, this._bundle, this._dir, this._dec);

  final SceneInfo scene;
  final Image bg;
  final Map<String, LayerImage> layers;

  /// Districts and parcels ([CityArt.empty] when the stage has no usable `city.json`).
  final CityArt city;

  final AssetBundle? _bundle;
  final String _dir;
  final double _dec;
  final Map<String, LayerImage> _districtLayers = {};
  final Map<String, Future<LayerImage?>> _inflight = {};
  final Set<String> _failed = {};
  bool _disposed = false;

  /// Bumps whenever a district layer finished loading (painters repaint on it).
  final ValueNotifier<int> districtRevision = ValueNotifier<int>(0);

  /// Decoded px per frame px of every picture of this stage.
  double get decodeScale => _dec;

  /// The developed layer of district [id] once it is decoded (null before, and for the core).
  LayerImage? districtLayer(String id) => _districtLayers[id];
  bool districtLoaded(String id) => _districtLayers.containsKey(id);
  Iterable<String> get loadedDistricts => _districtLayers.keys;

  /// Bytes of every decoded picture of the stage right now (wild frame + plot layers + loaded districts).
  int get decodedBytes {
    var n = bg.width * bg.height * 4;
    for (final l in layers.values) {
      n += l.bytes;
    }
    for (final l in _districtLayers.values) {
      n += l.bytes;
    }
    return n;
  }

  /// Loads the developed layer of district [id] if it is not loaded yet (once, however often it is asked). Never
  /// throws: null = nothing to load (core, unknown id, missing file).
  Future<LayerImage?> ensureDistrict(String id) {
    final have = _districtLayers[id];
    if (have != null) return Future.value(have);
    final inflight = _inflight[id];
    if (inflight != null) return inflight;
    final d = city.district(id);
    final spec = d?.layer == null ? null : city.layerSpecs[d!.layer];
    final b = _bundle;
    if (_disposed || spec == null || b == null || _failed.contains(id)) return Future.value(null);
    final f = _load(id, spec, b);
    _inflight[id] = f;
    return f.whenComplete(() => _inflight.remove(id));
  }

  Future<LayerImage?> _load(String id, LayerSpec spec, AssetBundle b) async {
    try {
      final img = await _decodeFile(b, '$_dir/${spec.file}', spec.rect.width, _dec);
      if (_disposed) {
        img.dispose();
        return null;
      }
      final layer = LayerImage(img, spec.rect, _dec);
      _districtLayers[id] = layer;
      districtRevision.value++;
      return layer;
    } catch (e) {
      _failed.add(id);
      debugPrint('District layer skipped: $id ($e)');
      return null;
    }
  }

  /// Asks the painters to repaint the districts (the set of owned ones changed); a no-op once disposed.
  void notifyDistrictsChanged() {
    if (!_disposed) districtRevision.value++;
  }

  /// Drops the decoded layer of [id] (the game keeps bought districts; this is for memory tests).
  void evictDistrict(String id) {
    _districtLayers.remove(id)?.image.dispose();
  }

  static String rubbleKey(int lane) => 'r$lane';
  static String buildingKey(int lane, int form) => 'f${lane}_$form';

  LayerImage? rubble(int lane) => layers[rubbleKey(lane)];
  LayerImage? building(int lane, int form) => layers[buildingKey(lane, form)];

  void dispose() {
    _disposed = true;
    bg.dispose();
    for (final l in layers.values) {
      l.image.dispose();
    }
    for (final l in _districtLayers.values) {
      l.image.dispose();
    }
    _districtLayers.clear();
    districtRevision.dispose();
  }

  static Future<Image> _decodeFile(AssetBundle b, String path, double w, double dec) async {
    final data = await b.load(path);
    final codec = await instantiateImageCodec(data.buffer.asUint8List(), targetWidth: (w * dec).round().clamp(8, 8192));
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  /// Loads assets/stages/stage[stage]/{scene.json,layers.json,city.json,bg.webp,...}: the wild frame and the plot
  /// layers now, the district layers later ([ensureDistrict]). [scale] = decoded px per frame px the caller would
  /// like for the core view (never above 1); the real decode scale also honours [StageMemory].
  static Future<StageAssets> load(int stage, {AssetBundle? bundle, double scale = 1}) async {
    final b = bundle ?? rootBundle;
    final dir = 'assets/stages/stage$stage';
    final scene = SceneInfo.fromJson(json.decode(await b.loadString('$dir/scene.json')) as Map<String, dynamic>);
    final layersJson = json.decode(await b.loadString('$dir/layers.json')) as Map<String, dynamic>;
    final list = (layersJson['layers'] as List).cast<Map<String, dynamic>>();

    // City art (districts, parcels): optional, never fatal - a stage without it simply has nothing to build on.
    var city = CityArt.empty;
    try {
      city = CityArt.fromJson(json.decode(await b.loadString('$dir/city.json')) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('City art skipped: stage $stage ($e)');
    }

    var plotPx = 0.0, districtPx = 0.0;
    for (final m in list) {
      plotPx += (m['w'] as num).toDouble() * (m['h'] as num).toDouble();
    }
    for (final d in city.districts) {
      final spec = d.layer == null ? null : city.layerSpecs[d.layer];
      if (spec != null) districtPx += spec.rect.width * spec.rect.height;
    }
    final dec = StageMemory.scaleFor(requested: scale, frame: scene.frame, plotPixels: plotPx, districtPixels: districtPx);

    final bg = await _decodeFile(b, '$dir/${scene.bgFile}', scene.frame.width, dec);
    final out = <String, LayerImage>{};
    const batch = 6;
    try {
      for (var i = 0; i < list.length; i += batch) {
        await Future.wait([
          for (final m in list.skip(i).take(batch))
            () async {
              final w = (m['w'] as num).toDouble();
              final img = await _decodeFile(b, '$dir/${m['file']}', w, dec);
              final lane = (m['lane'] as num).toInt();
              final key = m['kind'] == 'rubble' ? rubbleKey(lane) : buildingKey(lane, (m['form'] as num).toInt());
              out[key] = LayerImage(
                img,
                Rect.fromLTWH((m['x'] as num).toDouble(), (m['y'] as num).toDouble(), w, (m['h'] as num).toDouble()),
                dec,
              );
            }(),
        ]);
      }
    } catch (_) {
      bg.dispose();
      for (final l in out.values) {
        l.image.dispose();
      }
      rethrow;
    }
    return StageAssets._(scene, bg, out, city, b, dir, dec);
  }
}

/// One customer / icon sprite; [anchor] is the feet point in original pixels.
class SpriteEntry {
  SpriteEntry(this.image, this.width, this.height, this.anchorX, this.anchorY, this.decodeScale);
  final Image image;
  final double width;
  final double height;
  final double anchorX;
  final double anchorY;
  final double decodeScale;
}

/// Customers + UI icons + parcel buildings (assets/sprites/customers.json). Same px scale as the stage frame.
class SpriteAtlas {
  SpriteAtlas._(this._sprites);

  final Map<String, SpriteEntry> _sprites;
  bool has(String key) => _sprites.containsKey(key);
  SpriteEntry? operator [](String key) => _sprites[key];
  int get length => _sprites.length;

  static Future<SpriteAtlas> load({AssetBundle? bundle, double scale = 1}) async {
    final b = bundle ?? rootBundle;
    final manifest = json.decode(await b.loadString('assets/sprites/customers.json')) as Map<String, dynamic>;
    final raw = manifest['sprites'] as Map<String, dynamic>;
    final dec = scale.clamp(0.25, 1.0);
    final out = <String, SpriteEntry>{};
    final keys = raw.keys.toList();
    const batch = 8;
    for (var i = 0; i < keys.length; i += batch) {
      await Future.wait([
        for (final k in keys.skip(i).take(batch))
          () async {
            final m = raw[k] as Map<String, dynamic>;
            final w = ((m['w'] ?? m['width']) as num).toDouble();
            final h = ((m['h'] ?? m['height']) as num).toDouble();
            final anchor = (m['anchor'] as List).cast<num>();
            final data = await b.load('assets/sprites/${m['file']}');
            final codec = await instantiateImageCodec(data.buffer.asUint8List(), targetWidth: (w * dec).round().clamp(8, 4096));
            final f = await codec.getNextFrame();
            codec.dispose();
            out[k] = SpriteEntry(f.image, w, h, anchor[0].toDouble(), anchor[1].toDouble(), dec);
          }(),
      ]);
    }
    return SpriteAtlas._(out);
  }
}
