import 'dart:math' as math;

import '../models/league.dart';
import '../models/match_models.dart';

/// Argon 4.0 Quantitative Football Analysis Engine (HKJC Customized)
/// Implements:
/// 1. Time-Decayed Form & Standings Attack/Defense Strength
/// 2. Dixon-Coles Bivariate Poisson (rho = -0.13) for low-score clustering
/// 3. Chronobiology & Schedule Trap Filters (Early Kick-Off Away -11% xG,
///    Monday Night Low-Block Trap, UEL/UECL Cup Rotation Guard)
/// 4. Shin's Method De-Vigging (stripping favourite-longshot bias)
/// 5. 1.60–2.50 Sweet-Spot Sniper Filter (Edge >= +3.5%, Dual-Consensus,
///    Signal Agreement >= 5/6, T-45 Lineup Gate)
/// 6. Exact 1-Goal Margin Sniper (HHA 讓球和 [-1/+1]), Cross-Pool Margin Arbitrage,
///    Synthetic DNB ($10 HAD Split-Staking), Final-Leg Parlay Hedge Lock,
///    and 1/4 Fractional Kelly staking.
class PoissonEngine {
  PoissonEngine._();

  static const int _maxGoals = 6;
  static const double dixonColesRho = -0.13;

  /// Converts American odds (e.g. "+150", "-135") to European/HKJC Decimal odds.
  static double? americanToDecimal(dynamic raw) {
    if (raw == null) return null;
    double? value;
    if (raw is num) {
      value = raw.toDouble();
    } else if (raw is String) {
      final cleaned = raw.trim().replaceAll('+', '');
      if (cleaned.toUpperCase() == 'EVEN' || cleaned.toUpperCase() == 'EV') {
        return 2.00;
      }
      value = double.tryParse(cleaned);
    }
    if (value == null || value == 0) return null;
    if (value > 0) {
      return double.parse((1.0 + (value / 100.0)).toStringAsFixed(2));
    } else {
      return double.parse((1.0 + (100.0 / value.abs())).toStringAsFixed(2));
    }
  }

  /// Shin's Method de-vigging for an array of decimal odds.
  /// Solves insider trading parameter z in (0, 0.5) so true probabilities sum to 1.0.
  static List<double> shinDevig(List<double> decimalOdds) {
    if (decimalOdds.isEmpty) return const [];
    final rawProbs = decimalOdds.map((o) => o > 1.0 ? 1.0 / o : 0.0).toList();
    final sumRaw = rawProbs.fold<double>(0.0, (a, b) => a + b);
    if (sumRaw <= 1.0001) {
      return sumRaw > 0
          ? rawProbs.map((p) => p / sumRaw).toList()
          : List.filled(decimalOdds.length, 1.0 / decimalOdds.length);
    }

    // Bisection for Shin's z parameter
    double low = 0.0;
    double high = 0.49;
    double z = 0.02;
    for (int iter = 0; iter < 40; iter++) {
      z = (low + high) / 2.0;
      double sumShin = 0.0;
      for (final pi in rawProbs) {
        final disc = math.sqrt(z * z + 4.0 * (1.0 - z) * (pi * pi / sumRaw));
        final pTrue = (disc - z) / (2.0 * (1.0 - z));
        sumShin += pTrue;
      }
      if (sumShin > 1.0) {
        low = z;
      } else {
        high = z;
      }
    }

    final result = <double>[];
    double total = 0.0;
    for (final pi in rawProbs) {
      final disc = math.sqrt(z * z + 4.0 * (1.0 - z) * (pi * pi / sumRaw));
      final pTrue = (disc - z) / (2.0 * (1.0 - z));
      result.add(pTrue);
      total += pTrue;
    }
    return total > 0 ? result.map((p) => p / total).toList() : rawProbs;
  }

  /// Dixon-Coles low-score correlation multiplier tau(h, a).
  static double _dixonColesTau(int h, int a, double lambdaH, double lambdaA) {
    if (h == 0 && a == 0) {
      return (1.0 - lambdaH * lambdaA * dixonColesRho).clamp(0.5, 1.5);
    } else if (h == 0 && a == 1) {
      return (1.0 + lambdaH * dixonColesRho).clamp(0.5, 1.5);
    } else if (h == 1 && a == 0) {
      return (1.0 + lambdaA * dixonColesRho).clamp(0.5, 1.5);
    } else if (h == 1 && a == 1) {
      return (1.0 - dixonColesRho).clamp(0.5, 1.5);
    }
    return 1.0;
  }

