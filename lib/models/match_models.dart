import 'league.dart';

enum ArgonTier {
  sTier('S-Tier 核心膽', '1.60–2.50 黃金賠率帶零衝突'),
  aTier('A-Tier 優選', '+EV 價值盤口'),
  bTier('B-Tier 冷刀', '高倍 / 讓球和精算'),
  trapPass('防伏避開', '負期望值或觸發防伏警號');

  final String shortLabel;
  final String description;
  const ArgonTier(this.shortLabel, this.description);
}

class TeamStandingStats {
  final String teamId;
  final String teamName;
  final int rank;
  final int gamesPlayed;
  final int wins;
  final int draws;
  final int losses;
  final int goalsFor;
  final int goalsAgainst;
  final int points;

  const TeamStandingStats({
    required this.teamId,
    required this.teamName,
    required this.rank,
    required this.gamesPlayed,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
  });

  double get goalsForPerGame => gamesPlayed > 0 ? goalsFor / gamesPlayed : 1.35;
  double get goalsAgainstPerGame =>
      gamesPlayed > 0 ? goalsAgainst / gamesPlayed : 1.35;
  double get winRate => gamesPlayed > 0 ? wins / gamesPlayed : 0.35;
  int get goalDiff => goalsFor - goalsAgainst;

  Map<String, dynamic> toJson() => {
        'teamId': teamId,
        'teamName': teamName,
        'rank': rank,
        'gamesPlayed': gamesPlayed,
        'wins': wins,
        'draws': draws,
        'losses': losses,
        'goalsFor': goalsFor,
        'goalsAgainst': goalsAgainst,
        'points': points,
      };

  factory TeamStandingStats.fromJson(Map<String, dynamic> json) =>
      TeamStandingStats(
        teamId: json['teamId']?.toString() ?? '',
        teamName: json['teamName']?.toString() ?? '',
        rank: (json['rank'] as num?)?.toInt() ?? 0,
        gamesPlayed: (json['gamesPlayed'] as num?)?.toInt() ?? 0,
        wins: (json['wins'] as num?)?.toInt() ?? 0,
        draws: (json['draws'] as num?)?.toInt() ?? 0,
        losses: (json['losses'] as num?)?.toInt() ?? 0,
        goalsFor: (json['goalsFor'] as num?)?.toInt() ?? 0,
        goalsAgainst: (json['goalsAgainst'] as num?)?.toInt() ?? 0,
        points: (json['points'] as num?)?.toInt() ?? 0,
      );
}

class TeamInfo {
  final String id;
  final String name;
  final String shortName;
  final String abbreviation;
  final String logoUrl;
  final String form; // e.g. "WWDLW"
  final String recordSummary; // e.g. "9-4-1"
  final int? score;
  final TeamStandingStats? standing;

  const TeamInfo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.abbreviation,
    required this.logoUrl,
    required this.form,
    required this.recordSummary,
    this.score,
    this.standing,
  });

  TeamInfo copyWith({TeamStandingStats? standing}) => TeamInfo(
        id: id,
        name: name,
        shortName: shortName,
        abbreviation: abbreviation,
        logoUrl: logoUrl,
        form: form,
        recordSummary: recordSummary,
        score: score,
        standing: standing ?? this.standing,
      );

  /// Exponentially time-decayed recent form score out of 100.
  double get formScore {
    final cleaned = form.toUpperCase().replaceAll(RegExp(r'[^WDL]'), '');
    if (cleaned.isEmpty) return 50.0;
    double weightedSum = 0;
    double maxWeight = 0;
    for (int i = 0; i < cleaned.length; i++) {
      // Exponential recency weighting
      final weight = 1.0 + (i * 0.28);
      maxWeight += weight * 3.0;
      final ch = cleaned[i];
      if (ch == 'W') {
        weightedSum += weight * 3.0;
      } else if (ch == 'D') {
        weightedSum += weight * 1.0;
      }
    }
    return maxWeight > 0 ? (weightedSum / maxWeight) * 100.0 : 50.0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'abbreviation': abbreviation,
        'logoUrl': logoUrl,
        'form': form,
        'recordSummary': recordSummary,
        'score': score,
        'standing': standing?.toJson(),
      };

  factory TeamInfo.fromJson(Map<String, dynamic> json) => TeamInfo(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        shortName: json['shortName']?.toString() ?? '',
        abbreviation: json['abbreviation']?.toString() ?? '',
        logoUrl: json['logoUrl']?.toString() ?? '',
        form: json['form']?.toString() ?? '',
        recordSummary: json['recordSummary']?.toString() ?? '',
        score: (json['score'] as num?)?.toInt(),
        standing: json['standing'] != null
            ? TeamStandingStats.fromJson(
                Map<String, dynamic>.from(json['standing'] as Map),
              )
            : null,
      );
}

class MarketOdds {
  final double? homeDecimal;
  final double? drawDecimal;
  final double? awayDecimal;
  final double? over25Decimal;
  final double? under25Decimal;
  final String? spreadLine;
  final String provider;

