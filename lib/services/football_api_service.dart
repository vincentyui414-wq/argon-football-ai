import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/league.dart';
import '../models/match_models.dart';
import '../utils/hk_team_names.dart';
import 'poisson_engine.dart';

class DailyFetchResult {
  final List<FootballMatch> matches;
  final DateTime updatedAtHkt;
  final bool fromCache;
  final int leaguesFetched;

  const DailyFetchResult({
    required this.matches,
    required this.updatedAtHkt,
    required this.fromCache,
    required this.leaguesFetched,
  });
}

class FootballApiService {
  static const String _baseUrl =
      'https://site.api.espn.com/apis/site/v2/sports/soccer';
  static const String _standingsBaseUrl =
      'https://site.api.espn.com/apis/v2/sports/soccer';

  static const String _prefEnabledLeaguesKey = 'enabled_league_codes_v2';
  static const String _prefCachePrefix = 'daily_matches_cache_v3_';
  static const String _prefUpdatedPrefix = 'daily_matches_updated_v3_';

  final http.Client _client;
  final Map<String, Map<String, TeamStandingStats>> _standingsMemoryCache = {};

  FootballApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Returns current date/time in Hong Kong Time (UTC+8).
  static DateTime nowHkt() => DateTime.now().toUtc().add(const Duration(hours: 8));

  static String hktDateKey(DateTime hktDate) =>
      DateFormat('yyyy-MM-dd').format(hktDate);

