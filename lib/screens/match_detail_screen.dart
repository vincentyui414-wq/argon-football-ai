import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/match_models.dart';
import '../services/football_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/match_card.dart';

class MatchDetailScreen extends StatefulWidget {
  final FootballMatch match;
  final FootballApiService apiService;
  final void Function(FootballMatch match)? onOpenCalculator;

  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.apiService,
    this.onOpenCalculator,
  });

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late Future<MatchDetailData> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = widget.apiService.fetchMatchDetail(widget.match);
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    final pred = match.prediction;
    final hktTime = DateFormat('MM/dd (EEE) HH:mm').format(match.kickoffHkt);

    return Scaffold(
      appBar: AppBar(
        title: Text('${match.countryFlag} ${match.leagueNameZh} · Argon 4.0'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'HKT $hktTime${match.venue.isNotEmpty ? ' · ${match.venue}' : ''}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _TeamHeaderColumn(
                          team: match.home,
                          isHome: true,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          children: [
                            if (match.home.score != null &&
                                match.away.score != null)
                              Text(
                                '${match.home.score} - ${match.away.score}',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.pitchGreen,
                                ),
                              )
                            else
                              const Text(
                                'VS',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            const SizedBox(height: 4),
                            if (pred != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Argon 信心 ${pred.confidenceScore}%',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.accentCyan,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _TeamHeaderColumn(
                          team: match.away,
                          isHome: false,
                        ),
                      ),
                    ],
                  ),
                  if (pred != null && pred.insightTags.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: pred.insightTags
                          .map((tag) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: tag.contains('S-Tier') ||
                                          tag.contains('A-Tier')
                                      ? AppTheme.valueGold.withValues(alpha: 0.18)
                                      : AppTheme.pitchGreen
                                          .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: tag.contains('S-Tier') ||
                                            tag.contains('A-Tier')
                                        ? AppTheme.valueGold
                                            .withValues(alpha: 0.5)
                                        : AppTheme.pitchGreen
                                            .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  tag,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: tag.contains('S-Tier') ||
                                            tag.contains('A-Tier')
                                        ? AppTheme.valueGold
                                        : AppTheme.pitchGreen,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                  if (widget.onOpenCalculator != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenCalculator!(match);
                        },
                        icon: const Icon(Icons.calculate_rounded, size: 18),
                        label: const Text('一鍵帶入馬會 EV · Shin 去水 · DNB 拆注'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.valueGold,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Argon 4.0 Trap Alerts & Risk Controls
          if (pred != null &&
              (pred.trapAlerts.isNotEmpty ||
                  pred.crossPoolArbitrageNote != null)) ...[
            _SectionTitle('Argon 4.0 防伏警號與跨彩池套利'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...pred.trapAlerts.map((alert) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerRed.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.dangerRed.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              alert,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.dangerRed,
                              ),
                            ),
                          ),
                        )),
                    if (pred.crossPoolArbitrageNote != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.valueGold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.valueGold.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Text(
                          '🎯 跨彩池抽水套利：${pred.crossPoolArbitrageNote!}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.valueGold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '🛡️ ${pred.inPlayHedgeNote}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Dixon-Coles Bivariate Poisson Prediction Section
          if (pred != null) ...[
            _SectionTitle(
              'Dixon-Coles 雙變量泊松預測 (ρ = ${pred.dixonColesRho})',
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _ProbBox(
                          label: '主勝 HAD',
                          prob: pred.homeWinProb,
                          odds: match.odds?.homeDecimal,
                          color: AppTheme.pitchGreen,
                        ),
                        const SizedBox(width: 8),
                        _ProbBox(
                          label: '和局 HAD',
                          prob: pred.drawProb,
                          odds: match.odds?.drawDecimal,
                          color: AppTheme.drawSlate,
                        ),
                        const SizedBox(width: 8),
                        _ProbBox(
                          label: '客勝 HAD',
                          prob: pred.awayWinProb,
                          odds: match.odds?.awayDecimal,
                          color: AppTheme.accentCyan,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniMetric(
                          label: '主隊預期入球 (λ)',
                          value: pred.homeLambda.toStringAsFixed(2),
                        ),
                        _MiniMetric(
                          label: '總預期入球',
                          value: (pred.homeLambda + pred.awayLambda)
                              .toStringAsFixed(2),
                          highlight: true,
                        ),
                        _MiniMetric(
                          label: '客隊預期入球 (λ)',
                          value: pred.awayLambda.toStringAsFixed(2),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: AppTheme.borderSubtle),
                    const Text(
                      '讓球主客和精算 (HHA · \$10 官方彩池)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.valueGold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniMetric(
                          label: '主 [-1] 淨勝2球+',
                          value:
                              '${(pred.hhaHomeMinus1WinProb * 100).toStringAsFixed(1)}%',
                        ),
                        _MiniMetric(
                          label: '讓球和 [-1] 剛好贏1球',
                          value:
                              '${(pred.hhaHomeMinus1DrawProb * 100).toStringAsFixed(1)}%',
                          highlight: pred.hhaHomeMinus1DrawProb >= 0.25,
                        ),
                        _MiniMetric(
                          label: '客 [+1] 不敗',
                          value:
                              '${(pred.hhaAwayPlus1Prob * 100).toStringAsFixed(1)}%',
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: AppTheme.borderSubtle),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '馬會入球大細 (HIL · 1.5 / 2.5 / 3.5 / 4.5)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentCyan,
                          ),
                        ),
                        if (pred.hkjcLikelyHilLine >= 3.5)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.valueGold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              '馬會常開 3.5 球',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.valueGold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (pred.hkjcLikelyHilLine >= 3.5) ...[
                      const SizedBox(height: 4),
                      const Text(
                        '提示：此場預期入球偏高，外圍開 2.5 時馬會通常取消 2.5 改開 3.5 球盤，建議重點睇大/細 3.5 球。',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniMetric(
                          label: '大 1.5',
                          value: '${(pred.over15Prob * 100).toStringAsFixed(0)}%',
                        ),
                        _MiniMetric(
                          label: '大 2.5',
                          value: '${(pred.over25Prob * 100).toStringAsFixed(0)}%',
                          highlight: pred.hkjcLikelyHilLine == 2.5 &&
                              pred.over25Prob >= 0.55,
                        ),
                        _MiniMetric(
                          label: '大 3.5 / 細 3.5',
                          value:
                              '${(pred.over35Prob * 100).toStringAsFixed(0)}% / ${(pred.under35Prob * 100).toStringAsFixed(0)}%',
                          highlight: pred.hkjcLikelyHilLine >= 3.5,
                        ),
                        _MiniMetric(
                          label: '兩隊入球',
                          value: '${(pred.bttsYesProb * 100).toStringAsFixed(0)}%',
                          highlight: pred.bttsYesProb >= 0.58,
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: AppTheme.borderSubtle),
                    const Text(
                      '最有可能波膽 CRS (Dixon-Coles 修正 · Top 5)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: pred.topCorrectScores
                          .map((cs) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppTheme.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  '${cs.label}  (${(cs.probability * 100).toStringAsFixed(1)}%)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Attack & Defense Stats Comparison
          _SectionTitle('主客場攻防與時間衰減狀態對比'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _ComparisonBar(
                    label: '近 5 場時間衰減狀態分',
                    homeVal: match.home.formScore,
                    awayVal: match.away.formScore,
                    homeText: '${match.home.formScore.toStringAsFixed(0)} 分',
                    awayText: '${match.away.formScore.toStringAsFixed(0)} 分',
                  ),
                  const SizedBox(height: 12),
                  _ComparisonBar(
                    label: '場均入球 (進攻力)',
                    homeVal: match.home.standing?.goalsForPerGame ?? 1.35,
                    awayVal: match.away.standing?.goalsForPerGame ?? 1.35,
                    homeText: (match.home.standing?.goalsForPerGame ?? 1.35)
                        .toStringAsFixed(2),
                    awayText: (match.away.standing?.goalsForPerGame ?? 1.35)
                        .toStringAsFixed(2),
                  ),
                  const SizedBox(height: 12),
                  _ComparisonBar(
                    label: '場均失球 (越低越穩)',
                    homeVal: match.home.standing?.goalsAgainstPerGame ?? 1.35,
                    awayVal: match.away.standing?.goalsAgainstPerGame ?? 1.35,
                    homeText: (match.home.standing?.goalsAgainstPerGame ?? 1.35)
                        .toStringAsFixed(2),
                    awayText: (match.away.standing?.goalsAgainstPerGame ?? 1.35)
                        .toStringAsFixed(2),
                    lowerIsBetter: true,
                  ),
                  const SizedBox(height: 12),
                  _ComparisonBar(
                    label: '今季勝率',
                    homeVal: (match.home.standing?.winRate ?? 0.35) * 100,
                    awayVal: (match.away.standing?.winRate ?? 0.35) * 100,
                    homeText:
                        '${((match.home.standing?.winRate ?? 0.35) * 100).toStringAsFixed(0)}%',
                    awayText:
                        '${((match.away.standing?.winRate ?? 0.35) * 100).toStringAsFixed(0)}%',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Live Fetched Last 5 Games & H2H
          FutureBuilder<MatchDetailData>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final detail = snapshot.data ??
                  const MatchDetailData(
                    homeLastFive: [],
                    awayLastFive: [],
                    h2hMatches: [],
                  );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionTitle('球隊近 5 場戰績'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _RecentListBlock(
                            teamName: '${match.home.shortName} (主)',
                            games: detail.homeLastFive,
                          ),
                          const Divider(height: 22, color: AppTheme.borderSubtle),
                          _RecentListBlock(
                            teamName: '${match.away.shortName} (客)',
                            games: detail.awayLastFive,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SectionTitle('對賽往績 (Head-to-Head)'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: detail.h2hMatches.isEmpty
                          ? const Text(
                              '暫無近期同賽事對賽紀錄。',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textSecondary,
                              ),
                            )
                          : Column(
                              children: detail.h2hMatches
                                  .map((h) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 68,
                                              child: Text(
                                                DateFormat('yy/MM/dd')
                                                    .format(h.dateUtc),
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppTheme.textSecondary,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                h.homeTeamName,
                                                textAlign: TextAlign.end,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppTheme.surfaceElevated,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                '${h.homeScore} - ${h.awayScore}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.pitchGreen,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                h.awayTeamName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ))
                                  .toList(),
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TeamHeaderColumn extends StatelessWidget {
  final TeamInfo team;
  final bool isHome;

  const _TeamHeaderColumn({required this.team, required this.isHome});

  @override
  Widget build(BuildContext context) {
    final rank = team.standing?.rank;
    return Column(
      children: [
        TeamLogo(
          logoUrl: team.logoUrl,
          abbreviation: team.abbreviation,
          size: 46,
        ),
        const SizedBox(height: 8),
        Text(
          team.shortName,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${isHome ? '主' : '客'}${rank != null && rank > 0 ? ' · 第$rank位' : ''}${team.recordSummary.isNotEmpty ? ' (${team.recordSummary})' : ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 6),
        FormDots(form: team.form),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}

class _ProbBox extends StatelessWidget {
  final String label;
  final double prob;
  final double? odds;
  final Color color;

  const _ProbBox({
    required this.label,
    required this.prob,
    required this.odds,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(prob * 100).toStringAsFixed(1)}%',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            if (odds != null) ...[
              const SizedBox(height: 2),
              Text(
                '市價 ${odds!.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _MiniMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10.5, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: highlight ? AppTheme.pitchGreen : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ComparisonBar extends StatelessWidget {
  final String label;
  final double homeVal;
  final double awayVal;
  final String homeText;
  final String awayText;
  final bool lowerIsBetter;

  const _ComparisonBar({
    required this.label,
    required this.homeVal,
    required this.awayVal,
    required this.homeText,
    required this.awayText,
    this.lowerIsBetter = false,
  });

  @override
  Widget build(BuildContext context) {
    final total = (homeVal + awayVal).clamp(0.01, double.infinity);
    final homeFlex = ((homeVal / total) * 1000).round().clamp(50, 950);
    final awayFlex = (1000 - homeFlex).clamp(50, 950);

    final homeBetter = lowerIsBetter ? homeVal < awayVal : homeVal > awayVal;
    final awayBetter = lowerIsBetter ? awayVal < homeVal : awayVal > homeVal;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              homeText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: homeBetter ? AppTheme.pitchGreen : AppTheme.textPrimary,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              awayText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: awayBetter ? AppTheme.accentCyan : AppTheme.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            height: 7,
            child: Row(
              children: [
                Expanded(
                  flex: homeFlex,
                  child: Container(color: AppTheme.pitchGreen),
                ),
                const SizedBox(width: 2),
                Expanded(
                  flex: awayFlex,
                  child: Container(color: AppTheme.accentCyan),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentListBlock extends StatelessWidget {
  final String teamName;
  final List<RecentGame> games;

  const _RecentListBlock({required this.teamName, required this.games});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          teamName,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (games.isEmpty)
          const Text(
            '暫無近期詳細賽果資料。',
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          )
        else
          ...games.map((g) {
            final resColor = g.result == 'W'
                ? AppTheme.pitchGreen
                : (g.result == 'D' ? AppTheme.drawSlate : AppTheme.dangerRed);
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: resColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      g.result,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: resColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    g.isHome ? '主' : '客',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      g.opponentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    g.scoreDisplay,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}