  static double _factorial(int n) {
    double res = 1.0;
    for (int i = 2; i <= n; i++) {
      res *= i;
    }
    return res;
  }

  static double _poissonPmf(int k, double lambda) {
    if (lambda <= 0) return k == 0 ? 1.0 : 0.0;
    return (math.pow(lambda, k) * math.exp(-lambda)) / _factorial(k);
  }

  /// Synthetic Draw-No-Bet (DNB) via $10 HKJC HAD split-staking.
  /// Avoids HDC's $200 minimum bet threshold.
  static ({double winStake, double drawStake, double effectiveOdds})
      computeSyntheticDnb({
    required double totalStake,
    required double teamWinOdds,
    required double drawOdds,
  }) {
    if (totalStake <= 0 || teamWinOdds <= 1.0 || drawOdds <= 1.0) {
      return (winStake: 0, drawStake: 0, effectiveOdds: 0);
    }
    final drawStake = totalStake / drawOdds;
    final winStake = math.max(0.0, totalStake - drawStake);
    final effectiveOdds = (winStake * teamWinOdds) / totalStake;
    return (
      winStake: winStake,
      drawStake: drawStake,
      effectiveOdds: effectiveOdds,
    );
  }

  /// Final-Leg Parlay Hedge Lock formula: S_hedge = Potential Payout / Live Opposite Odds
  static ({double hedgeStake, double guaranteedProfit}) computeParlayHedge({
    required double originalStake,
    required double potentialPayout,
    required double liveOppositeOdds,
  }) {
    if (potentialPayout <= 0 || liveOppositeOdds <= 1.0) {
      return (hedgeStake: 0, guaranteedProfit: 0);
    }
    final hedgeStake = potentialPayout / liveOppositeOdds;
    final guaranteedProfit = potentialPayout - originalStake - hedgeStake;
    return (hedgeStake: hedgeStake, guaranteedProfit: guaranteedProfit);
  }

  /// Evaluates a single HKJC selection using Argon 4.0 rules:
  /// - Pure Edge alpha = P_model - P_raw
  /// - 1.60–2.50 Sweet-Spot Sniper Filter (alpha >= +3.5%, Dual-Consensus, Signal Agreement >= 5/6)
  /// - 1/4 Fractional Kelly staking
  /// - Negative-EV low-odds favourite trap warning
  static ValueOpportunity evaluateSelection({
    required String marketLabel,
    String hkjcPoolCode = 'HAD',
    int minBetHkd = 10,
    required double modelProbability,
    required double decimalOdds,
    double? shinDevigProbability,
    int signalAgreementScore = 4,
    bool hasTrapFlag = false,
    String lineupGateLabel = '初盤觀察 (T-45 待覆核)',
  }) {
    final p = modelProbability.clamp(0.001, 0.999);
    final implied = decimalOdds > 0 ? (1.0 / decimalOdds) : 0.0;
    final shinProb = shinDevigProbability ?? implied;
    final edge = p - implied;
    final ev = (p * decimalOdds) - 1.0;

    // 1/4 Fractional Kelly capped at 5% of bankroll
    double fullKelly = 0.0;
    if (decimalOdds > 1.0 && ev > 0) {
      final b = decimalOdds - 1.0;
      fullKelly = ((b * p) - (1.0 - p)) / b;
    }
    final quarterKellyPct =
        (math.max(0.0, fullKelly) * 0.25 * 100.0).clamp(0.0, 5.0);

    final isSweetSpot = decimalOdds >= 1.60 && decimalOdds <= 2.50;
    final passesDualConsensus = shinProb >= implied * 0.96;

    String? warning;
    if (decimalOdds < 1.55 && ev < 0) {
      warning = '⚠️ 負期望值 (-EV) 蚊型肉酸盤警示';
    } else if (hasTrapFlag) {
      warning = '⚠️ 觸發 Argon 4.0 防伏警號';
    }

    ArgonTier tier;
    if (ev < 0 || (hasTrapFlag && ev < 0.06)) {
      tier = ArgonTier.trapPass;
    } else if (isSweetSpot &&
        edge >= 0.035 &&
        passesDualConsensus &&
        signalAgreementScore >= 5 &&
        !hasTrapFlag) {
      tier = ArgonTier.sTier;
    } else if (ev >= 0.04 && !hasTrapFlag) {
      tier = decimalOdds > 2.80 ? ArgonTier.bTier : ArgonTier.aTier;
    } else if (ev >= 0.02) {
      tier = ArgonTier.bTier;
    } else {
      tier = ArgonTier.trapPass;
    }

    return ValueOpportunity(
      marketLabel: marketLabel,
      hkjcPoolCode: hkjcPoolCode,
      minBetHkd: minBetHkd,
      modelProbability: p,
      decimalOdds: decimalOdds,
      impliedProbability: implied,
      shinDevigProbability: shinProb,
      edge: edge,
      expectedValue: ev,
      quarterKellyPercent: tier == ArgonTier.trapPass ? 0.0 : quarterKellyPct,
      isSweetSpotOdds: isSweetSpot,
      signalAgreementScore: signalAgreementScore,
      tier: tier,
      lineupGateLabel: lineupGateLabel,
      warningLabel: warning,
    );
  }

