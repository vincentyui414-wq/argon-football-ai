import 'dart:math' as math;

import '../models/match_models.dart';

/// Official HKJC All-Up (過關) formula definition from 2x1 up to 5x31.
class HkjcParlayType {
  final String code; // e.g. "2x1", "4x5", "5x31"
  final String labelZh; // e.g. "2 串 1", "5 串 31"
  final int legsRequired; // 2..5
  final List<int> comboSizes; // e.g. [1, 2, 3, 4, 5] for 5x31
  final int totalLines; // 1..31
  final String strategyTag; // e.g. "精準打底", "容錯保本", "全覆蓋防禦"

  const HkjcParlayType({
    required this.code,
    required this.labelZh,
    required this.legsRequired,
    required this.comboSizes,
    required this.totalLines,
    required this.strategyTag,
  });

  int get minHitsForReturn => comboSizes.reduce(math.min);
  int get allowedMisses => legsRequired - minHitsForReturn;

  static const List<HkjcParlayType> all = [
    // 2 關
    HkjcParlayType(
      code: '2x1',
      labelZh: '2 串 1',
      legsRequired: 2,
      comboSizes: [2],
      totalLines: 1,
      strategyTag: 'S-Tier 精準打底',
    ),
    HkjcParlayType(
      code: '2x3',
      labelZh: '2 串 3',
      legsRequired: 2,
      comboSizes: [1, 2],
      totalLines: 3,
      strategyTag: '錯1場有回報',
    ),

    // 3 關
    HkjcParlayType(
      code: '3x1',
      labelZh: '3 串 1',
      legsRequired: 3,
      comboSizes: [3],
      totalLines: 1,
      strategyTag: '穩健高勝率打底',
    ),
    HkjcParlayType(
      code: '3x3',
      labelZh: '3 串 3',
      legsRequired: 3,
      comboSizes: [2],
      totalLines: 3,
      strategyTag: '容許錯1場 (純2串1)',
    ),
    HkjcParlayType(
      code: '3x4',
      labelZh: '3 串 4',
      legsRequired: 3,
      comboSizes: [2, 3],
      totalLines: 4,
      strategyTag: '容許錯1場＋全中爆發',
    ),
    HkjcParlayType(
      code: '3x7',
      labelZh: '3 串 7',
      legsRequired: 3,
      comboSizes: [1, 2, 3],
      totalLines: 7,
      strategyTag: '全覆蓋 (中1關即收)',
    ),

    // 4 關
    HkjcParlayType(
      code: '4x1',
      labelZh: '4 串 1',
      legsRequired: 4,
      comboSizes: [4],
      totalLines: 1,
      strategyTag: '刀仔鋸大樹',
    ),
    HkjcParlayType(
      code: '4x4',
      labelZh: '4 串 4',
      legsRequired: 4,
      comboSizes: [3],
      totalLines: 4,
      strategyTag: '容許錯1場 (純3串1)',
    ),
    HkjcParlayType(
      code: '4x5',
      labelZh: '4 串 5',
      legsRequired: 4,
      comboSizes: [3, 4],
      totalLines: 5,
      strategyTag: 'Argon A-Tier 容錯保本',
    ),
    HkjcParlayType(
      code: '4x6',
      labelZh: '4 串 6',
      legsRequired: 4,
      comboSizes: [2],
      totalLines: 6,
      strategyTag: '容許錯2場 (純2串1)',
    ),
    HkjcParlayType(
      code: '4x11',
      labelZh: '4 串 11',
      legsRequired: 4,
      comboSizes: [2, 3, 4],
      totalLines: 11,
      strategyTag: 'Argon B-Tier 防禦網',
    ),
    HkjcParlayType(
      code: '4x15',
      labelZh: '4 串 15',
      legsRequired: 4,
      comboSizes: [1, 2, 3, 4],
      totalLines: 15,
      strategyTag: '4關全覆蓋 (中1關即收)',
    ),

    // 5 關
    HkjcParlayType(
      code: '5x1',
      labelZh: '5 串 1',
      legsRequired: 5,
      comboSizes: [5],
      totalLines: 1,
      strategyTag: '高倍刀仔鋸大樹',
    ),
    HkjcParlayType(
      code: '5x5',
      labelZh: '5 串 5',
      legsRequired: 5,
      comboSizes: [4],
      totalLines: 5,
      strategyTag: '容許錯1場 (純4串1)',
    ),
    HkjcParlayType(
      code: '5x6',
      labelZh: '5 串 6',
      legsRequired: 5,
      comboSizes: [4, 5],
      totalLines: 6,
      strategyTag: '容許錯1場＋全中爆發',
    ),
    HkjcParlayType(
      code: '5x10',
      labelZh: '5 串 10',
      legsRequired: 5,
      comboSizes: [2],
      totalLines: 10,
      strategyTag: '容許錯3場 (純2串1)',
    ),
    HkjcParlayType(
      code: '5x16',
      labelZh: '5 串 16',
      legsRequired: 5,
      comboSizes: [3, 4, 5],
      totalLines: 16,
      strategyTag: '容許錯2場進階保本',
    ),
    HkjcParlayType(
      code: '5x20',
      labelZh: '5 串 20',
      legsRequired: 5,
      comboSizes: [2, 3],
      totalLines: 20,
      strategyTag: '容許錯3場中低風險',
    ),
    HkjcParlayType(
      code: '5x26',
      labelZh: '5 串 26',
      legsRequired: 5,
      comboSizes: [2, 3, 4, 5],
      totalLines: 26,
      strategyTag: '容許錯3場全面防守',
    ),
    HkjcParlayType(
      code: '5x31',
      labelZh: '5 串 31',
      legsRequired: 5,
      comboSizes: [1, 2, 3, 4, 5],
      totalLines: 31,
      strategyTag: '5關全覆蓋 (中1關即收)',
    ),
  ];

