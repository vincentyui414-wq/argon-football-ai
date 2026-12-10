import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/league.dart';
import '../models/match_models.dart';
import '../services/football_api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/match_card.dart';
import 'league_settings_screen.dart';
import 'match_detail_screen.dart';
import 'value_calculator_screen.dart';

class HomeScreen extends StatefulWidget {
  final FootballApiService? apiService;
  const HomeScreen({super.key, this.apiService});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final FootballApiService _apiService;

  int _tabIndex = 0;
  int _dayOffset = 0; // 0 = 今日, 1 = 明日, 2 = 後日
  LeagueRegion? _selectedRegion; // null = 全部
  bool _onlyValueMatches = false;
  String _searchQuery = '';

  bool _isLoading = true;
  String? _errorMsg;
  List<FootballMatch> _matches = [];
  DateTime? _lastUpdatedHkt;
  bool _fromCache = false;
  FootballMatch? _calculatorMatch;

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? FootballApiService();
    _loadMatches();
  }

  DateTime get _targetHktDate =>
      FootballApiService.nowHkt().add(Duration(days: _dayOffset));

  Future<void> _loadMatches({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });
    try {
      final result = await _apiService.fetchDailyMatches(
        targetHktDate: _targetHktDate,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _matches = result.matches;
        _lastUpdatedHkt = result.updatedAtHkt;
        _fromCache = result.fromCache;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMsg = '載入每日賽程失敗，請檢查網絡連線後再試。';
        _isLoading = false;
      });
    }
  }

  List<FootballMatch> get _filteredMatches {
    return _matches.where((m) {
      if (_selectedRegion != null && m.region != _selectedRegion) {
        return false;
      }
      if (_onlyValueMatches && m.prediction?.bestValue == null) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final hit = m.home.shortName.toLowerCase().contains(q) ||
            m.away.shortName.toLowerCase().contains(q) ||
            m.home.name.toLowerCase().contains(q) ||
            m.away.name.toLowerCase().contains(q) ||
            m.leagueNameZh.toLowerCase().contains(q);
        if (!hit) return false;
      }
      return true;
    }).toList();
  }

  List<FootballMatch> get _valueRankedMatches {
    final withValue =
        _matches.where((m) => m.prediction?.bestValue != null).toList();
    withValue.sort((a, b) {
      final va = a.prediction!.bestValue!;
      final vb = b.prediction!.bestValue!;
      final tierCmp = va.tier.index.compareTo(vb.tier.index);
      if (tierCmp != 0) return tierCmp;
      return vb.expectedValue.compareTo(va.expectedValue);
    });
    return withValue;
  }

  void _openMatchDetail(FootballMatch match) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MatchDetailScreen(
          match: match,
          apiService: _apiService,
          onOpenCalculator: (selected) {
            setState(() {
              _calculatorMatch = selected;
              _tabIndex = 2;
            });
          },
        ),
      ),
    );
  }

  Future<void> _openLeagueSettings() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LeagueSettingsScreen(apiService: _apiService),
      ),
    );
    if (changed == true) {
      _loadMatches(forceRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'Argon 4.0 足球分析',
      'Argon 4.0 焦點價值',
      '馬會 EV · 拆注工具',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.pitchGreen.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.sports_soccer_rounded,
                color: AppTheme.pitchGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(titles[_tabIndex]),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '立即更新今日數據',
            icon: _isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _isLoading ? null : () => _loadMatches(forceRefresh: true),
          ),
          IconButton(
            tooltip: '追蹤聯賽設定',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openLeagueSettings,
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildDailyScheduleTab(),
          _buildValuePicksTab(),
          ValueCalculatorScreen(
            availableMatches: _matches,
            preselectedMatch: _calculatorMatch,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: '每日賽程',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _valueRankedMatches.isNotEmpty,
              label: Text('${_valueRankedMatches.length}'),
              child: const Icon(Icons.local_fire_department_outlined),
            ),
            selectedIcon: const Icon(Icons.local_fire_department_rounded),
            label: 'Argon 價值',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate_rounded),
            label: '馬會工具',
          ),
        ],
      ),
    );
  }

  Widget _buildDailyScheduleTab() {
    final filtered = _filteredMatches;
    final dateFmt = DateFormat('MM/dd');
    final today = FootballApiService.nowHkt();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  _DayChip(
                    label: '今日 ${dateFmt.format(today)}',
                    selected: _dayOffset == 0,
                    onTap: () {
                      if (_dayOffset != 0) {
                        setState(() => _dayOffset = 0);
                        _loadMatches();
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  _DayChip(
                    label:
                        '明日 ${dateFmt.format(today.add(const Duration(days: 1)))}',
                    selected: _dayOffset == 1,
                    onTap: () {
                      if (_dayOffset != 1) {
                        setState(() => _dayOffset = 1);
                        _loadMatches();
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  _DayChip(
                    label:
                        '後日 ${dateFmt.format(today.add(const Duration(days: 2)))}',
                    selected: _dayOffset == 2,
                    onTap: () {
                      if (_dayOffset != 2) {
                        setState(() => _dayOffset = 2);
                        _loadMatches();
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    _fromCache
                        ? Icons.offline_bolt_rounded
                        : Icons.cloud_done_rounded,
                    size: 13,
                    color: AppTheme.pitchGreen,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      _lastUpdatedHkt != null
                          ? 'Argon 4.0 引擎（已排除香港）· 更新 HKT ${DateFormat('HH:mm').format(_lastUpdatedHkt!)} · ${_matches.length} 場'
                          : '正在同步全球 22 個可投注聯賽（Argon 4.0）...',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                style: const TextStyle(fontSize: 13),
                decoration: const InputDecoration(
                  hintText: '搜尋球隊或聯賽（例如 阿仙奴、利物浦、英超）',
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterPill(
                label: '全部 (${_matches.length})',
                selected: _selectedRegion == null && !_onlyValueMatches,
                onTap: () => setState(() {
                  _selectedRegion = null;
                  _onlyValueMatches = false;
                }),
              ),
              _FilterPill(
                label: '🎯 Argon 價值盤 (${_valueRankedMatches.length})',
                selected: _onlyValueMatches,
                highlightColor: AppTheme.valueGold,
                onTap: () => setState(() {
                  _onlyValueMatches = !_onlyValueMatches;
                  if (_onlyValueMatches) _selectedRegion = null;
                }),
              ),
              ...LeagueRegion.values.map((r) => _FilterPill(
                    label: r.label,
                    selected: _selectedRegion == r,
                    onTap: () => setState(() {
                      _selectedRegion = _selectedRegion == r ? null : r;
                      _onlyValueMatches = false;
                    }),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadMatches(forceRefresh: true),
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text(
                          '正在運行 Dixon-Coles 泊松、Shin 去水與防伏濾網...',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : _errorMsg != null
                    ? ListView(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.wifi_off_rounded,
                                  size: 42,
                                  color: AppTheme.textSecondary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _errorMsg!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: () =>
                                      _loadMatches(forceRefresh: true),
                                  child: const Text('重試'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : filtered.isEmpty
                        ? ListView(
                            children: const [
                              Padding(
                                padding: EdgeInsets.all(40),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.event_busy_rounded,
                                      size: 42,
                                      color: AppTheme.textSecondary,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      '該日期或篩選條件暫無賽事，\n可切換「明日 / 後日」或更改聯賽篩選。',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) => MatchCard(
                              match: filtered[idx],
                              onTap: () => _openMatchDetail(filtered[idx]),
                            ),
                          ),
          ),
        ),
      ],
    );
  }

  Widget _buildValuePicksTab() {
    final picks = _valueRankedMatches;
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (picks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.analytics_outlined,
                size: 46,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: 12),
              const Text(
                '呢日暫時未發現通過 Argon 4.0 濾網嘅價值盤。\n可切換「明日 / 後日」，或用「馬會工具」輸入最新足智彩賠率覆核。',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => _tabIndex = 2),
                icon: const Icon(Icons.calculate_rounded, size: 18),
                label: const Text('開啟馬會 EV · Shin 去水工具'),
              ),
            ],
          ),
        ),
      );
    }

    // Build Argon 4.0 $10 Parlay Suggestion Card if >= 2 picks
    final top2 = picks.take(2).toList();
    final combinedOdds2 = top2.fold<double>(
      1.0,
      (acc, m) => acc * m.prediction!.bestValue!.decimalOdds,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        if (top2.length == 2) ...[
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
                        '🎯 Argon 4.0 過關建議 · \$10 官方彩池 2 串 1',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.pitchGreen,
                        ),
                      ),
                      Text(
                        '${combinedOdds2.toStringAsFixed(2)}x',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.valueGold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...top2.map((m) {
                    final v = m.prediction!.bestValue!;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• [${v.hkjcPoolCode}] ${m.home.shortName} vs ${m.away.shortName} → ${v.marketLabel} @ ${v.decimalOdds.toStringAsFixed(2)} (${v.lineupGateLabel})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  const Text(
                    '提示：必須於開賽前 45 分鐘 (T-45) 覆核正選名單後方可確認落注；嚴禁混入 \$200 HDC 亞洲讓球盤。',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...picks.asMap().entries.map((entry) {
          final i = entry.key;
          final m = entry.value;
          final v = m.prediction!.bestValue!;
          final tierColor = v.tier == ArgonTier.sTier
              ? AppTheme.pitchGreen
              : AppTheme.valueGold;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                onTap: () => _openMatchDetail(m),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tierColor.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '#${i + 1} ${v.tier.shortLabel} · ${v.hkjcPoolCode}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: tierColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${m.countryFlag} ${m.leagueNameZh}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            'EV +${(v.expectedValue * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.pitchGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${m.home.shortName}  vs  ${m.away.shortName}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '心水：${v.marketLabel} @ ${v.decimalOdds.toStringAsFixed(2)}  ·  共識 ${v.signalAgreementScore}/6  ·  1/4 凱利 ${v.quarterKellyPercent.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '狀態：${v.lineupGateLabel}  ·  最低注額 HK\$${v.minBetHkd}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.accentCyan,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _calculatorMatch = m;
                                _tabIndex = 2;
                              });
                            },
                            icon: const Icon(Icons.calculate_rounded, size: 16),
                            label: const Text('用馬會賠率覆核'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DayChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.pitchGreen.withValues(alpha: 0.2)
                : AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppTheme.pitchGreen : AppTheme.borderSubtle,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppTheme.pitchGreen : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? highlightColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final active = highlightColor ?? AppTheme.pitchGreen;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color:
                selected ? active.withValues(alpha: 0.2) : AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? active : AppTheme.borderSubtle,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? active : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
