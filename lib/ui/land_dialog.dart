import 'dart:async';

import 'package:flutter/material.dart';

import '../art/icon_art.dart';
import '../game/engine.dart';
import '../l10n/gen/app_localizations.dart';
import 'atlas_image.dart';
import 'chunky.dart';
import 'city_hub.dart';
import 'city_widgets.dart';
import 'dialogs.dart';
import 'low_money.dart';

/// The Land dialog: the purchasable districts with their state, parcel count and price. A tap on a "for sale"
/// board on the map opens it on that district.
class LandDialog extends StatefulWidget {
  const LandDialog({super.key, required this.engine, this.district, this.onSpent});
  final GameEngine engine;

  /// District to highlight.
  final String? district;
  final SpendCallback? onSpent;

  @override
  State<LandDialog> createState() => _LandDialogState();
}

class _LandDialogState extends State<LandDialog> {
  final ValueNotifier<int> _rev = ValueNotifier(0);
  final GlobalKey _focusKey = GlobalKey();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 400), (_) => _refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _focusKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 250), alignment: 0.3);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rev.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) _rev.value++;
  }

  void _act(BuildContext ctx, double cost, bool Function() action) {
    final from = screenCenterOf(ctx);
    if (action() && from != null) widget.onSpent?.call(from, cost);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DialogShell(
      title: l.hubTabLand,
      header: const AtlasImage('land_sign', size: 96, fallback: GameIcon.fit),
      child: ValueListenableBuilder<int>(
        valueListenable: _rev,
        builder: (context, _, _) => Column(mainAxisSize: MainAxisSize.min, children: [
          LandList(engine: widget.engine, act: _act, focus: widget.district, focusKey: _focusKey),
          // "You need X more": the strip an unaffordable purchase opens (scrolled into view when it appears)
          const LowMoneySlot(padding: EdgeInsets.only(top: 8)),
        ]),
      ),
      actions: [dialogFull(ChunkyButton(onTap: () => Navigator.pop(context), child: Text(l.close)))],
    );
  }
}