  static List<HkjcParlayType> byLegs(int legs) =>
      all.where((t) => t.legsRequired == legs).toList();
}

class ParlayLeg {
  final FootballMatch match;
  final String marketLabel;
  final String hkjcPoolCode; // HAD, HHA, HIL ($10 compliant)
  final double decimalOdds;
  final double modelProbability;
  final double expectedValue;
  final ArgonTier tier;
  final String lineupGateLabel;

  const ParlayLeg({
    required this.match,
    required this.marketLabel,
    required this.hkjcPoolCode,
    required this.decimalOdds,
    required this.modelProbability,
    required this.expectedValue,
    required this.tier,
    required this.lineupGateLabel,
  });
}

class ParlayHitBreakdown {
  final int hits;
  final double probability; // exact probability of getting exactly [hits] wins
  final double minPayout;
  final double avgPayout;
  final double maxPayout;

  const ParlayHitBreakdown({
    required this.hits,
    required this.probability,
    required this.minPayout,
    required this.avgPayout,
    required this.maxPayout,
  });
}

class ParlayCalculation {
  final HkjcParlayType type;
  final List<ParlayLeg> legs;
  final double unitStake;
  final double totalStake;
  final double maxPayout;
  final double expectedPayout;
  final double expectedValuePercent;
  final double allHitProbability;
  final double anyReturnProbability;
  final double profitProbability; // P(payout >= totalStake)
  final List<ParlayHitBreakdown> breakdowns;

  const ParlayCalculation({
    required this.type,
    required this.legs,
    required this.unitStake,
    required this.totalStake,
    required this.maxPayout,
    required this.expectedPayout,
    required this.expectedValuePercent,
    required this.allHitProbability,
    required this.anyReturnProbability,
    required this.profitProbability,
    required this.breakdowns,
  });

  double get maxMultiplier => totalStake > 0 ? maxPayout / totalStake : 0;
}

class ParlayEngine {
  ParlayEngine._();