  /// Generates full Argon 4.0 Dixon-Coles prediction, Schedule Traps,
  /// Shin De-Vigging, and HKJC Sweet-Spot grading for a match.
  static PoissonPrediction predict(FootballMatch match) {
    final league = GlobalLeagues.byCode(match.leagueCode);
    final leagueAvgGoals = league?.avgGoalsPerMatch ?? 2.75;
    final leagueAvgPerTeam = leagueAvgGoals / 2.0;

    final homeStats = match.home.standing;
    final awayStats = match.away.standing;

    double homeAttack = 1.0;
    double homeDefense = 1.0;
    double awayAttack = 1.0;
    double awayDefense = 1.0;

    if (homeStats != null && homeStats.gamesPlayed >= 3) {
      final weight = (homeStats.gamesPlayed / (homeStats.gamesPlayed + 5.0));
      homeAttack = 1.0 +
          weight * ((homeStats.goalsForPerGame / leagueAvgPerTeam) - 1.0);
      homeDefense = 1.0 +
          weight * ((homeStats.goalsAgainstPerGame / leagueAvgPerTeam) - 1.0);
    }

    if (awayStats != null && awayStats.gamesPlayed >= 3) {
      final weight = (awayStats.gamesPlayed / (awayStats.gamesPlayed + 5.0));
      awayAttack = 1.0 +
          weight * ((awayStats.goalsForPerGame / leagueAvgPerTeam) - 1.0);
      awayDefense = 1.0 +
          weight * ((awayStats.goalsAgainstPerGame / leagueAvgPerTeam) - 1.0);
    }

    // Time-decayed form momentum factor
    final homeFormFactor = 1.0 + ((match.home.formScore - 50.0) / 50.0) * 0.14;
    final awayFormFactor = 1.0 + ((match.away.formScore - 50.0) / 50.0) * 0.14;

    const homeAdvantage = 1.12;
    const awayFactor = 0.90;

    double homeLambda = leagueAvgPerTeam *
        homeAttack *
        awayDefense *
        homeFormFactor *
        homeAdvantage;
    double awayLambda = leagueAvgPerTeam *
        awayAttack *
        homeDefense *
        awayFormFactor *
        awayFactor;

    // Argon 4.0 Dimension 4 & 5: Chronobiology, Schedule Traps & Cup Rotation
    final trapAlerts = <String>[];
    final hkt = match.kickoffHkt;
    final isEuropeanLeague = match.region == LeagueRegion.europeTop5 ||
        match.region == LeagueRegion.europeOther;

    // Early Kick-Off Away Penalty (European 12:30/13:00 local = HKT 19:00..21:00)
    final isEarlyAwayKickoff =
        isEuropeanLeague && hkt.hour >= 19 && hkt.hour <= 21;
    final awayIsFav = (match.odds?.awayDecimal != null &&
            match.odds?.homeDecimal != null &&
            match.odds!.awayDecimal! < match.odds!.homeDecimal!) ||
        awayLambda > homeLambda;
    if (isEarlyAwayKickoff && awayIsFav) {
      awayLambda *= 0.89; // -11% xG penalty per Argon 4.0
      trapAlerts.add('⚠️ 早場作客慢熱警號 (客隊 xG -11%)');
    }

    // Monday Night Football Low-Block Trap (HKT Tuesday 02:00..05:30)
    final isMondayNightEuro = isEuropeanLeague &&
        hkt.weekday == DateTime.tuesday &&
        hkt.hour >= 1 &&
        hkt.hour <= 6;
    if (isMondayNightEuro) {
      homeLambda *= 0.94;
      trapAlerts.add('⚠️ 週一獨腳戲破密防警號 (慎防深盤 / 留意細球或下盤 +1)');
    }

    // UEL / UECL Squad Rotation & Second-String Drop-Off Guard
    if (match.leagueCode == 'uefa.europa' ||
        match.leagueCode == 'uefa.europa.conf') {
      trapAlerts.add('⚠️ 歐霸/歐協盃賽輪換斷層風險 (必須 T-45 覆核正選名單)');
    }

    homeLambda = homeLambda.clamp(0.35, 3.60);
    awayLambda = awayLambda.clamp(0.30, 3.20);

    // Build Dixon-Coles Bivariate Poisson 0..6 scoreline matrix
    double homeWin = 0.0;
    double draw = 0.0;
    double awayWin = 0.0;
    double over15 = 0.0;
    double over25 = 0.0;
    double over35 = 0.0;
    double over45 = 0.0;
    double bttsYes = 0.0;
    double hhaHomeMinus1Win = 0.0;
    double hhaHomeMinus1Draw = 0.0;
    double hhaAwayMinus1Draw = 0.0;
    final scores = <CorrectScoreProb>[];

    double totalProb = 0.0;
    for (int h = 0; h <= _maxGoals; h++) {
      final ph = _poissonPmf(h, homeLambda);
      for (int a = 0; a <= _maxGoals; a++) {
        final pa = _poissonPmf(a, awayLambda);
        final tau = _dixonColesTau(h, a, homeLambda, awayLambda);
        final p = ph * pa * tau;
        totalProb += p;
        scores.add(CorrectScoreProb(homeGoals: h, awayGoals: a, probability: p));
        if (h > a) {
          homeWin += p;
          if (h - a >= 2) hhaHomeMinus1Win += p;
          if (h - a == 1) hhaHomeMinus1Draw += p;
        } else if (h == a) {
          draw += p;
        } else {
          awayWin += p;
          if (a - h == 1) hhaAwayMinus1Draw += p;
        }
        final total = h + a;
        if (total >= 2) over15 += p;
        if (total >= 3) over25 += p;
        if (total >= 4) over35 += p;
        if (total >= 5) over45 += p;
        if (h >= 1 && a >= 1) bttsYes += p;
      }
    }

    if (totalProb > 0) {
      homeWin /= totalProb;
      draw /= totalProb;
      awayWin /= totalProb;
      over15 /= totalProb;
      over25 /= totalProb;
      over35 /= totalProb;
      over45 /= totalProb;
      bttsYes /= totalProb;
      hhaHomeMinus1Win /= totalProb;
      hhaHomeMinus1Draw /= totalProb;
      hhaAwayMinus1Draw /= totalProb;
    }

    // HKJC HIL line shift logic: when overseas O2.5 is hot (<1.68) or total xG >= 2.95,
    // HKJC typically drops 2.5 and opens 3.5 goals instead.
    final totalXg = homeLambda + awayLambda;
    final bool hkjcShiftsTo35 =
        (match.odds?.over25Decimal != null && match.odds!.over25Decimal! < 1.68) ||
            totalXg >= 2.95;
    final double hkjcLikelyHilLine =
        hkjcShiftsTo35 ? 3.5 : (totalXg <= 2.05 ? 1.5 : 2.5);

    final hhaAwayPlus1 = draw + awayWin;
    scores.sort((a, b) => b.probability.compareTo(a.probability));
    final topScores = scores.take(5).toList();

    // T-45 Minute Lineup Gate status
    final minutesToKickoff =
        match.kickoffUtc.difference(DateTime.now().toUtc()).inMinutes;
    final lineupGateLabel = match.isLive || match.isFinished
        ? '已開賽/完場'
        : (minutesToKickoff <= 45
            ? '✅ T-45 臨場覆核時段'
            : '初盤觀察 (T-45 待覆核)');

    // Shin's Method De-Vigging & Signal Agreement Score (/6)
    final opportunities = <ValueOpportunity>[];
    final odds = match.odds;

    int computeSignalAgreement({
      required bool modelFavorsSide,
      required double sideProb,
      required double shinProb,
      required double impliedProb,
      required bool sideHasTrap,
    }) {
      int score = 1; // Base Dixon-Coles alignment
      if (homeStats != null && awayStats != null) score++; // Standings/xG proxy
      if (match.home.form.length >= 4 && match.away.form.length >= 4) {
        score++; // Time-decayed form
      }
      if (modelFavorsSide) score++; // Tactical/strength alignment
      if (shinProb >= impliedProb * 0.96 || sideProb > shinProb + 0.03) {
        score++; // Dual-consensus / edge alignment
      }
      if (!sideHasTrap) score++; // Zero Red-Flag Traps
      return score.clamp(1, 6);
    }

    if (odds != null) {
      if (odds.has1X2) {
        final shin1x2 = shinDevig([
          odds.homeDecimal!,
          odds.drawDecimal!,
          odds.awayDecimal!,
        ]);
        opportunities.add(evaluateSelection(
          marketLabel: '主勝',
          hkjcPoolCode: 'HAD',
          minBetHkd: 10,
          modelProbability: homeWin,
          decimalOdds: odds.homeDecimal!,
          shinDevigProbability: shin1x2[0],
          signalAgreementScore: computeSignalAgreement(
            modelFavorsSide: homeWin >= awayWin,
            sideProb: homeWin,
            shinProb: shin1x2[0],
            impliedProb: 1.0 / odds.homeDecimal!,
            sideHasTrap: isMondayNightEuro,
          ),
          hasTrapFlag: isMondayNightEuro,
          lineupGateLabel: lineupGateLabel,
        ));
        opportunities.add(evaluateSelection(
          marketLabel: '和局',
          hkjcPoolCode: 'HAD',
          minBetHkd: 10,
          modelProbability: draw,
          decimalOdds: odds.drawDecimal!,
          shinDevigProbability: shin1x2[1],
          signalAgreementScore: computeSignalAgreement(
            modelFavorsSide: (homeWin - awayWin).abs() <= 0.12,
            sideProb: draw,
            shinProb: shin1x2[1],
            impliedProb: 1.0 / odds.drawDecimal!,
            sideHasTrap: false,
          ),
          hasTrapFlag: false,
          lineupGateLabel: lineupGateLabel,
        ));
        opportunities.add(evaluateSelection(
          marketLabel: '客勝',
          hkjcPoolCode: 'HAD',
          minBetHkd: 10,
          modelProbability: awayWin,
          decimalOdds: odds.awayDecimal!,
          shinDevigProbability: shin1x2[2],
          signalAgreementScore: computeSignalAgreement(
            modelFavorsSide: awayWin > homeWin,
            sideProb: awayWin,
            shinProb: shin1x2[2],
            impliedProb: 1.0 / odds.awayDecimal!,
            sideHasTrap: isEarlyAwayKickoff && awayIsFav,
          ),
          hasTrapFlag: isEarlyAwayKickoff && awayIsFav,
          lineupGateLabel: lineupGateLabel,
        ));
      }

      if (odds.hasOverUnder && !hkjcShiftsTo35) {
        final shinOu = shinDevig([odds.over25Decimal!, odds.under25Decimal!]);
        opportunities.add(evaluateSelection(
          marketLabel: '入球大 2.5',
          hkjcPoolCode: 'HIL',
          minBetHkd: 10,
          modelProbability: over25,
          decimalOdds: odds.over25Decimal!,
          shinDevigProbability: shinOu[0],
          signalAgreementScore: computeSignalAgreement(
            modelFavorsSide: over25 >= 0.52,
            sideProb: over25,
            shinProb: shinOu[0],
            impliedProb: 1.0 / odds.over25Decimal!,
            sideHasTrap: false,
          ),
          hasTrapFlag: false,
          lineupGateLabel: lineupGateLabel,
        ));
        opportunities.add(evaluateSelection(
          marketLabel: '入球細 2.5',
          hkjcPoolCode: 'HIL',
          minBetHkd: 10,
          modelProbability: 1.0 - over25,
          decimalOdds: odds.under25Decimal!,
          shinDevigProbability: shinOu[1],
          signalAgreementScore: computeSignalAgreement(
            modelFavorsSide: over25 < 0.48,
            sideProb: 1.0 - over25,
            shinProb: shinOu[1],
            impliedProb: 1.0 / odds.under25Decimal!,
            sideHasTrap: false,
          ),
          hasTrapFlag: false,
          lineupGateLabel: lineupGateLabel,
        ));
      }
    }

    // Sort: S-Tier first, then A-Tier, then highest EV
    opportunities.sort((a, b) {
      final tierCmp = a.tier.index.compareTo(b.tier.index);
      if (tierCmp != 0) return tierCmp;
      return b.expectedValue.compareTo(a.expectedValue);
    });

    final bestValue =
        opportunities.isNotEmpty && opportunities.first.isValue
            ? opportunities.first
            : null;

    // Cross-Pool Margin Arbitrage Note (Argon 4.0 Dimension 10)
    String? crossPoolNote;
    if (odds?.homeDecimal != null && odds!.homeDecimal! < 1.55) {
      crossPoolNote =
          '主勝 HAD 賠率過熱 (<1.55)，Argon 4.0 建議改睇低抽水彩池：入球大細 (HIL ${hkjcLikelyHilLine} 球) / 角球大細 (CHL) 或精算「讓球和 [-1]」(${(hhaHomeMinus1Draw * 100).toStringAsFixed(1)}%)。';
    } else if (odds?.awayDecimal != null && odds!.awayDecimal! < 1.55) {
      crossPoolNote =
          '客勝 HAD 賠率過熱 (<1.55)，建議轉往 HIL ${hkjcLikelyHilLine} 球 / CHL 低抽水彩池或精算「讓球和 [+1]」(${(hhaAwayMinus1Draw * 100).toStringAsFixed(1)}%)。';
    }

    // In-Play Hedging & Cash-Out Trigger (Argon 4.0 Dimension 11)
    const inPlayHedgeNote =
        '65\'–75\' 走地防線：若領先方剛剛好符合讓球盤口並換走進攻主力，建議觸發「派彩快」鎖利或以尾關對沖公式對沖。';

    // Insight Tags
    final tags = <String>[];
    if (bestValue != null && bestValue.tier == ArgonTier.sTier) {
      tags.add('🎯 S-Tier 1.60–2.50 核心膽');
    } else if (bestValue != null) {
      tags.add('🔥 ${bestValue.tier.shortLabel} (${bestValue.marketLabel})');
    }
    if (hkjcShiftsTo35) {
      tags.add('馬會大細常開 3.5 球 (大3.5 ${(over35 * 100).toStringAsFixed(0)}%)');
    }
    if (hhaHomeMinus1Draw >= 0.25) {
      tags.add('讓球和 [-1] 精算 ${(hhaHomeMinus1Draw * 100).toStringAsFixed(0)}%');
    }
    if (totalXg >= 2.95) {
      tags.add('HIL 大球傾向');
    } else if (totalXg <= 2.15) {
      tags.add('HIL 防守小球向');
    }
    if (bttsYes >= 0.58) tags.add('兩隊入球機會高');
    if (tags.isEmpty) tags.add('Dixon-Coles 數據均衡');

    int confidence = 56;
    if (homeStats != null && awayStats != null) confidence += 20;
    if (match.home.form.length >= 4 && match.away.form.length >= 4) {
      confidence += 12;
    }
    if (odds != null && odds.has1X2) confidence += 8;
    if (trapAlerts.isNotEmpty) confidence -= 8;
    confidence = confidence.clamp(45, 95);

    return PoissonPrediction(
      homeLambda: homeLambda,
      awayLambda: awayLambda,
      dixonColesRho: dixonColesRho,
      homeWinProb: homeWin,
      drawProb: draw,
      awayWinProb: awayWin,
      over15Prob: over15,
      over25Prob: over25,
      under25Prob: 1.0 - over25,
      over35Prob: over35,
      under35Prob: 1.0 - over35,
      over45Prob: over45,
      hkjcLikelyHilLine: hkjcLikelyHilLine,
      bttsYesProb: bttsYes,
      hhaHomeMinus1WinProb: hhaHomeMinus1Win,
      hhaHomeMinus1DrawProb: hhaHomeMinus1Draw,
      hhaAwayMinus1DrawProb: hhaAwayMinus1Draw,
      hhaAwayPlus1Prob: hhaAwayPlus1,
      topCorrectScores: topScores,
      insightTags: tags,
      trapAlerts: trapAlerts,
      crossPoolArbitrageNote: crossPoolNote,
      inPlayHedgeNote: inPlayHedgeNote,
      bestValue: bestValue,
      allOpportunities: opportunities,
      confidenceScore: confidence,
    );
  }
}
