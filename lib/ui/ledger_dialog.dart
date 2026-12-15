import 'package:flutter/material.dart';

import '../art/palette.dart';
import '../audio/sfx.dart';
import '../game/format.dart';
import '../game/ledger.dart';
import 'chunky.dart';
import 'design.dart';
import 'hub_widgets.dart' show kHubGoldBg;

/// Hidden diagnostic dialog for the owner and testing (`DEBUG_LEDGER=true`).
/// Displays real-time breakdown of coins earned by source, ad counts, active play time,
/// upgrade counts, and disaster milestones.
class EconomyLedgerDialog extends StatelessWidget {
  const EconomyLedgerDialog({super.key, required this.ledger});

  final EconomyLedger ledger;

  String _fmtTime(double seconds) {
    final s = seconds.toInt();
    final m = s ~/ 60;
    final r = s % 60;
    return '$m:${r.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final total = ledger.totalCoins;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ChunkyPanel(
        color: Ds.surface,
        radius: 26,
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(child: Text('📊 سجل الاقتصاد (Diagnosis)', style: DsText.title)),
                  DsCloseButton(onTap: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 12),

              // Overview Cards
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: kHubGoldBg,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Pal.gold, width: Ds.strokeThick),
                  boxShadow: Ds.shadowCard,
                ),
                child: Column(
                  children: [
                    _InfoRow('⏱️ زمن اللعب النشط', _fmtTime(ledger.activePlaySeconds)),
                    const SizedBox(height: 6),
                    _InfoRow('💰 إجمالي النقود المكتسبة', fmtNum(total)),
                    const SizedBox(height: 6),
                    _InfoRow('🏗️ عدد الترقيات المنجزة', '${ledger.upgradesCount}'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Income by Source
              const Text(
                '💰 مصادر الدخل والتقدم:',
                style: DsText.heading,
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Ds.surfaceRaised,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
                  boxShadow: Ds.shadowCard,
                ),
                child: Column(
                  children: ledger.breakdown.entries.map((e) {
                    final pct = total > 0 ? (e.value / total * 100).toStringAsFixed(1) : '0.0';
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          Text(
                            '${fmtNum(e.value)} ($pct%)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: e.value > 0 ? Pal.cashDark : Pal.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Rewarded Ads Breakdown
              const Text(
                '📺 إحصائيات الإعلانات بمكافأة:',
                style: DsText.heading,
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Ds.surfaceRaised,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
                  boxShadow: Ds.shadowCard,
                ),
                child: ledger.adCounts.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'لم تتم مشاهدة أي إعلان حتى الآن.',
                          style: TextStyle(color: Pal.inkSoft, fontSize: 13),
                        ),
                      )
                    : Column(
                        children: ledger.adCounts.entries.map((e) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                Text(
                                  '${e.value} مرة',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Pal.purpleDark),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 16),

              // Disaster Events Log
              const Text(
                '🌪️ سجل الكوارث بالمرحلة:',
                style: DsText.heading,
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Ds.surfaceRaised,
                  borderRadius: BorderRadius.circular(Ds.rMd),
                  border: Border.all(color: Ds.hairline, width: Ds.strokeThin),
                  boxShadow: Ds.shadowCard,
                ),
                child: ledger.disasters.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'لم تقع أي كارثة بعد.',
                          style: TextStyle(color: Pal.inkSoft, fontSize: 13),
                        ),
                      )
                    : Column(
                        children: ledger.disasters.map((d) {
                          return Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '🚨 نوع الكارثة: ${d.type}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: Pal.danger),
                                ),
                                const SizedBox(height: 4),
                                Text('• وقت الإنذار: ${_fmtTime(d.warnedAt)}'),
                                Text('• وقت الاصطدام: ${d.impactAt > 0 ? _fmtTime(d.impactAt) : "قيد الانتظار"}'),
                                Text('• كلفة الضرر: ${fmtNum(d.damageCoins)} عملة'),
                                Text('• توفر ملجأ/استعداد: ${d.hadShelter ? "نعم ✅" : "لا ❌"}'),
                                Text('• وقت التعافي والحل: ${d.resolvedAt > 0 ? _fmtTime(d.resolvedAt) : "جاري الحل"}'),
                                const Divider(),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 16),

              ChunkyButton(
                onTap: () {
                  SfxPlayer.instance.play(Sfx.tap);
                  Navigator.pop(context);
                },
                color: Ds.secondary,
                height: 48,
                child: const Text('إغلاق السجل', style: DsText.button),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Pal.purpleDark)),
      ],
    );
  }
}
