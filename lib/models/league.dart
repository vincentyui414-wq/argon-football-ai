/// Global bettable football leagues catalog.
/// Strictly excludes Hong Kong local leagues (e.g. Hong Kong Premier League)
/// per user preference.
enum LeagueRegion {
  europeTop5('歐洲五大聯賽'),
  europeCups('歐洲盃賽'),
  europeOther('歐洲其他聯賽'),
  asiaOceania('亞洲及澳職'),
  americas('美洲聯賽');

  final String label;
  const LeagueRegion(this.label);
}

class LeagueConfig {
  final String code;
  final String nameZh;
  final String nameEn;
  final String countryFlag;
  final LeagueRegion region;
  final double avgGoalsPerMatch;
  final bool defaultEnabled;

  const LeagueConfig({
    required this.code,
    required this.nameZh,
    required this.nameEn,
    required this.countryFlag,
    required this.region,
    this.avgGoalsPerMatch = 2.75,
    this.defaultEnabled = true,
  });
}

class GlobalLeagues {
  GlobalLeagues._();

  /// Blocked league prefixes / keywords to ensure Hong Kong leagues are never included.
  static const List<String> _excludedKeywords = [
    'hkg',
    'hong kong',
    'hkpl',
    '港超',
  ];

  static bool isExcluded(String codeOrName) {
    final lower = codeOrName.toLowerCase();
    return _excludedKeywords.any((k) => lower.contains(k));
  }

  static const List<LeagueConfig> all = [
    // Europe Top 5
    LeagueConfig(
      code: 'eng.1',
      nameZh: '英超',
      nameEn: 'Premier League',
      countryFlag: '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
      region: LeagueRegion.europeTop5,
      avgGoalsPerMatch: 2.95,
    ),
    LeagueConfig(
      code: 'esp.1',
      nameZh: '西甲',
      nameEn: 'La Liga',
      countryFlag: '🇪🇸',
      region: LeagueRegion.europeTop5,
      avgGoalsPerMatch: 2.60,
    ),
    LeagueConfig(
      code: 'ita.1',
      nameZh: '意甲',
      nameEn: 'Serie A',
      countryFlag: '🇮🇹',
      region: LeagueRegion.europeTop5,
      avgGoalsPerMatch: 2.65,
    ),
    LeagueConfig(
      code: 'ger.1',
      nameZh: '德甲',
      nameEn: 'Bundesliga',
      countryFlag: '🇩🇪',
      region: LeagueRegion.europeTop5,
      avgGoalsPerMatch: 3.15,
    ),
    LeagueConfig(
      code: 'fra.1',
      nameZh: '法甲',
      nameEn: 'Ligue 1',
      countryFlag: '🇫🇷',
      region: LeagueRegion.europeTop5,
      avgGoalsPerMatch: 2.75,
    ),

    // European Cups
    LeagueConfig(
      code: 'uefa.champions',
      nameZh: '歐聯',
      nameEn: 'UEFA Champions League',
      countryFlag: '🇪🇺',
      region: LeagueRegion.europeCups,
      avgGoalsPerMatch: 3.05,
    ),
    LeagueConfig(
      code: 'uefa.europa',
      nameZh: '歐霸',
      nameEn: 'UEFA Europa League',
      countryFlag: '🇪🇺',
      region: LeagueRegion.europeCups,
      avgGoalsPerMatch: 2.85,
    ),
    LeagueConfig(
      code: 'uefa.europa.conf',
      nameZh: '歐協聯',
      nameEn: 'UEFA Conference League',
      countryFlag: '🇪🇺',
      region: LeagueRegion.europeCups,
      avgGoalsPerMatch: 2.80,
    ),

    // Other Bettable European Leagues
    LeagueConfig(
      code: 'eng.2',
      nameZh: '英冠',
      nameEn: 'EFL Championship',
      countryFlag: '🏴󠁧󠁢󠁥󠁮󠁧󠁿',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.68,
    ),
    LeagueConfig(
      code: 'ned.1',
      nameZh: '荷甲',
      nameEn: 'Eredivisie',
      countryFlag: '🇳🇱',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 3.10,
    ),
    LeagueConfig(
      code: 'por.1',
      nameZh: '葡超',
      nameEn: 'Primeira Liga',
      countryFlag: '🇵🇹',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.72,
    ),
    LeagueConfig(
      code: 'sco.1',
      nameZh: '蘇超',
      nameEn: 'Scottish Premiership',
      countryFlag: '🏴󠁧󠁢󠁳󠁣󠁴󠁿',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.85,
    ),
    LeagueConfig(
      code: 'bel.1',
      nameZh: '比甲',
      nameEn: 'Belgian Pro League',
      countryFlag: '🇧🇪',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.82,
    ),
    LeagueConfig(
      code: 'tur.1',
      nameZh: '土超',
      nameEn: 'Süper Lig',
      countryFlag: '🇹🇷',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.88,
    ),

    // Asia & Oceania (excluding HK)
    LeagueConfig(
      code: 'jpn.1',
      nameZh: '日職聯',
      nameEn: 'J1 League',
      countryFlag: '🇯🇵',
      region: LeagueRegion.asiaOceania,
      avgGoalsPerMatch: 2.62,
    ),
    LeagueConfig(
      code: 'gre.1',
      nameZh: '希超',
      nameEn: 'Super League Greece',
      countryFlag: '🇬🇷',
      region: LeagueRegion.europeOther,
      avgGoalsPerMatch: 2.55,
    ),
    LeagueConfig(
      code: 'aus.1',
      nameZh: '澳職聯',
      nameEn: 'A-League Men',
      countryFlag: '🇦🇺',
      region: LeagueRegion.asiaOceania,
      avgGoalsPerMatch: 3.05,
    ),
    LeagueConfig(
      code: 'ksa.1',
      nameZh: '沙地聯',
      nameEn: 'Saudi Pro League',
      countryFlag: '🇸🇦',
      region: LeagueRegion.asiaOceania,
      avgGoalsPerMatch: 2.95,
    ),

    // Americas
    LeagueConfig(
      code: 'usa.1',
      nameZh: '美職聯',
      nameEn: 'MLS',
      countryFlag: '🇺🇸',
      region: LeagueRegion.americas,
      avgGoalsPerMatch: 3.00,
    ),
    LeagueConfig(
      code: 'bra.1',
      nameZh: '巴甲',
      nameEn: 'Brasileirão',
      countryFlag: '🇧🇷',
      region: LeagueRegion.americas,
      avgGoalsPerMatch: 2.48,
    ),
    LeagueConfig(
      code: 'arg.1',
      nameZh: '阿甲',
      nameEn: 'Liga Profesional',
      countryFlag: '🇦🇷',
      region: LeagueRegion.americas,
      avgGoalsPerMatch: 2.25,
    ),
    LeagueConfig(
      code: 'mex.1',
      nameZh: '墨超',
      nameEn: 'Liga MX',
      countryFlag: '🇲🇽',
      region: LeagueRegion.americas,
      avgGoalsPerMatch: 2.82,
    ),
  ];

  static LeagueConfig? byCode(String code) {
    for (final l in all) {
      if (l.code == code) return l;
    }
    return null;
  }
}
