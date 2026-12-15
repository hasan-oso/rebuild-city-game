import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omranha/ui/chunky.dart';
import 'package:omranha/ui/slots.dart';

/// One tappable thing found on screen.
class Hit {
  Hit(this.element, this.rect, this.label);
  final Element element;
  final Rect rect;
  final String label;
  @override
  String toString() => '$label ${rect.left.toStringAsFixed(0)},${rect.top.toStringAsFixed(0)} ${rect.width.toStringAsFixed(0)}x${rect.height.toStringAsFixed(0)}';
}

bool _tappable(Widget w) =>
    w is ChunkyButton ||
    w is IconButton ||
    w is InkWell ||
    w is TextButton ||
    w is ElevatedButton ||
    (w is GestureDetector && (w.onTap != null || w.onLongPress != null));

bool _hiddenAbove(Element e) {
  var hidden = false;
  e.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Offstage && w.offstage) hidden = true;
    if (w is IgnorePointer && w.ignoring) hidden = true;
    if (w is Opacity && w.opacity == 0) hidden = true;
    if (w is Visibility && !w.visible) hidden = true;
    if (w is AnimatedOpacity && w.opacity == 0) hidden = true;
    return !hidden;
  });
  return hidden;
}

/// The outermost tappable elements of the HUD layer: full-screen gesture catchers (the map) and elements that
/// belong to a route on top (dialogs) are not part of the main-screen check unless [includeMap].
List<Hit> collectTappables(WidgetTester t, Size screen, {bool includeMap = false}) {
  final out = <Hit>[];
  final cands = <Element>[];
  for (final e in find.byWidgetPredicate(_tappable).evaluate()) {
    cands.add(e);
  }
  final set = cands.toSet();
  for (final e in cands) {
    var nested = false;
    e.visitAncestorElements((a) {
      if (set.contains(a)) {
        nested = true;
        return false;
      }
      return true;
    });
    if (nested || _hiddenAbove(e)) continue;
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) continue;
    final r = ro.localToGlobal(Offset.zero) & ro.size;
    if (r.isEmpty) continue;
    if (!includeMap && r.width * r.height > screen.width * screen.height * 0.35) continue;
    out.add(Hit(e, r, e.widget.runtimeType.toString()));
  }
  return out;
}

/// Pairs of tappables whose rectangles intersect (touching edges are fine).
List<String> overlaps(List<Hit> hits) {
  final bad = <String>[];
  for (var i = 0; i < hits.length; i++) {
    for (var j = i + 1; j < hits.length; j++) {
      final a = hits[i].rect.deflate(0.5);
      final b = hits[j].rect.deflate(0.5);
      if (a.overlaps(b)) bad.add('${hits[i]}  X  ${hits[j]}');
    }
  }
  return bad;
}

/// Tappables smaller than [min] dp in either direction.
List<String> tooSmall(List<Hit> hits, {double min = 48}) =>
    [for (final h in hits) if (h.rect.width < min - 0.5 || h.rect.height < min - 0.5) h.toString()];

/// Text problems on screen: font below [minSp], text cut with an ellipsis, text that overflows its box.
List<String> textProblems(WidgetTester t, {double minSp = 12}) {
  final bad = <String>[];
  for (final e in find.byType(RichText).evaluate()) {
    if (_hiddenAbove(e)) continue;
    final ro = e.renderObject;
    if (ro is! RenderParagraph || !ro.hasSize) continue;
    final w = e.widget as RichText;
    final txt = w.text.toPlainText();
    if (txt.trim().isEmpty) continue;
    final sz = w.text.style?.fontSize;
    if (sz != null && sz < minSp - 0.01) bad.add('"$txt" is ${sz}sp');
    if (ro.didExceedMaxLines && w.overflow == TextOverflow.ellipsis) bad.add('"$txt" cut with ...');
  }
  return bad;
}

/// Share of the screen the visible slot boxes cover (union of their rectangles).
double coveredShare(WidgetTester t, Size screen) {
  final rects = <Rect>[];
  for (final e in find.byType(SlotBox).evaluate()) {
    final w = e.widget as SlotBox;
    if (_hiddenAbove(e)) continue;
    if (w.slot == HudSlot.toast || w.slot == HudSlot.tray) continue;
    rects.add(w.layout.rect(w.slot));
  }
  var area = 0.0;
  for (var i = 0; i < rects.length; i++) {
    area += rects[i].width * rects[i].height;
    for (var j = 0; j < i; j++) {
      final x = rects[i].intersect(rects[j]);
      if (!x.isEmpty && x.width > 0 && x.height > 0) area -= x.width * x.height;
    }
  }
  return area / (screen.width * screen.height);
}

/// Only the tappables that live under a widget of type [T] (a dialog above the map): the check of one screen.
List<Hit> hitsUnder<T extends Widget>(List<Hit> all) {
  final out = <Hit>[];
  for (final h in all) {
    var inside = false;
    h.element.visitAncestorElements((a) {
      if (a.widget is T) {
        inside = true;
        return false;
      }
      return true;
    });
    if (inside) out.add(h);
  }
  return out;
}

/// The part of every hit that really shows: scrolled-out and half-scrolled list items are cut to their viewport
/// (hits fully outside a viewport are dropped). Use the result for [overlaps]; [tooSmall] looks at the full size.
List<Hit> clippedToViewports(List<Hit> hits) {
  final out = <Hit>[];
  for (final h in hits) {
    var r = h.rect;
    h.element.visitAncestorElements((a) {
      final ro = a.renderObject;
      if (ro is RenderBox && ro is RenderAbstractViewport && ro.hasSize) {
        final box = ro;
        r = r.intersect(box.localToGlobal(Offset.zero) & box.size);
      }
      return !r.isEmpty;
    });
    if (!r.isEmpty && r.width > 0 && r.height > 0) out.add(Hit(h.element, r, h.label));
  }
  return out;
}