  /// Automatically builds the optimal N-leg Argon 4.0 $10-pool parlay
  /// from available matches (prioritizing S-Tier -> A-Tier -> highest EV/confidence,
  /// avoiding duplicate matches and respecting staggered kick-off order).
  static List<ParlayLeg> autoSelectLegs({
    required List<FootballMatch> matches,
    required int count,
  }) {
    final candidates = <ParlayLeg>[];

    for (final m in matches) {
      final pred = m.prediction;
      if (pred == null) continue;

      // Prefer Argon 4.0 bestValue ($10 official pools only)
      if (pred.bestValue != null && pred.bestValue!.minBetHkd <= 10) {
        final v = pred.bestValue!;
        candidates.add(ParlayLeg(
          match: m,
          marketLabel: v.marketLabel,
          hkjcPoolCode: v.hkjcPoolCode,
          decimalOdds: v.decimalOdds,
          modelProbability: v.modelProbability,
          expectedValue: v.expectedValue,
          tier: v.tier,
          lineupGateLabel: v.lineupGateLabel,
        ));
        continue;
      }

      // Otherwise pick highest-EV available $10 opportunity if odds exist
      if (pred.allOpportunities.isNotEmpty) {
        final bestOpp = pred.allOpportunities
            .where((o) => o.minBetHkd <= 10)
            .firstOrNull;
        if (bestOpp != null) {
          candidates.add(ParlayLeg(
            match: m,
            marketLabel: bestOpp.marketLabel,
            hkjcPoolCode: bestOpp.hkjcPoolCode,
            decimalOdds: bestOpp.decimalOdds,
            modelProbability: bestOpp.modelProbability,
            expectedValue: bestOpp.expectedValue,
            tier: bestOpp.tier,
            lineupGateLabel: bestOpp.lineupGateLabel,
          ));
          continue;
        }
      }

      // Fallback when market odds aren't posted yet: use Dixon-Coles strongest anchor
      // with fair estimated HKJC decimal odds (including ~10% HKJC margin).
      final bestProb = math.max(
        pred.homeWinProb,
        math.max(pred.awayWinProb, pred.over25Prob),
      );
      String label;
      String pool;
      if (bestProb == pred.homeWinProb) {
        label = '主勝';
        pool = 'HAD';
      } else if (bestProb == pred.awayWinProb) {
        label = '客勝';
        pool = 'HAD';
      } else {
        label = pred.hkjcLikelyHilLine >= 3.5 ? '入球大 3.5' : '入球大 2.5';
        pool = 'HIL';
      }
      final prob = label == '入球大 3.5' ? pred.over35Prob : bestProb;
      final estOdds =
          double.parse((0.91 / prob.clamp(0.15, 0.85)).toStringAsFixed(2));
      candidates.add(ParlayLeg(
        match: m,
        marketLabel: '$label (模型估計)',
        hkjcPoolCode: pool,
        decimalOdds: estOdds,
        modelProbability: prob,
        expectedValue: (prob * estOdds) - 1.0,
        tier: ArgonTier.bTier,
        lineupGateLabel: '初盤觀察 (T-45 待覆核)',
      ));
    }

    // Sort: S-Tier > A-Tier > B-Tier > trapPass, then highest EV, then highest model probability
    candidates.sort((a, b) {
      final tierCmp = a.tier.index.compareTo(b.tier.index);
      if (tierCmp != 0) return tierCmp;
      final evCmp = b.expectedValue.compareTo(a.expectedValue);
      if (evCmp != 0) return evCmp;
      return b.modelProbability.compareTo(a.modelProbability);
    });

    final selected = candidates.take(count).toList();
    // Sort selected legs chronologically by kickoff (staggered Cash-Out / hedge windows!)
    selected.sort((a, b) => a.match.kickoffUtc.compareTo(b.match.kickoffUtc));
    return selected;
  }

  /// Generates all k-element index combinations from 0..n-1.
  static List<List<int>> _combinations(int n, int k) {
    final result = <List<int>>[];
    void backtrack(int start, List<int> current) {
      if (current.length == k) {
        result.add(List<int>.from(current));
        return;
      }
      for (int i = start; i < n; i++) {
        current.add(i);
        backtrack(i + 1, current);
        current.removeLast();
      }
    }

    backtrack(0, []);
    return result;
  }

