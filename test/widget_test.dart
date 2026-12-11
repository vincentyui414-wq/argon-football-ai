import 'package:flutter_test/flutter_test.dart';
import 'package:football_analyst_app/models/league.dart';
import 'package:football_analyst_app/models/match_models.dart';
import 'package:football_analyst_app/services/parlay_engine.dart';
import 'package:football_analyst_app/services/poisson_engine.dart';
import 'package:football_analyst_app/utils/hk_team_names.dart';

void main() {
  group('Hong Kong Team Name Translator', () {
    test('translates European, Asian, and accented club names to HK names', () {
      expect(HkTeamNames.translate('Arsenal'), '阿仙奴');
      expect(HkTeamNames.translate('Manchester City'), '曼城');
      expect(HkTeamNames.translate('Tottenham Hotspur'), '熱刺');
      expect(HkTeamNames.translate('Atlético Madrid'), '馬德里體育會');
      expect(HkTeamNames.translate('Internazionale'), '國際米蘭');
      expect(HkTeamNames.translate('TSG Hoffenheim'), '賀芬咸');
      expect(HkTeamNames.translate('Bodø/Glimt'), '波杜基林特');
      expect(HkTeamNames.translate('Al Nassr'), '艾納斯');
      expect(HkTeamNames.translate('Yokohama F. Marinos'), '橫濱水手');
      expect(HkTeamNames.translate('Inter Miami CF'), '國際邁阿密');
    });
  });

  group('GlobalLeagues Hong Kong Exclusion', () {
    test('no Hong Kong leagues exist in catalog and guard blocks HK keywords', () {
      for (final league in GlobalLeagues.all) {
        expect(GlobalLeagues.isExcluded(league.code), isFalse);
        expect(GlobalLeagues.isExcluded(league.nameEn), isFalse);
        expect(GlobalLeagues.isExcluded(league.nameZh), isFalse);
      }
      expect(GlobalLeagues.isExcluded('hkg.1'), isTrue);
      expect(GlobalLeagues.isExcluded('Hong Kong Premier League'), isTrue);
      expect(GlobalLeagues.isExcluded('港超'), isTrue);
    });
  });

  group('Argon 4.0 Quantitative Engine', () {
    test('Shin de-vigging normalizes overround odds to sum to 1.0', () {
      final shin = PoissonEngine.shinDevig([2.00, 3.30, 3.40]);
      final sum = shin.fold<double>(0.0, (a, b) => a + b);
      expect(sum, closeTo(1.0, 0.001));
      expect(shin[0], greaterThan(shin[1]));
    });

    test('converts American odds to decimal odds accurately', () {
      expect(PoissonEngine.americanToDecimal('+150'), 2.50);
      expect(PoissonEngine.americanToDecimal('-200'), 1.50);
      expect(PoissonEngine.americanToDecimal('EVEN'), 2.00);
      expect(PoissonEngine.americanToDecimal(null), isNull);
    });

    test('produces Dixon-Coles normalized 1X2, HHA exact-1-goal, and O/U', () {
      final match = FootballMatch(
        id: 'test-1',
        leagueCode: 'eng.1',
        leagueNameZh: '英超',
        countryFlag: '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
        region: LeagueRegion.europeTop5,
        kickoffUtc: DateTime.utc(2026, 12, 12, 15, 0),
        statusState: 'pre',
        statusDetail: 'Scheduled',
        venue: 'Emirates Stadium',
        home: const TeamInfo(
          id: '1',
          name: 'Arsenal',
          shortName: 'Arsenal',
          abbreviation: 'ARS',
          logoUrl: '',
          form: 'WWWWW',
          recordSummary: '10-3-1',
          standing: TeamStandingStats(
            teamId: '1',
            teamName: 'Arsenal',
            rank: 1,
            gamesPlayed: 14,
            wins: 10,
            draws: 3,
            losses: 1,
            goalsFor: 30,
            goalsAgainst: 10,
            points: 33,
          ),
        ),
        away: const TeamInfo(
          id: '2',
          name: 'Fulham',
          shortName: 'Fulham',
          abbreviation: 'FUL',
          logoUrl: '',
          form: 'LLLLD',
          recordSummary: '2-4-8',
          standing: TeamStandingStats(
            teamId: '2',
            teamName: 'Fulham',
            rank: 18,
            gamesPlayed: 14,
            wins: 2,
            draws: 4,
            losses: 8,
            goalsFor: 12,
            goalsAgainst: 26,
            points: 10,
          ),
        ),
        odds: const MarketOdds(
          homeDecimal: 1.55,
          drawDecimal: 4.20,
          awayDecimal: 6.00,
          over25Decimal: 1.75,
          under25Decimal: 2.05,
        ),
      );

      final pred = PoissonEngine.predict(match);
      final sum = pred.homeWinProb + pred.drawProb + pred.awayWinProb;
      expect(sum, closeTo(1.0, 0.001));
      expect(pred.dixonColesRho, -0.13);
      expect(pred.homeWinProb, greaterThan(pred.awayWinProb));
      expect(pred.hhaHomeMinus1DrawProb, greaterThan(0.10));
      expect(pred.topCorrectScores.length, 5);
    });

    test('Argon 4.0 Sweet-Spot 1.60-2.50 sniper classifies S-Tier accurately', () {
      final sTier = PoissonEngine.evaluateSelection(
        marketLabel: '主勝',
        modelProbability: 0.56,
        decimalOdds: 2.05,
        shinDevigProbability: 0.49,
        signalAgreementScore: 5,
      );
      expect(sTier.isSweetSpotOdds, isTrue);
      expect(sTier.tier, ArgonTier.sTier);
      expect(sTier.quarterKellyPercent, greaterThan(0));

      final trapFav = PoissonEngine.evaluateSelection(
        marketLabel: '主勝',
        modelProbability: 0.65,
        decimalOdds: 1.40,
      );
      expect(trapFav.tier, ArgonTier.trapPass);
      expect(trapFav.warningLabel, contains('蚊型肉酸盤'));
    });

    test('computes Synthetic DNB and Final-Leg Parlay Hedge Lock accurately', () {
      final dnb = PoissonEngine.computeSyntheticDnb(
        totalStake: 100,
        teamWinOdds: 2.10,
        drawOdds: 3.25,
      );
      expect(dnb.winStake + dnb.drawStake, closeTo(100.0, 0.01));
      expect(dnb.effectiveOdds, greaterThan(1.40));

      final hedge = PoissonEngine.computeParlayHedge(
        originalStake: 50,
        potentialPayout: 1200,
        liveOppositeOdds: 2.40,
      );
      expect(hedge.hedgeStake, closeTo(500.0, 0.01));
      expect(hedge.guaranteedProfit, closeTo(650.0, 0.01));
    });
  });

  group('HKJC ParlayEngine (2x1 to 5x31)', () {
    ParlayLeg makeLeg(String id, double odds, double prob) {
      final dummyMatch = FootballMatch(
        id: id,
        leagueCode: 'eng.1',
        leagueNameZh: '英超',
        countryFlag: '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
        region: LeagueRegion.europeTop5,
        kickoffUtc: DateTime.utc(2026, 12, 12, 15, 0),
        statusState: 'pre',
        statusDetail: 'Scheduled',
        venue: '',
        home: const TeamInfo(
          id: 'h',
          name: 'Arsenal',
          shortName: '阿仙奴',
          abbreviation: 'ARS',
          logoUrl: '',
          form: 'WWWWW',
          recordSummary: '',
        ),
        away: const TeamInfo(
          id: 'a',
          name: 'Fulham',
          shortName: '富咸',
          abbreviation: 'FUL',
          logoUrl: '',
          form: 'LLLLL',
          recordSummary: '',
        ),
      );
      return ParlayLeg(
        match: dummyMatch,
        marketLabel: '主勝',
        hkjcPoolCode: 'HAD',
        decimalOdds: odds,
        modelProbability: prob,
        expectedValue: (odds * prob) - 1.0,
        tier: ArgonTier.sTier,
        lineupGateLabel: '初盤觀察',
      );
    }

    test('computes exact 5x31 stake (31 lines), max payout, and probabilities', () {
      final type5x31 = HkjcParlayType.all.firstWhere((t) => t.code == '5x31');
      final legs = List.generate(5, (i) => makeLeg('m$i', 2.0, 0.5));
      final calc = ParlayEngine.calculate(
        type: type5x31,
        legs: legs,
        unitStake: 10.0,
      );

      expect(calc.totalStake, 310.0);
      // With all 5 legs @ 2.0 and $10/line: (1+2)^5 - 1 = 242 -> $2420 max payout!
      expect(calc.maxPayout, closeTo(2420.0, 0.01));
      expect(calc.allHitProbability, closeTo(1 / 32, 0.0001));
      // Any return = 1 - P(0 hits) = 31/32 = 96.875%
      expect(calc.anyReturnProbability, closeTo(31 / 32, 0.0001));
      expect(calc.breakdowns.length, 5); // hits 5,4,3,2,1
    });

    test('computes exact 4x5 stake (5 lines) and breakeven math', () {
      final type4x5 = HkjcParlayType.all.firstWhere((t) => t.code == '4x5');
      final legs = List.generate(4, (i) => makeLeg('m$i', 2.0, 0.55));
      final calc = ParlayEngine.calculate(
        type: type4x5,
        legs: legs,
        unitStake: 10.0,
      );

      expect(calc.totalStake, 50.0);
      // 4 lines of 3x1 (4 * 8 * $10 = $320) + 1 line of 4x1 (16 * $10 = $160) = $480
      expect(calc.maxPayout, closeTo(480.0, 0.01));
      expect(calc.expectedValuePercent, greaterThan(0));
    });
  });
}
