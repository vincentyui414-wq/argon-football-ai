import 'package:flutter/material.dart';

import '../models/match_models.dart';
import '../services/poisson_engine.dart';
import '../theme/app_theme.dart';

class ValueCalculatorScreen extends StatefulWidget {
  final List<FootballMatch> availableMatches;
  final FootballMatch? preselectedMatch;

  const ValueCalculatorScreen({
    super.key,
    required this.availableMatches,
    this.preselectedMatch,
  });

  @override
  State<ValueCalculatorScreen> createState() => _ValueCalculatorScreenState();
}

class _ValueCalculatorScreenState extends State<ValueCalculatorScreen> {
  FootballMatch? _selectedMatch;
  int _toolMode = 0; // 0 = HAD/HIL EV + Shin去水, 1 = 合成DNB ($10拆注), 2 = 尾關鎖利對沖
  bool _is1X2Mode = true;
  double _hilLine = 3.5; // 1.5, 2.5, 3.5, 4.5 (HKJC frequently uses 3.5 instead of 2.5)

  final _bankrollCtrl = TextEditingController(text: '2000');

  // 1X2 controllers
  final _homeOddsCtrl = TextEditingController(text: '2.10');
  final _drawOddsCtrl = TextEditingController(text: '3.25');
  final _awayOddsCtrl = TextEditingController(text: '3.10');
  final _homeProbCtrl = TextEditingController(text: '48.0');
  final _drawProbCtrl = TextEditingController(text: '26.0');
  final _awayProbCtrl = TextEditingController(text: '26.0');

  // O/U (HIL 1.5 / 2.5 / 3.5 / 4.5) controllers
  final _overOddsCtrl = TextEditingController(text: '2.15');
  final _underOddsCtrl = TextEditingController(text: '1.62');
  final _overProbCtrl = TextEditingController(text: '42.0');
  final _underProbCtrl = TextEditingController(text: '58.0');

  // Synthetic DNB controllers
  final _dnbTotalStakeCtrl = TextEditingController(text: '100');
  final _dnbTeamOddsCtrl = TextEditingController(text: '2.10');
  final _dnbDrawOddsCtrl = TextEditingController(text: '3.25');

  // Parlay Hedge Lock controllers
  final _parlayStakeCtrl = TextEditingController(text: '50');
  final _parlayPayoutCtrl = TextEditingController(text: '1200');
  final _hedgeOppositeOddsCtrl = TextEditingController(text: '2.40');

  @override
  void initState() {
    super.initState();
    if (widget.preselectedMatch != null) {
      _applyMatch(widget.preselectedMatch!);
    }
  }