  /// Computes exact probability distribution, payout matrix, and EV across all 2^N outcomes.
  static ParlayCalculation calculate({
    required HkjcParlayType type,
    required List<ParlayLeg> legs,
    double unitStake = 10.0,
  }) {
    final n = legs.length;
    final totalStake = unitStake * type.totalLines;

    // Precompute all active betting lines (combinations)
    final lines = <List<int>>[];
    for (final k in type.comboSizes) {
      if (k <= n) {
        lines.addAll(_combinations(n, k));
      }
    }

    double maxPayout = 0.0;
    double expectedPayout = 0.0;
    double allHitProb = 0.0;
    double anyReturnProb = 0.0;
    double profitProb = 0.0;

    final hitProbMap = <int, double>{};
    final hitWeightedPayoutSum = <int, double>{};
    final hitMinPayout = <int, double>{};
    final hitMaxPayout = <int, double>{};

    final totalStates = 1 << n; // 2^n (at most 32 for 5 legs)
    for (int mask = 0; mask < totalStates; mask++) {
      double stateProb = 1.0;
      int hits = 0;
      for (int i = 0; i < n; i++) {
        final won = (mask & (1 << i)) != 0;
        final p = legs[i].modelProbability.clamp(0.001, 0.999);
        if (won) {
          stateProb *= p;
          hits++;
        } else {
          stateProb *= (1.0 - p);
        }
      }

      // Compute exact payout for this outcome mask
      double statePayout = 0.0;
      for (final line in lines) {
        bool lineWon = true;
        double lineOdds = 1.0;
        for (final idx in line) {
          if ((mask & (1 << idx)) == 0) {
            lineWon = false;
            break;
          }
          lineOdds *= legs[idx].decimalOdds;
        }
        if (lineWon) {
          statePayout += unitStake * lineOdds;
        }
      }

      if (hits == n) {
        allHitProb = stateProb;
        maxPayout = statePayout;
      }
      if (statePayout > 0) anyReturnProb += stateProb;
      if (statePayout >= totalStake && totalStake > 0) profitProb += stateProb;
      expectedPayout += stateProb * statePayout;

      hitProbMap[hits] = (hitProbMap[hits] ?? 0.0) + stateProb;
      hitWeightedPayoutSum[hits] =
          (hitWeightedPayoutSum[hits] ?? 0.0) + (stateProb * statePayout);
      if (!hitMinPayout.containsKey(hits) || statePayout < hitMinPayout[hits]!) {
        hitMinPayout[hits] = statePayout;
      }
      if (!hitMaxPayout.containsKey(hits) || statePayout > hitMaxPayout[hits]!) {
        hitMaxPayout[hits] = statePayout;
      }
    }

    final breakdowns = <ParlayHitBreakdown>[];
    for (int h = n; h >= type.minHitsForReturn; h--) {
      final p = hitProbMap[h] ?? 0.0;
      final avg = p > 0 ? (hitWeightedPayoutSum[h] ?? 0.0) / p : 0.0;
      breakdowns.add(ParlayHitBreakdown(
        hits: h,
        probability: p,
        minPayout: hitMinPayout[h] ?? 0.0,
        avgPayout: avg,
        maxPayout: hitMaxPayout[h] ?? 0.0,
      ));
    }

    final evPct =
        totalStake > 0 ? ((expectedPayout / totalStake) - 1.0) * 100.0 : 0.0;

    return ParlayCalculation(
      type: type,
      legs: legs,
      unitStake: unitStake,
      totalStake: totalStake,
      maxPayout: maxPayout,
      expectedPayout: expectedPayout,
      expectedValuePercent: evPct,
      allHitProbability: allHitProb,
      anyReturnProbability: anyReturnProb,
      profitProbability: profitProb,
      breakdowns: breakdowns,
    );
  }
}
