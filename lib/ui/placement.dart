import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../game/engine.dart';
import '../game/format.dart';
import '../l10n/gen/app_localizations.dart';
import '../stage/stage_assets.dart';
import '../stage/stage_view.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'design.dart';
import 'texts.dart';

/// "Place a building" mode (REWORK_PLAN 3.1): a type was chosen (or a building is being moved), every lot it fits shows
/// ONE number on the map (green + / red - / grey 0: the net effect of standing there), the chosen lot shows arrows to the
/// neighbours it changes, and the bottom slot holds Cancel + Confirm. The player pans the map freely meanwhile.
class PlacementController extends ChangeNotifier {
  String? type;
  int? moveFrom;
  int? selected;

  bool get active => type != null;
  bool get moving => moveFrom != null;

  void startBuild(String t) {
    type = t;
    moveFrom = null;
    selected = null;
    notifyListeners();
  }

  void startMove(int from, String t) {
    type = t;
    moveFrom = from;
    selected = null;
    notifyListeners();
  }

  void select(int? lot) {
    selected = lot;
    notifyListeners();
  }

  void cancel() {
    type = null;
    moveFrom = null;
    selected = null;
    notifyListeners();
  }
}

/// Colour of a preview number.
Color placementColor(double score) =>
    score > 0.5 ? const Color(0xFF2E9E4F) : (score < -0.5 ? const Color(0xFFD64545) : const Color(0xFF6B7280));

String _signed(double v) {
  final r = v.round();
  return r > 0 ? '+$r' : (r < 0 ? '−${-r}' : '0');
}

/// Paints the numbers and arrows over the stage. Repaints with [repaint] (the frame ticker: the camera moves).
class PlacementPainter extends CustomPainter {
  PlacementPainter({
    required this.engine,
    required this.controller,
    required this.geometry,
    required this.assets,
    this.avoid = const [],
    required Listenable repaint,
  }) : super(repaint: repaint);

  final GameEngine engine;
  final PlacementController controller;
  final ValueListenable<StageGeometry?> geometry;
  final StageAssets? assets;

  /// Screen rects of the HUD (top row, bottom slot with the placement bar): a badge or arrow that would touch one is not
  /// drawn, so the placement layer never covers a control (REWORK_PLAN 4.1).
  final List<Rect> avoid;

  bool _hidden(Rect r) => avoid.any((a) => a.overlaps(r));

  /// Diameter of a number badge (dp).
  static const double badge = 40;

