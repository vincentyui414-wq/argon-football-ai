import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/match_models.dart';
import '../services/parlay_engine.dart';
import '../theme/app_theme.dart';

class ParlayBuilderCard extends StatefulWidget {
  final List<FootballMatch> matches;
  final void Function(FootballMatch match)? onTapMatch;

  const ParlayBuilderCard({
    super.key,
    required this.matches,
    this.onTapMatch,
  });

  @override
  State<ParlayBuilderCard> createState() => _ParlayBuilderCardState();
}

class _ParlayBuilderCardState extends State<ParlayBuilderCard> {
  int _selectedLegs = 4; // 2..5
  HkjcParlayType _selectedType =
      HkjcParlayType.all.firstWhere((t) => t.code == '4x5');
  double _unitStake = 10.0;

  void _onSelectLegs(int legs) {
    final types = HkjcParlayType.byLegs(legs);
    setState(() {
      _selectedLegs = legs;
      _selectedType = types.first;
    });
  }

  @override
  Widget build(BuildContext context) {
    final availableTypes = HkjcParlayType.byLegs(_selectedLegs);
    final selectedLegs = ParlayEngine.autoSelectLegs(
      matches: widget.matches,
      count: _selectedLegs,
    );
    final hasEnough = selectedLegs.length >= _selectedLegs;
    final calc = hasEnough
        ? ParlayEngine.calculate(
            type: _selectedType,
            legs: selectedLegs,
            unitStake: _unitStake,
          )
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppTheme.valueGold,
                  size: 18,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Argon 4.0 智能過關配對 (2串1 至 5串31)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Step 1: Leg count selector (2 / 3 / 4 / 5 關)
            Row(
              children: [2, 3, 4, 5].map((n) {
                final active = _selectedLegs == n;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: n == 5 ? 0 : 6),
                    child: InkWell(
                      onTap: () => _onSelectLegs(n),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? AppTheme.pitchGreen.withValues(alpha: 0.2)
                              : AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active
                                ? AppTheme.pitchGreen
                                : AppTheme.borderSubtle,
                          ),
                        ),
                        child: Text(
                          '$n 關',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                active ? FontWeight.w800 : FontWeight.w500,
                            color: active
                                ? AppTheme.pitchGreen
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // Step 2: Exact HKJC All-Up formula chips (e.g. 5串1 / 5串5 / 5串6 / 5串10 / 5串16 / 5串20 / 5串26 / 5串31)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: availableTypes.map((t) {
                final active = _selectedType.code == t.code;
                return InkWell(
                  onTap: () => setState(() => _selectedType = t),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? AppTheme.valueGold.withValues(alpha: 0.2)
                          : AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: active
                            ? AppTheme.valueGold
                            : AppTheme.borderSubtle,
                      ),
                    ),
                    child: Text(
                      t.labelZh,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        color: active
                            ? AppTheme.valueGold
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 8),

            // Step 3: Per-line stake selector + Strategy tag
            Row(
              children: [
                Text(
                  '每注：',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                ...[10.0, 20.0, 50.0, 100.0].map((amt) {
                  final active = _unitStake == amt;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => setState(() => _unitStake = amt),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppTheme.accentCyan.withValues(alpha: 0.2)
                              : AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: active
                                ? AppTheme.accentCyan
                                : AppTheme.borderSubtle,
                          ),
                        ),
                        child: Text(
                          '\$${amt.toInt()}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: active
                                ? AppTheme.accentCyan
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const Spacer(),
                Text(
                  _selectedType.strategyTag,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.pitchGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            const Divider(height: 20, color: AppTheme.borderSubtle),

            if (!hasEnough || calc == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  '當日可用賽事不足 $_selectedLegs 場（目前只有 ${selectedLegs.length} 場），請改選較少關數或切換「明日 / 後日」。',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              )
            else ...[
              // Auto-selected Legs List (ordered chronologically for Cash-Out)
              Text(
                '自動配對最佳 $_selectedLegs 關（按開賽時序排列 · 全部 \$10 官方彩池）',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentCyan,
                ),
              ),
              const SizedBox(height: 8),
              ...calc.legs.asMap().entries.map((entry) {
                final idx = entry.key;
                final leg = entry.value;
                final timeStr =
                    DateFormat('HH:mm').format(leg.match.kickoffHkt);
                return InkWell(
                  onTap: widget.onTapMatch != null
                      ? () => widget.onTapMatch!(leg.match)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppTheme.pitchGreen.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.pitchGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${leg.match.home.shortName} vs ${leg.match.away.shortName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                'HKT $timeStr · ${leg.match.leagueNameZh} · [${leg.hkjcPoolCode}] ${leg.marketLabel}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '@ ${leg.decimalOdds.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.valueGold,
                              ),
                            ),
                            Text(
                              '勝率 ${(leg.modelProbability * 100).toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppTheme.pitchGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 8),

              // Summary Metrics Grid
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.bgDark.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MetricCol(
                          label: '總注數 / 本金',
                          value:
                              '${calc.type.totalLines}注 · \$${calc.totalStake.toStringAsFixed(0)}',
                        ),
                        _MetricCol(
                          label: '全中最高派彩',
                          value:
                              '\$${calc.maxPayout.toStringAsFixed(0)} (${calc.maxMultiplier.toStringAsFixed(1)}x)',
                          color: AppTheme.valueGold,
                        ),
                        _MetricCol(
                          label: '組合 EV',
                          value:
                              '${calc.expectedValuePercent >= 0 ? '+' : ''}${calc.expectedValuePercent.toStringAsFixed(1)}%',
                          color: calc.expectedValuePercent >= 0
                              ? AppTheme.pitchGreen
                              : AppTheme.dangerRed,
                        ),
                      ],
                    ),
                    const Divider(height: 18, color: AppTheme.borderSubtle),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MetricCol(
                          label: '全中 $_selectedLegs 關機率',
                          value:
                              '${(calc.allHitProbability * 100).toStringAsFixed(1)}%',
                        ),
                        _MetricCol(
                          label: '有錢收機率',
                          value:
                              '${(calc.anyReturnProbability * 100).toStringAsFixed(1)}%',
                          color: AppTheme.accentCyan,
                        ),
                        _MetricCol(
                          label: '回本/獲利機率',
                          value:
                              '${(calc.profitProbability * 100).toStringAsFixed(1)}%',
                          color: AppTheme.pitchGreen,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Hit-Count Breakdown Table
              const Text(
                '按命中關數預計派彩及機率：',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              ...calc.breakdowns.map((b) {
                final isSingleVal = (b.maxPayout - b.minPayout).abs() < 1.0;
                final payoutStr = isSingleVal
                    ? '\$${b.avgPayout.toStringAsFixed(0)}'
                    : '\$${b.minPayout.toStringAsFixed(0)}–\$${b.maxPayout.toStringAsFixed(0)} (均 \$${b.avgPayout.toStringAsFixed(0)})';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 58,
                        child: Text(
                          '中 ${b.hits} 關',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: Text(
                          '${(b.probability * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.accentCyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '預計派 $payoutStr',
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: b.avgPayout >= calc.totalStake
                                ? AppTheme.pitchGreen
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 4),
              const Text(
                '提示：必須於開賽前 45 分鐘 (T-45) 覆核正選名單；尾關可用「馬會工具 → 尾關鎖利對沖」計算鎖利注碼。',
                style: TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _MetricCol({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: color ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