  /// Loads user's enabled global leagues (excluding Hong Kong).
  Future<Set<String>> getEnabledLeagueCodes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_prefEnabledLeaguesKey);
    if (saved == null || saved.isEmpty) {
      return GlobalLeagues.all
          .where((l) => l.defaultEnabled && !GlobalLeagues.isExcluded(l.code))
          .map((l) => l.code)
          .toSet();
    }
    return saved.where((code) => !GlobalLeagues.isExcluded(code)).toSet();
  }

  Future<void> saveEnabledLeagueCodes(Set<String> codes) async {
    final prefs = await SharedPreferences.getInstance();
    final filtered =
        codes.where((code) => !GlobalLeagues.isExcluded(code)).toList();
    await prefs.setStringList(_prefEnabledLeaguesKey, filtered);
  }

  /// Fetches daily matches for a given HKT date (0 = today, 1 = tomorrow, etc.).
  /// Uses local daily cache unless [forceRefresh] is true or the cache is empty/stale.
  Future<DailyFetchResult> fetchDailyMatches({
    required DateTime targetHktDate,
    bool forceRefresh = false,
  }) async {
    final dateKey = hktDateKey(targetHktDate);
    final prefs = await SharedPreferences.getInstance();

    if (!forceRefresh) {
      final cachedJson = prefs.getString('$_prefCachePrefix$dateKey');
      final updatedIso = prefs.getString('$_prefUpdatedPrefix$dateKey');
      if (cachedJson != null && updatedIso != null) {
        final updatedAt = DateTime.tryParse(updatedIso);
        if (updatedAt != null &&
            nowHkt().difference(updatedAt).inMinutes < 180) {
          try {
            final decoded = jsonDecode(cachedJson) as List<dynamic>;
            if (decoded.isNotEmpty) {
              final matches = decoded
                  .map((e) => FootballMatch.fromJson(
                        Map<String, dynamic>.from(e as Map),
                      ))
                  .where((m) => !GlobalLeagues.isExcluded(m.leagueCode))
                  .map((m) => m.copyWith(prediction: PoissonEngine.predict(m)))
                  .toList();
              matches.sort((a, b) => a.kickoffUtc.compareTo(b.kickoffUtc));
              return DailyFetchResult(
                matches: matches,
                updatedAtHkt: updatedAt,
                fromCache: true,
                leaguesFetched: matches.map((m) => m.leagueCode).toSet().length,
              );
            }
          } catch (_) {
            // Fall through to live fetch on corrupted cache
          }
        }
      }
    }

    final enabledCodes = await getEnabledLeagueCodes();
    final leagues = GlobalLeagues.all
        .where(
          (l) => enabledCodes.contains(l.code) && !GlobalLeagues.isExcluded(l.code),
        )
        .toList();

    // HKT is UTC+8, so a full HKT calendar day spans two UTC dates:
    // prevDay (for HKT 00:00–07:59 early morning) and targetHktDate (for HKT 08:00–23:59).
    // ESPN soccer scoreboard requires single-date format ?dates=YYYYMMDD (ranges return HTTP 400).
    final prevDayYmd = DateFormat('yyyyMMdd')
        .format(targetHktDate.subtract(const Duration(days: 1)));
    final targetDayYmd = DateFormat('yyyyMMdd').format(targetHktDate);

    final allMatches = <FootballMatch>[];
    int leaguesSucceeded = 0;

    // Fetch in parallel batches of 8 for fast loading
    const batchSize = 8;
    for (int i = 0; i < leagues.length; i += batchSize) {
      final batch = leagues.sublist(
        i,
        (i + batchSize > leagues.length) ? leagues.length : i + batchSize,
      );
      final results = await Future.wait(
        batch.map(
          (league) =>
              _fetchLeagueDay(league, [prevDayYmd, targetDayYmd], dateKey),
        ),
      );
      for (final list in results) {
        if (list != null) {
          leaguesSucceeded++;
          allMatches.addAll(list);
        }
      }
    }

    // Deduplicate by match ID and sort by kickoff time
    final uniqueById = <String, FootballMatch>{};
    for (final m in allMatches) {
      uniqueById[m.id] = m;
    }
    final sorted = uniqueById.values.toList()
      ..sort((a, b) => a.kickoffUtc.compareTo(b.kickoffUtc));

    final updatedAtHkt = nowHkt();
    if (sorted.isNotEmpty) {
      await prefs.setString(
        '$_prefCachePrefix$dateKey',
        jsonEncode(sorted.map((m) => m.toJson()).toList()),
      );
      await prefs.setString(
        '$_prefUpdatedPrefix$dateKey',
        updatedAtHkt.toIso8601String(),
      );
    }

    return DailyFetchResult(
      matches: sorted,
      updatedAtHkt: updatedAtHkt,
      fromCache: false,
      leaguesFetched: leaguesSucceeded,
    );
  }

  Future<List<FootballMatch>?> _fetchLeagueDay(
    LeagueConfig league,
    List<String> ymdDates,
    String targetHktDateKey,
  ) async {
    try {
      final responses = await Future.wait(
        ymdDates.map((ymd) async {
          try {
            final url = Uri.parse(
              '$_baseUrl/${league.code}/scoreboard?dates=$ymd',
            );
            return await _client.get(url).timeout(const Duration(seconds: 9));
          } catch (_) {
            return null;
          }
        }),
      );

      final matchingRawEvents = <String, Map<String, dynamic>>{};
      bool anyOk = false;

      for (final response in responses) {
        if (response == null || response.statusCode != 200) continue;
        anyOk = true;
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final events = (data['events'] as List<dynamic>?) ?? const [];
        for (final raw in events) {
          final ev = Map<String, dynamic>.from(raw as Map);
          final id = ev['id']?.toString() ?? '';
          if (id.isEmpty) continue;
          final dateStr = ev['date']?.toString();
          final kickoffUtc =
              DateTime.tryParse(dateStr ?? '')?.toUtc() ?? DateTime.now().toUtc();
          final kickoffHkt = kickoffUtc.add(const Duration(hours: 8));
          if (hktDateKey(kickoffHkt) == targetHktDateKey) {
            matchingRawEvents[id] = ev;
          }
        }
      }

      if (!anyOk) return null;
      if (matchingRawEvents.isEmpty) return const [];

      // Fetch league standings (cached in memory) to power accurate Argon 4.0 Dixon-Coles ratings
      final standings = await _getLeagueStandings(league.code);

      final parsed = <FootballMatch>[];
      for (final ev in matchingRawEvents.values) {
        final match = _parseEvent(ev, league, standings);
        if (match != null) {
          parsed.add(
            match.copyWith(prediction: PoissonEngine.predict(match)),
          );
        }
      }
      return parsed;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, TeamStandingStats>> _getLeagueStandings(
    String leagueCode,
  ) async {
    if (_standingsMemoryCache.containsKey(leagueCode)) {
      return _standingsMemoryCache[leagueCode]!;
    }
    final map = <String, TeamStandingStats>{};
    try {
      final url = Uri.parse('$_standingsBaseUrl/$leagueCode/standings');
      final response = await _client.get(url).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final children = (data['children'] as List<dynamic>?) ?? const [];
        for (final child in children) {
          final standingsObj =
              (child as Map<String, dynamic>)['standings'] as Map<String, dynamic>?;
          final entries = (standingsObj?['entries'] as List<dynamic>?) ?? const [];
          for (final entryRaw in entries) {
            final entry = entryRaw as Map<String, dynamic>;
            final team = (entry['team'] as Map<String, dynamic>?) ?? const {};
            final teamId = team['id']?.toString() ?? '';
            if (teamId.isEmpty) continue;
            final statsList = (entry['stats'] as List<dynamic>?) ?? const [];
            int statInt(String name) {
              for (final s in statsList) {
                final sm = s as Map<String, dynamic>;
                if (sm['name'] == name) {
                  return (sm['value'] as num?)?.toInt() ?? 0;
                }
              }
              return 0;
            }

            map[teamId] = TeamStandingStats(
              teamId: teamId,
              teamName: team['displayName']?.toString() ?? '',
              rank: statInt('rank'),
              gamesPlayed: statInt('gamesPlayed'),
              wins: statInt('wins'),
              draws: statInt('ties'),
              losses: statInt('losses'),
              goalsFor: statInt('pointsFor'),
              goalsAgainst: statInt('pointsAgainst'),
              points: statInt('points'),
            );
          }
        }
      }
    } catch (_) {
      // Non-fatal: Poisson engine falls back cleanly to league averages + form
    }
    _standingsMemoryCache[leagueCode] = map;
    return map;
  }

  FootballMatch? _parseEvent(
    Map<String, dynamic> ev,
    LeagueConfig league,
    Map<String, TeamStandingStats> standings,
  ) {
    try {
      final id = ev['id']?.toString() ?? '';
      final competitions = (ev['competitions'] as List<dynamic>?) ?? const [];
      if (competitions.isEmpty) return null;
      final comp = competitions.first as Map<String, dynamic>;
      final competitors = (comp['competitors'] as List<dynamic>?) ?? const [];
      if (competitors.length < 2) return null;

      Map<String, dynamic>? homeRaw;
      Map<String, dynamic>? awayRaw;
      for (final c in competitors) {
        final cm = c as Map<String, dynamic>;
        if (cm['homeAway'] == 'home') {
          homeRaw = cm;
        } else if (cm['homeAway'] == 'away') {
          awayRaw = cm;
        }
      }
      if (homeRaw == null || awayRaw == null) return null;

      final statusObj =
          (ev['status'] as Map<String, dynamic>?) ??
              (comp['status'] as Map<String, dynamic>?) ??
              const {};
      final statusType =
          (statusObj['type'] as Map<String, dynamic>?) ?? const {};
      final statusState = statusType['state']?.toString() ?? 'pre';
      final statusDetail = statusType['shortDetail']?.toString() ??
          statusType['detail']?.toString() ??
          '未開賽';

      final kickoffUtc =
          DateTime.tryParse(ev['date']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc();
      final venue =
          ((comp['venue'] as Map<String, dynamic>?)?['fullName'])?.toString() ??
              '';

      TeamInfo parseTeam(Map<String, dynamic> raw) {
        final team = (raw['team'] as Map<String, dynamic>?) ?? const {};
        final teamId = team['id']?.toString() ?? '';
        final records = (raw['records'] as List<dynamic>?) ?? const [];
        String recordSummary = '';
        if (records.isNotEmpty) {
          recordSummary =
              (records.first as Map<String, dynamic>)['summary']?.toString() ??
                  '';
        }
        final scoreStr = raw['score']?.toString();
        final score = statusState == 'pre' ? null : int.tryParse(scoreStr ?? '');

        final rawFullName = team['displayName']?.toString() ?? 'Unknown';
        final rawShortName =
            team['shortDisplayName']?.toString() ?? rawFullName;
        final hkName = HkTeamNames.translate(rawFullName);
        final resolvedShortName =
            hkName != rawFullName ? hkName : HkTeamNames.translate(rawShortName);

        return TeamInfo(
          id: teamId,
          name: rawFullName,
          shortName: resolvedShortName,
          abbreviation: team['abbreviation']?.toString() ?? '',
          logoUrl: team['logo']?.toString() ?? '',
          form: raw['form']?.toString() ?? '',
          recordSummary: recordSummary,
          score: score,
          standing: standings[teamId],
        );
      }

      MarketOdds? marketOdds;
      final oddsList = (comp['odds'] as List<dynamic>?) ?? const [];
      if (oddsList.isNotEmpty) {
        final o = oddsList.first as Map<String, dynamic>;
        final ml = o['moneyline'] as Map<String, dynamic>?;
        final total = o['total'] as Map<String, dynamic>?;
        final spread = o['pointSpread'] as Map<String, dynamic>?;
        final provider =
            ((o['provider'] as Map<String, dynamic>?)?['name'])?.toString() ??
                '市場參考';

        double? parseMlSide(String side) {
          final s = ml?[side] as Map<String, dynamic>?;
          final close = (s?['close'] as Map<String, dynamic>?)?['odds'];
          final open = (s?['open'] as Map<String, dynamic>?)?['odds'];
          return PoissonEngine.americanToDecimal(close ?? open);
        }

        double? parseTotalSide(String side) {
          final s = total?[side] as Map<String, dynamic>?;
          final close = (s?['close'] as Map<String, dynamic>?)?['odds'];
          final open = (s?['open'] as Map<String, dynamic>?)?['odds'];
          return PoissonEngine.americanToDecimal(close ?? open);
        }

        final homeDec = parseMlSide('home') ??
            PoissonEngine.americanToDecimal(
              (o['homeTeamOdds'] as Map<String, dynamic>?)?['moneyLine'],
            );
        final awayDec = parseMlSide('away') ??
            PoissonEngine.americanToDecimal(
              (o['awayTeamOdds'] as Map<String, dynamic>?)?['moneyLine'],
            );
        final drawDec = parseMlSide('draw') ??
            PoissonEngine.americanToDecimal(
              (o['drawOdds'] as Map<String, dynamic>?)?['moneyLine'],
            );

        final spreadLine =
            (((spread?['home'] as Map<String, dynamic>?)?['close']
                    as Map<String, dynamic>?)?['line'])
                ?.toString();

        if (homeDec != null || awayDec != null || drawDec != null) {
          marketOdds = MarketOdds(
            homeDecimal: homeDec,
            drawDecimal: drawDec,
            awayDecimal: awayDec,
            over25Decimal: parseTotalSide('over'),
            under25Decimal: parseTotalSide('under'),
            spreadLine: spreadLine,
            provider: provider,
          );
        }
      }

      return FootballMatch(
        id: id,
        leagueCode: league.code,
        leagueNameZh: league.nameZh,
        countryFlag: league.countryFlag,
        region: league.region,
        kickoffUtc: kickoffUtc,
        statusState: statusState,
        statusDetail: statusDetail,
        venue: venue,
        home: parseTeam(homeRaw),
        away: parseTeam(awayRaw),
        odds: marketOdds,
      );
    } catch (_) {
      return null;
    }
  }

  /// Fetches detailed Last 5 Games & Head-to-Head (H2H) history for a match.
  Future<MatchDetailData> fetchMatchDetail(FootballMatch match) async {
    final homeLastFive = <RecentGame>[];
    final awayLastFive = <RecentGame>[];
    final h2hMatches = <H2HMatch>[];

    try {
      final url = Uri.parse(
        '$_baseUrl/${match.leagueCode}/summary?event=${match.id}',
      );
      final response = await _client.get(url).timeout(const Duration(seconds: 9));
      if (response.statusCode != 200) {
        return const MatchDetailData(
          homeLastFive: [],
          awayLastFive: [],
          h2hMatches: [],
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      // Parse lastFiveGames
      final lastFiveList = (data['lastFiveGames'] as List<dynamic>?) ?? const [];
      for (final teamBlockRaw in lastFiveList) {
        final teamBlock = teamBlockRaw as Map<String, dynamic>;
        final teamId =
            ((teamBlock['team'] as Map<String, dynamic>?)?['id'])?.toString() ??
                '';
        final events = (teamBlock['events'] as List<dynamic>?) ?? const [];
        final targetList = teamId == match.home.id
            ? homeLastFive
            : (teamId == match.away.id ? awayLastFive : null);
        if (targetList == null) continue;

        for (final evRaw in events.take(5)) {
          final ev = evRaw as Map<String, dynamic>;
          final rawOpp =
              ((ev['opponent'] as Map<String, dynamic>?)?['displayName'])
                  ?.toString() ??
                  '對手';
          final opp = HkTeamNames.translate(rawOpp);
          final atVs = ev['atVs']?.toString() ?? 'vs';
          final score = ev['score']?.toString() ?? '-';
          final result = ev['gameResult']?.toString().toUpperCase() ?? '-';
          final dateUtc =
              DateTime.tryParse(ev['gameDate']?.toString() ?? '')?.toUtc() ??
                  DateTime.now().toUtc();
          targetList.add(RecentGame(
            dateUtc: dateUtc,
            opponentName: opp,
            scoreDisplay: score,
            result: result,
            isHome: atVs.toLowerCase() != '@',
          ));
        }
      }

      // Parse H2H from seasonseries (multi-season head-to-head)
      final seriesList = (data['seasonseries'] as List<dynamic>?) ?? const [];
      for (final seriesRaw in seriesList) {
        final series = seriesRaw as Map<String, dynamic>;
        final events = (series['events'] as List<dynamic>?) ?? const [];
        for (final evRaw in events) {
          final ev = evRaw as Map<String, dynamic>;
          final status = ev['status']?.toString() ?? '';
          if (status != 'post') continue;
          final comps = (ev['competitors'] as List<dynamic>?) ?? const [];
          if (comps.length < 2) continue;
          Map<String, dynamic>? h;
          Map<String, dynamic>? a;
          for (final c in comps) {
            final cm = c as Map<String, dynamic>;
            if (cm['homeAway'] == 'home') h = cm;
            if (cm['homeAway'] == 'away') a = cm;
          }
          if (h == null || a == null) continue;
          h2hMatches.add(H2HMatch(
            dateUtc:
                DateTime.tryParse(ev['date']?.toString() ?? '')?.toUtc() ??
                    DateTime.now().toUtc(),
            competition: ev['competitionName']?.toString() ?? match.leagueNameZh,
            homeTeamName: HkTeamNames.translate(
              ((h['team'] as Map<String, dynamic>?)?['displayName'])
                  ?.toString() ??
                  '',
            ),
            awayTeamName: HkTeamNames.translate(
              ((a['team'] as Map<String, dynamic>?)?['displayName'])
                  ?.toString() ??
                  '',
            ),
            homeScore: int.tryParse(h['score']?.toString() ?? '') ?? 0,
            awayScore: int.tryParse(a['score']?.toString() ?? '') ?? 0,
          ));
        }
      }

      h2hMatches.sort((a, b) => b.dateUtc.compareTo(a.dateUtc));
    } catch (_) {
      // Non-fatal: UI handles empty H2H / recent lists cleanly
    }

    return MatchDetailData(
      homeLastFive: homeLastFive,
      awayLastFive: awayLastFive,
      h2hMatches: h2hMatches.take(8).toList(),
    );
  }
}