  @override
  void didUpdateWidget(covariant ValueCalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preselectedMatch != null &&
        widget.preselectedMatch?.id != oldWidget.preselectedMatch?.id) {
      _applyMatch(widget.preselectedMatch!);
    }
  }

  void _syncHilProbsForLine(PoissonPrediction pred, double line) {
    double overP;
    if (line <= 1.5) {
      overP = pred.over15Prob;
    } else if (line <= 2.5) {
      overP = pred.over25Prob;
    } else if (line <= 3.5) {
      overP = pred.over35Prob;
    } else {
      overP = pred.over45Prob;
    }
    _overProbCtrl.text = (overP * 100).toStringAsFixed(1);
    _underProbCtrl.text = ((1.0 - overP) * 100).toStringAsFixed(1);
  }

  void _applyMatch(FootballMatch match) {
    final pred = match.prediction;
    setState(() {
      _selectedMatch = match;
      if (pred != null) {
        _homeProbCtrl.text = (pred.homeWinProb * 100).toStringAsFixed(1);
        _drawProbCtrl.text = (pred.drawProb * 100).toStringAsFixed(1);
        _awayProbCtrl.text = (pred.awayWinProb * 100).toStringAsFixed(1);
        _hilLine = pred.hkjcLikelyHilLine;
        _syncHilProbsForLine(pred, _hilLine);
      }
      if (match.odds != null) {
        if (match.odds!.homeDecimal != null) {
          _homeOddsCtrl.text = match.odds!.homeDecimal!.toStringAsFixed(2);
          _dnbTeamOddsCtrl.text = match.odds!.homeDecimal!.toStringAsFixed(2);
        }
        if (match.odds!.drawDecimal != null) {
          _drawOddsCtrl.text = match.odds!.drawDecimal!.toStringAsFixed(2);
          _dnbDrawOddsCtrl.text = match.odds!.drawDecimal!.toStringAsFixed(2);
        }
        if (match.odds!.awayDecimal != null) {
          _awayOddsCtrl.text = match.odds!.awayDecimal!.toStringAsFixed(2);
        }
        if (_hilLine == 2.5 && match.odds!.over25Decimal != null) {
          _overOddsCtrl.text = match.odds!.over25Decimal!.toStringAsFixed(2);
        }
        if (_hilLine == 2.5 && match.odds!.under25Decimal != null) {
          _underOddsCtrl.text = match.odds!.under25Decimal!.toStringAsFixed(2);
        }
      }
    });
  }

  @override
  void dispose() {
    _bankrollCtrl.dispose();
    _homeOddsCtrl.dispose();
    _drawOddsCtrl.dispose();
    _awayOddsCtrl.dispose();
    _homeProbCtrl.dispose();
    _drawProbCtrl.dispose();
    _awayProbCtrl.dispose();
    _overOddsCtrl.dispose();
    _underOddsCtrl.dispose();
    _overProbCtrl.dispose();
    _underProbCtrl.dispose();
    _dnbTotalStakeCtrl.dispose();
    _dnbTeamOddsCtrl.dispose();
    _dnbDrawOddsCtrl.dispose();
    _parlayStakeCtrl.dispose();
    _parlayPayoutCtrl.dispose();
    _hedgeOppositeOddsCtrl.dispose();
    super.dispose();
  }

  double _parse(TextEditingController c, {double fallback = 0}) =>
      double.tryParse(c.text.trim()) ?? fallback;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        // Argon 4.0 Tool Switcher
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('EV + Shin 去水')),
            ButtonSegment(value: 1, label: Text('合成 DNB (\$10)')),
            ButtonSegment(value: 2, label: Text('尾關鎖利對沖')),
          ],
          selected: {_toolMode},
          onSelectionChanged: (s) => setState(() => _toolMode = s.first),
        ),
        const SizedBox(height: 12),
        if (_toolMode == 0) _buildEvShinTool(),
        if (_toolMode == 1) _buildSyntheticDnbTool(),
        if (_toolMode == 2) _buildParlayHedgeTool(),
      ],
    );
  }

  Widget _buildEvShinTool() {
    final bankroll = _parse(_bankrollCtrl, fallback: 0).clamp(0.0, 1e9);

    final List<ValueOpportunity> results;
    double impliedSum = 0;

    if (_is1X2Mode) {
      final hOdds = _parse(_homeOddsCtrl, fallback: 2.0);
      final dOdds = _parse(_drawOddsCtrl, fallback: 3.2);
      final aOdds = _parse(_awayOddsCtrl, fallback: 3.0);
      final hProb = _parse(_homeProbCtrl, fallback: 40) / 100.0;
      final dProb = _parse(_drawProbCtrl, fallback: 30) / 100.0;
      final aProb = _parse(_awayProbCtrl, fallback: 30) / 100.0;

      if (hOdds > 1) impliedSum += 1 / hOdds;
      if (dOdds > 1) impliedSum += 1 / dOdds;
      if (aOdds > 1) impliedSum += 1 / aOdds;

      final shin = PoissonEngine.shinDevig([hOdds, dOdds, aOdds]);
      results = [
        PoissonEngine.evaluateSelection(
          marketLabel: _selectedMatch != null
              ? '主勝 (${_selectedMatch!.home.shortName})'
              : '主勝',
          hkjcPoolCode: 'HAD',
          modelProbability: hProb,
          decimalOdds: hOdds,
          shinDevigProbability: shin[0],
          signalAgreementScore: 5,
        ),
        PoissonEngine.evaluateSelection(
          marketLabel: '和局',
          hkjcPoolCode: 'HAD',
          modelProbability: dProb,
          decimalOdds: dOdds,
          shinDevigProbability: shin[1],
          signalAgreementScore: 5,
        ),
        PoissonEngine.evaluateSelection(
          marketLabel: _selectedMatch != null
              ? '客勝 (${_selectedMatch!.away.shortName})'
              : '客勝',
          hkjcPoolCode: 'HAD',
          modelProbability: aProb,
          decimalOdds: aOdds,
          shinDevigProbability: shin[2],
          signalAgreementScore: 5,
        ),
      ];
    } else {
      final oOdds = _parse(_overOddsCtrl, fallback: 1.85);
      final uOdds = _parse(_underOddsCtrl, fallback: 1.85);
      final oProb = _parse(_overProbCtrl, fallback: 50) / 100.0;
      final uProb = _parse(_underProbCtrl, fallback: 50) / 100.0;

      if (oOdds > 1) impliedSum += 1 / oOdds;
      if (uOdds > 1) impliedSum += 1 / uOdds;

      final shin = PoissonEngine.shinDevig([oOdds, uOdds]);
      results = [
        PoissonEngine.evaluateSelection(
          marketLabel: '入球大 ${_hilLine.toStringAsFixed(1)}',
          hkjcPoolCode: 'HIL',
          modelProbability: oProb,
          decimalOdds: oOdds,
          shinDevigProbability: shin[0],
          signalAgreementScore: 5,
        ),
        PoissonEngine.evaluateSelection(
          marketLabel: '入球細 ${_hilLine.toStringAsFixed(1)}',
          hkjcPoolCode: 'HIL',
          modelProbability: uProb,
          decimalOdds: uOdds,
          shinDevigProbability: shin[1],
          signalAgreementScore: 5,
        ),
      ];
    }

    final payoutRate = impliedSum > 0 ? (1.0 / impliedSum) * 100.0 : 0.0;
    final overround = impliedSum > 0 ? (impliedSum - 1.0) * 100.0 : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '快速帶入今日賽事 Argon 4.0 模型勝率',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: widget.availableMatches
                          .any((m) => m.id == _selectedMatch?.id)
                      ? _selectedMatch?.id
                      : null,
                  isExpanded: true,
                  dropdownColor: AppTheme.surfaceElevated,
                  hint: const Text(
                    '選擇一場賽事（或手動輸入馬會賠率）',
                    style: TextStyle(fontSize: 13),
                  ),
                  items: widget.availableMatches
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(
                              '${m.countryFlag} ${m.home.shortName} vs ${m.away.shortName}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ))
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final found = widget.availableMatches
                        .where((m) => m.id == id)
                        .firstOrNull;
                    if (found != null) _applyMatch(found);
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('HAD 主客和 (\$10)')),
                    ButtonSegment(value: false, label: Text('HIL 入球大細 (\$10)')),
                  ],
                  selected: {_is1X2Mode},
                  onSelectionChanged: (s) =>
                      setState(() => _is1X2Mode = s.first),
                ),
                if (!_is1X2Mode) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        '馬會球盤線：',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      ...[1.5, 2.5, 3.5, 4.5].map((line) {
                        final active = _hilLine == line;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _hilLine = line;
                                if (_selectedMatch?.prediction != null) {
                                  _syncHilProbsForLine(
                                    _selectedMatch!.prediction!,
                                    line,
                                  );
                                }
                              });
                            },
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
                                '${line.toStringAsFixed(1)} 球',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: active
                                      ? AppTheme.valueGold
                                      : AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '輸入足智彩賠率 (HKJC)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '返還 ${payoutRate.toStringAsFixed(1)}% · 抽水 ${overround.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.accentCyan,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_is1X2Mode) ...[
                  _OddsProbRow(
                    label: '主勝',
                    oddsCtrl: _homeOddsCtrl,
                    probCtrl: _homeProbCtrl,
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  _OddsProbRow(
                    label: '和局',
                    oddsCtrl: _drawOddsCtrl,
                    probCtrl: _drawProbCtrl,
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  _OddsProbRow(
                    label: '客勝',
                    oddsCtrl: _awayOddsCtrl,
                    probCtrl: _awayProbCtrl,
                    onChanged: () => setState(() {}),
                  ),
                ] else ...[
                  _OddsProbRow(
                    label: '大 ${_hilLine.toStringAsFixed(1)}',
                    oddsCtrl: _overOddsCtrl,
                    probCtrl: _overProbCtrl,
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  _OddsProbRow(
                    label: '細 ${_hilLine.toStringAsFixed(1)}',
                    oddsCtrl: _underOddsCtrl,
                    probCtrl: _underProbCtrl,
                    onChanged: () => setState(() {}),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _bankrollCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: '本金預算 (HK\$) — Argon 4.0 1/4 凱利注碼',
                    prefixText: 'HK\$ ',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Argon 4.0 Shin 去水 & 1.60–2.50 黃金賠率帶評估',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        ...results.map((r) {
          final isSTier = r.tier == ArgonTier.sTier;
          final isValue = r.isValue;
          final statusColor = isSTier
              ? AppTheme.pitchGreen
              : (isValue ? AppTheme.valueGold : AppTheme.dangerRed);
          final suggestedStake = bankroll * (r.quarterKellyPercent / 100.0);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${r.marketLabel} @ ${r.decimalOdds.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            r.tier.shortLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (r.warningLabel != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        r.warningLabel!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.dangerRed,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _StatChip(
                          label: '模型 / Shin去水',
                          value:
                              '${(r.modelProbability * 100).toStringAsFixed(1)}% / ${(r.shinDevigProbability * 100).toStringAsFixed(1)}%',
                        ),
                        _StatChip(
                          label: '純優勢 α',
                          value:
                              '${r.edge >= 0 ? '+' : ''}${(r.edge * 100).toStringAsFixed(1)}%',
                          valueColor: r.edge >= 0.035
                              ? AppTheme.pitchGreen
                              : AppTheme.textSecondary,
                        ),
                        _StatChip(
                          label: 'EV',
                          value:
                              '${r.expectedValue >= 0 ? '+' : ''}${(r.expectedValue * 100).toStringAsFixed(1)}%',
                          valueColor: statusColor,
                        ),
                        _StatChip(
                          label: '1/4 凱利',
                          value: isValue && bankroll > 0
                              ? 'HK\$${suggestedStake.toStringAsFixed(0)}'
                              : 'Pass',
                          valueColor: isValue
                              ? AppTheme.valueGold
                              : AppTheme.textSecondary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        const Text(
          '馬會鐵律：HAD / HHA / HIL / CHL / CRS 每注 \$10 起可過關；亞洲讓球盤 HDC 每注最低 \$200 嚴禁混入 \$10 過關。',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildSyntheticDnbTool() {
    final totalStake = _parse(_dnbTotalStakeCtrl, fallback: 100);
    final teamOdds = _parse(_dnbTeamOddsCtrl, fallback: 2.10);
    final drawOdds = _parse(_dnbDrawOddsCtrl, fallback: 3.25);
    final res = PoissonEngine.computeSyntheticDnb(
      totalStake: totalStake,
      teamWinOdds: teamOdds,
      drawOdds: drawOdds,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '合成平手盤 Synthetic DNB (\$10 HAD 拆注)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.pitchGreen,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '利用馬會 HAD 主/客勝 + 和局按比例拆注，模擬「和局退回本金 (DNB)」效果，無需觸發亞洲讓球 HDC \$200 最低投注門檻。',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _dnbTotalStakeCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '總注碼 (HK\$)',
                prefixText: 'HK\$ ',
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _dnbTeamOddsCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: '心水隊勝賠率'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _dnbDrawOddsCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(labelText: '和局賠率'),
                  ),
                ),
              ],
            ),
            const Divider(height: 24, color: AppTheme.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatChip(
                  label: '買「心水隊勝」',
                  value: 'HK\$${res.winStake.toStringAsFixed(1)}',
                  valueColor: AppTheme.pitchGreen,
                ),
                _StatChip(
                  label: '買「和局」回本',
                  value: 'HK\$${res.drawStake.toStringAsFixed(1)}',
                  valueColor: AppTheme.accentCyan,
                ),
                _StatChip(
                  label: '等效 DNB 賠率',
                  value: res.effectiveOdds.toStringAsFixed(2),
                  valueColor: AppTheme.valueGold,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParlayHedgeTool() {
    final origStake = _parse(_parlayStakeCtrl, fallback: 50);
    final payout = _parse(_parlayPayoutCtrl, fallback: 1200);
    final oppOdds = _parse(_hedgeOppositeOddsCtrl, fallback: 2.40);
    final res = PoissonEngine.computeParlayHedge(
      originalStake: origStake,
      potentialPayout: payout,
      liveOppositeOdds: oppOdds,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '過關尾關鎖利對沖計數機 (Argon 4.0)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.valueGold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '當前面 N-1 關全中，只剩最後一關未開／走地中時，計算對家落注金額以鎖定無論賽果如何都穩袋利潤（公式：S_hedge = 預計派彩 ÷ 走地對家賠率）。',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _parlayStakeCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '原過關單總本金 (HK\$)',
                prefixText: 'HK\$ ',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _parlayPayoutCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '過關全中預計派彩 (HK\$)',
                prefixText: 'HK\$ ',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _hedgeOppositeOddsCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '尾關對家即場／開賽賠率',
              ),
            ),
            const Divider(height: 24, color: AppTheme.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatChip(
                  label: '建議對家對沖注碼',
                  value: 'HK\$${res.hedgeStake.toStringAsFixed(1)}',
                  valueColor: AppTheme.accentCyan,
                ),
                _StatChip(
                  label: '無風險鎖定淨利潤',
                  value:
                      '${res.guaranteedProfit >= 0 ? '+' : ''}HK\$${res.guaranteedProfit.toStringAsFixed(1)}',
                  valueColor: res.guaranteedProfit >= 0
                      ? AppTheme.pitchGreen
                      : AppTheme.dangerRed,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OddsProbRow extends StatelessWidget {
  final String label;
  final TextEditingController oddsCtrl;
  final TextEditingController probCtrl;
  final VoidCallback onChanged;

  const _OddsProbRow({
    required this.label,
    required this.oddsCtrl,
    required this.probCtrl,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: TextField(
            controller: oddsCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: '馬會賠率',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: probCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => onChanged(),
            decoration: const InputDecoration(
              labelText: '模型勝率 (%)',
              suffixText: '%',
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatChip({
    required this.label,
    required this.value,
    this.valueColor,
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
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
