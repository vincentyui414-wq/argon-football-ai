import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/match_models.dart';
import '../theme/app_theme.dart';

class FormDots extends StatelessWidget {
  final String form;
  const FormDots({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    final cleaned = form.toUpperCase().replaceAll(RegExp(r'[^WDL]'), '');
    if (cleaned.isEmpty) {
      return const Text(
        '無近況',
        style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: cleaned.split('').map((ch) {
        final color = ch == 'W'
            ? AppTheme.pitchGreen
            : (ch == 'D' ? AppTheme.drawSlate : AppTheme.dangerRed);
        return Container(
          width: 15,
          height: 15,
          margin: const EdgeInsets.only(right: 3),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 0.8),
          ),
          child: Text(
            ch,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class TeamLogo extends StatelessWidget {
  final String logoUrl;
  final String abbreviation;
  final double size;

  const TeamLogo({
    super.key,
    required this.logoUrl,
    required this.abbreviation,
    this.size = 34,
  });

  @override
  Widget build(BuildContext context) {
    if (logoUrl.isEmpty) {
      return _fallback();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 2),
      child: Image.network(
        logoUrl,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Text(
        abbreviation.isNotEmpty
            ? abbreviation.substring(0, abbreviation.length.clamp(0, 3))
            : 'FC',
        style: TextStyle(
          fontSize: size * 0.30,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}

class MatchCard extends StatelessWidget {
  final FootballMatch match;
  final VoidCallback onTap;

  const MatchCard({
    super.key,
    required this.match,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pred = match.prediction;
    final bestValue = pred?.bestValue;
    final hasTrap = pred != null && pred.trapAlerts.isNotEmpty;
    final timeStr = DateFormat('HH:mm').format(match.kickoffHkt);

    final badgeColor = bestValue?.tier == ArgonTier.sTier
        ? AppTheme.pitchGreen
        : AppTheme.valueGold;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: League + Kickoff / Status + Argon 4.0 Tier Badge
              Row(
                children: [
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
                      '${match.countryFlag} ${match.leagueNameZh}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (match.isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerRed.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'LIVE ${match.statusDetail}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.dangerRed,
                        ),
                      ),
                    )
                  else
                    Text(
                      match.isFinished
                          ? '完場 ${match.statusDetail}'
                          : 'HKT $timeStr',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  const Spacer(),
                  if (bestValue != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        bestValue.tier == ArgonTier.sTier
                            ? '🎯 S-Tier ${bestValue.marketLabel} +${(bestValue.expectedValue * 100).toStringAsFixed(1)}%'
                            : '🔥 ${bestValue.hkjcPoolCode} ${bestValue.marketLabel} +${(bestValue.expectedValue * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                ],
              ),

              if (hasTrap) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    pred.trapAlerts.first,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.dangerRed,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Teams Row
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            TeamLogo(
                              logoUrl: match.home.logoUrl,
                              abbreviation: match.home.abbreviation,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                match.home.shortName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        FormDots(form: match.home.form),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: match.home.score != null && match.away.score != null
                        ? Text(
                            '${match.home.score} - ${match.away.score}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.pitchGreen,
                            ),
                          )
                        : Column(
                            children: [
                              const Text(
                                'VS',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              if (pred != null)
                                Text(
                                  'xG ${pred.homeLambda.toStringAsFixed(1)}:${pred.awayLambda.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.accentCyan,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                match.away.shortName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TeamLogo(
                              logoUrl: match.away.logoUrl,
                              abbreviation: match.away.abbreviation,
                              size: 28,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        FormDots(form: match.away.form),
                      ],
                    ),
                  ),
                ],
              ),

              if (pred != null) ...[
                const SizedBox(height: 12),
                // Dixon-Coles 1X2 Probability Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Expanded(
                          flex: (pred.homeWinProb * 1000).round().clamp(1, 1000),
                          child: Container(color: AppTheme.pitchGreen),
                        ),
                        Expanded(
                          flex: (pred.drawProb * 1000).round().clamp(1, 1000),
                          child: Container(color: AppTheme.drawSlate),
                        ),
                        Expanded(
                          flex: (pred.awayWinProb * 1000).round().clamp(1, 1000),
                          child: Container(color: AppTheme.accentCyan),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '主 ${(pred.homeWinProb * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.pitchGreen,
                      ),
                    ),
                    Text(
                      pred.hkjcLikelyHilLine >= 3.5
                          ? '和 ${(pred.drawProb * 100).toStringAsFixed(0)}% · 讓和[-1] ${(pred.hhaHomeMinus1DrawProb * 100).toStringAsFixed(0)}% · 大3.5 ${(pred.over35Prob * 100).toStringAsFixed(0)}%'
                          : '和 ${(pred.drawProb * 100).toStringAsFixed(0)}% · 讓和[-1] ${(pred.hhaHomeMinus1DrawProb * 100).toStringAsFixed(0)}% · 大2.5 ${(pred.over25Prob * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      '客 ${(pred.awayWinProb * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentCyan,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