  const MarketOdds({
    this.homeDecimal,
    this.drawDecimal,
    this.awayDecimal,
    this.over25Decimal,
    this.under25Decimal,
    this.spreadLine,
    this.provider = '市場參考',
  });

  bool get has1X2 =>
      homeDecimal != null && drawDecimal != null && awayDecimal != null;
  bool get hasOverUnder => over25Decimal != null && under25Decimal != null;

  Map<String, dynamic> toJson() => {
        'homeDecimal': homeDecimal,
        'drawDecimal': drawDecimal,
        'awayDecimal': awayDecimal,
        'over25Decimal': over25Decimal,
        'under25Decimal': under25Decimal,
        'spreadLine': spreadLine,
        'provider': provider,
      };

  factory MarketOdds.fromJson(Map<String, dynamic> json) => MarketOdds(
        homeDecimal: (json['homeDecimal'] as num?)?.toDouble(),
        drawDecimal: (json['drawDecimal'] as num?)?.toDouble(),
        awayDecimal: (json['awayDecimal'] as num?)?.toDouble(),
        over25Decimal: (json['over25Decimal'] as num?)?.toDouble(),
        under25Decimal: (json['under25Decimal'] as num?)?.toDouble(),
        spreadLine: json['spreadLine']?.toString(),
        provider: json['provider']?.toString() ?? '市場參考',
      );
}

class CorrectScoreProb {
  final int homeGoals;
  final int awayGoals;
  final double probability;

  const CorrectScoreProb({
    required this.homeGoals,
    required this.awayGoals,
    required this.probability,
  });

  String get label => '$homeGoals - $awayGoals';
}

class ValueOpportunity {
  final String marketLabel; // e.g. 主勝 / 和 / 客勝 / 大 2.5 球
  final String hkjcPoolCode; // HAD, HHA, HIL, CHL, CRS, HDC
  final int minBetHkd; // 10 or 200
  final double modelProbability; // 0..1
  final double decimalOdds;
  final double impliedProbability; // raw 1/odds
  final double shinDevigProbability; // Shin de-vigged consensus prob
  final double edge; // Pure Edge alpha = P_model - P_raw
  final double expectedValue; // (P_model * odds) - 1
  final double quarterKellyPercent; // 1/4 Fractional Kelly % of bankroll
  final bool isSweetSpotOdds; // 1.60..2.50
  final int signalAgreementScore; // 0..6
  final ArgonTier tier;
  final String lineupGateLabel; // 初盤觀察 (Pre-Lineup) / T-45 臨場覆核
  final String? warningLabel;

  const ValueOpportunity({
    required this.marketLabel,
    this.hkjcPoolCode = 'HAD',
    this.minBetHkd = 10,
    required this.modelProbability,
    required this.decimalOdds,
    required this.impliedProbability,
    required this.shinDevigProbability,
    required this.edge,
    required this.expectedValue,
    required this.quarterKellyPercent,
    required this.isSweetSpotOdds,
    required this.signalAgreementScore,
    required this.tier,
    required this.lineupGateLabel,
    this.warningLabel,
  });

  bool get isValue =>
      tier == ArgonTier.sTier ||
      tier == ArgonTier.aTier ||
      (tier == ArgonTier.bTier && expectedValue >= 0.04);
}

class PoissonPrediction {
  final double homeLambda;
  final double awayLambda;
  final double dixonColesRho;
  final double homeWinProb;
  final double drawProb;
  final double awayWinProb;
  final double over15Prob;
  final double over25Prob;
  final double under25Prob;
  final double over35Prob;
  final double under35Prob;
  final double over45Prob;
  final double hkjcLikelyHilLine; // 1.5, 2.5, or 3.5 (HKJC often shifts hot 2.5 to 3.5)
  final double bttsYesProb;
  final double hhaHomeMinus1WinProb; // Home wins by >=2
  final double hhaHomeMinus1DrawProb; // Exact 1-goal home win (讓球和 -1)
  final double hhaAwayMinus1DrawProb; // Exact 1-goal away win (讓球和 +1)
  final double hhaAwayPlus1Prob; // Away win or draw
  final List<CorrectScoreProb> topCorrectScores;
  final List<String> insightTags;
  final List<String> trapAlerts;
  final String? crossPoolArbitrageNote;
  final String inPlayHedgeNote;
  final ValueOpportunity? bestValue;
  final List<ValueOpportunity> allOpportunities;
  final int confidenceScore; // 0..100