  static Offset? centerOf(StageGeometry g, StageAssets a, int lot) {
    final info = a.city.parcel(lot);
    if (info == null) return null;
    return g.pt(info.anchor) + const Offset(0, -34);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = controller.type;
    final g = geometry.value;
    final a = assets;
    if (t == null || g == null || a == null) return;
    final previews = engine.placementPreviews(t);
    final sel = controller.selected;
    for (final e in previews.entries) {
      final c = centerOf(g, a, e.key);
      if (c == null) continue;
      if (_hidden(Rect.fromCircle(center: c, radius: badge / 2 + 6))) continue;
      final isSel = sel == e.key;
      final col = placementColor(e.value.score);
      final r = badge / 2 + (isSel ? 5 : 0);
      canvas.drawCircle(c + const Offset(0, 2), r, Paint()..color = const Color(0x55000000));
      canvas.drawCircle(c, r, Paint()..color = col);
      canvas.drawCircle(
          c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = isSel ? 4 : 2.5..color = isSel ? Pal.gold : Colors.white);
      _text(canvas, _signed(e.value.score), c, 15, Colors.white);
    }
    if (sel != null && previews.containsKey(sel)) {
      final from = centerOf(g, a, sel);
      if (from == null) return;
      for (final n in previews[sel]!.neighbors.entries) {
        final to = centerOf(g, a, n.key);
        if (to == null || n.value.abs() < 0.5) continue;
        final col = placementColor(n.value);
        final v = to - from;
        final len = v.distance;
        if (len < 60) continue;
        final u = v / len;
        final p0 = from + u * (badge / 2 + 6), p1 = to - u * (badge / 2 + 8);
        canvas.drawLine(p0, p1, Paint()..color = col..strokeWidth = 5..strokeCap = StrokeCap.round);
        final ang = math.atan2(u.dy, u.dx);
        final head = Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p1.dx - 14 * math.cos(ang - 0.45), p1.dy - 14 * math.sin(ang - 0.45))
          ..lineTo(p1.dx - 14 * math.cos(ang + 0.45), p1.dy - 14 * math.sin(ang + 0.45))
          ..close();
        canvas.drawPath(head, Paint()..color = col);
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        if (_hidden(Rect.fromCenter(center: mid, width: 38, height: 22)) || _hidden(Rect.fromCircle(center: to, radius: badge / 2))) continue;
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: mid, width: 38, height: 22), const Radius.circular(11)), Paint()..color = col);
        _text(canvas, _signed(n.value), mid, 13, Colors.white);
      }
    }
    final from = controller.moveFrom;
    if (from != null) {
      final c = centerOf(g, a, from);
      if (c != null) {
        canvas.drawCircle(c, badge / 2 + 4, Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = Pal.gold);
      }
    }
  }

  void _text(Canvas canvas, String s, Offset c, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: FontWeight.w900, color: color, height: 1.0)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant PlacementPainter old) => true;
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(3, 3), Offset(s.width - 3, s.height - 3), p);
    canvas.drawLine(Offset(s.width - 3, 3), Offset(3, s.height - 3), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Bottom-slot content while placing: Cancel, a one-line hint, Confirm (>= 48 dp each).
class PlacementBar extends StatelessWidget {
  const PlacementBar({super.key, required this.engine, required this.controller, required this.onConfirm});
  final GameEngine engine;
  final PlacementController controller;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, engine]),
      builder: (context, _) {
        final t = controller.type;
        if (t == null) return const SizedBox.shrink();
        final sel = controller.selected;
        final moving = controller.moving;
        final cost = moving
            ? (engine.moveCost(controller.moveFrom!) ?? 0)
            : engine.buildingTypes.firstWhere((v) => v.id == t).cost;
        final hint = sel == null ? (moving ? l.placeMoveHint : l.placePickLot) : buildingTypeName(l, t);
        final label = moving ? l.placeMoveHere(fmtNum(cost)) : l.placeBuildHere(fmtNum(cost));
        return Container(
          decoration: BoxDecoration(
            color: Pal.ink.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(Ds.rMd + 2),
            border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
            boxShadow: Ds.shadowFloat,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(children: [
            SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                key: const ValueKey('placement-cancel'),
                tooltip: l.placeCancel,
                onPressed: controller.cancel,
                icon: CustomPaint(size: const Size(22, 22), painter: _CrossPainter()),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(hint,
                    maxLines: 3,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.1)),
              ),
            ),
            ChunkyButton(
              key: const ValueKey('placement-confirm'),
              onTap: sel == null ? null : onConfirm,
              enabled: sel != null,
              color: Ds.primary,
              height: 48,
              radius: Ds.rMd,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(label, style: DsText.button.copyWith(fontSize: 13)),
            ),
          ]),
        );
      },
    );
  }
}

/// The type list opened by the Build button (a bottom sheet <= 55 % of the screen). Returns the chosen type id.
Future<String?> showBuildPalette(BuildContext context, GameEngine engine) {
  final h = MediaQuery.sizeOf(context).height;
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: Ds.sheetAnimation,
    constraints: BoxConstraints(maxHeight: h * 0.55),
    builder: (ctx) {
      final l = AppLocalizations.of(ctx);
      final types = engine.buildingTypes;
      return SheetSurface(
        padding: EdgeInsets.zero,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.only(top: Ds.s6), child: SheetHandle()),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 4, 2),
            child: SheetHeader(title: l.palTitle, closeKey: const ValueKey('palette-close'), onClose: () => Navigator.of(ctx).pop()),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: types.length,
              itemBuilder: (_, i) {
                final t = types[i];
                final ok = t.unlocked && t.freeParcels > 0;
                return InkWell(
                  key: ValueKey('palette-${t.id}'),
                  onTap: ok ? () => Navigator.of(ctx).pop(t.id) : null,
                  child: Opacity(
                    opacity: ok ? 1 : 0.5,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Row(children: [
                          AtlasImage(t.icon, size: 44),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                              Text(buildingTypeName(l, t.id), style: DsText.body.copyWith(fontWeight: FontWeight.w900)),
                              Text(t.unlocked ? l.palFree(t.freeParcels) : l.palLocked,
                                  style: DsText.label.copyWith(fontWeight: FontWeight.w700)),
                            ]),
                          ),
                          Text(fmtNum(t.cost),
                              style: DsText.number.copyWith(fontSize: 14, color: t.canAfford ? Ds.money : Ds.textSecondary)),
                        ]),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ]),
      );
    },
  );
}