  const PoissonPrediction({
    required this.homeLambda,
    required this.awayLambda,
    this.dixonColesRho = -0.13,
    required this.homeWinProb,
    required this.drawProb,
    required this.awayWinProb,
    required this.over15Prob,
    required this.over25Prob,
    required this.under25Prob,
    required this.over35Prob,
    required this.under35Prob,
    required this.over45Prob,
    required this.hkjcLikelyHilLine,
    required this.bttsYesProb,
    required this.hhaHomeMinus1WinProb,
    required this.hhaHomeMinus1DrawProb,
    required this.hhaAwayMinus1DrawProb,
    required this.hhaAwayPlus1Prob,
    required this.topCorrectScores,
    required this.insightTags,
    required this.trapAlerts,
    required this.crossPoolArbitrageNote,
    required this.inPlayHedgeNote,
    required this.bestValue,
    required this.allOpportunities,
    required this.confidenceScore,
  });

  String get primaryPickLabel {
    if (homeWinProb >= drawProb && homeWinProb >= awayWinProb) {
      return '主勝傾向';
    } else if (awayWinProb >= homeWinProb && awayWinProb >= drawProb) {
      return '客勝傾向';
    }
    return '和局傾向';
  }
}

class FootballMatch {
  final String id;
  final String leagueCode;
  final String leagueNameZh;
  final String countryFlag;
  final LeagueRegion region;
  final DateTime kickoffUtc;
  final String statusState; // 'pre', 'in', 'post'
  final String statusDetail; // e.g. 'FT', "65'", 'Scheduled'
  final String venue;
  final TeamInfo home;
  final TeamInfo away;
  final MarketOdds? odds;
  final PoissonPrediction? prediction;

  const FootballMatch({
    required this.id,
    required this.leagueCode,
    required this.leagueNameZh,
    required this.countryFlag,
    required this.region,
    required this.kickoffUtc,
    required this.statusState,
    required this.statusDetail,
    required this.venue,
    required this.home,
    required this.away,
    this.odds,
    this.prediction,
  });

  DateTime get kickoffHkt => kickoffUtc.toUtc().add(const Duration(hours: 8));
  bool get isLive => statusState == 'in';
  bool get isFinished => statusState == 'post';

  FootballMatch copyWith({
    TeamInfo? home,
    TeamInfo? away,
    PoissonPrediction? prediction,
  }) =>
      FootballMatch(
        id: id,
        leagueCode: leagueCode,
        leagueNameZh: leagueNameZh,
        countryFlag: countryFlag,
        region: region,
        kickoffUtc: kickoffUtc,
        statusState: statusState,
        statusDetail: statusDetail,
        venue: venue,
        home: home ?? this.home,
        away: away ?? this.away,
        odds: odds,
        prediction: prediction ?? this.prediction,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'leagueCode': leagueCode,
        'leagueNameZh': leagueNameZh,
        'countryFlag': countryFlag,
        'regionIndex': region.index,
        'kickoffUtc': kickoffUtc.toIso8601String(),
        'statusState': statusState,
        'statusDetail': statusDetail,
        'venue': venue,
        'home': home.toJson(),
        'away': away.toJson(),
        'odds': odds?.toJson(),
      };

  factory FootballMatch.fromJson(Map<String, dynamic> json) => FootballMatch(
        id: json['id']?.toString() ?? '',
        leagueCode: json['leagueCode']?.toString() ?? '',
        leagueNameZh: json['leagueNameZh']?.toString() ?? '',
        countryFlag: json['countryFlag']?.toString() ?? '⚽',
        region: LeagueRegion.values[
            ((json['regionIndex'] as num?)?.toInt() ?? 0)
                .clamp(0, LeagueRegion.values.length - 1)],
        kickoffUtc: DateTime.tryParse(json['kickoffUtc']?.toString() ?? '') ??
            DateTime.now().toUtc(),
        statusState: json['statusState']?.toString() ?? 'pre',
        statusDetail: json['statusDetail']?.toString() ?? '',
        venue: json['venue']?.toString() ?? '',
        home: TeamInfo.fromJson(
          Map<String, dynamic>.from(json['home'] as Map),
        ),
        away: TeamInfo.fromJson(
          Map<String, dynamic>.from(json['away'] as Map),
        ),
        odds: json['odds'] != null
            ? MarketOdds.fromJson(
                Map<String, dynamic>.from(json['odds'] as Map),
              )
            : null,
      );
}

class RecentGame {
  final DateTime dateUtc;
  final String opponentName;
  final String scoreDisplay;
  final String result; // W, D, L
  final bool isHome;

  const RecentGame({
    required this.dateUtc,
    required this.opponentName,
    required this.scoreDisplay,
    required this.result,
    required this.isHome,
  });
}

class H2HMatch {
  final DateTime dateUtc;
  final String competition;
  final String homeTeamName;
  final String awayTeamName;
  final int homeScore;
  final int awayScore;

  const H2HMatch({
    required this.dateUtc,
    required this.competition,
    required this.homeTeamName,
    required this.awayTeamName,
    required this.homeScore,
    required this.awayScore,
  });
}

class MatchDetailData {
  final List<RecentGame> homeLastFive;
  final List<RecentGame> awayLastFive;
  final List<H2HMatch> h2hMatches;

  const MatchDetailData({
    required this.homeLastFive,
    required this.awayLastFive,
    required this.h2hMatches,
  });
}
