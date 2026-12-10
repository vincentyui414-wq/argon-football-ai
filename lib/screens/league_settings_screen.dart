import 'package:flutter/material.dart';

import '../models/league.dart';
import '../services/football_api_service.dart';
import '../theme/app_theme.dart';

class LeagueSettingsScreen extends StatefulWidget {
  final FootballApiService apiService;
  const LeagueSettingsScreen({super.key, required this.apiService});

  @override
  State<LeagueSettingsScreen> createState() => _LeagueSettingsScreenState();
}

class _LeagueSettingsScreenState extends State<LeagueSettingsScreen> {
  Set<String> _enabled = {};
  bool _loading = true;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final codes = await widget.apiService.getEnabledLeagueCodes();
    if (!mounted) return;
    setState(() {
      _enabled = codes;
      _loading = false;
    });
  }

  Future<void> _toggle(String code, bool val) async {
    setState(() {
      if (val) {
        _enabled.add(code);
      } else {
        _enabled.remove(code);
      }
      _changed = true;
    });
    await widget.apiService.saveEnabledLeagueCodes(_enabled);
  }

  Future<void> _selectAll(bool enable) async {
    setState(() {
      if (enable) {
        _enabled = GlobalLeagues.all.map((l) => l.code).toSet();
      } else {
        _enabled = {'eng.1'};
      }
      _changed = true;
    });
    await widget.apiService.saveEnabledLeagueCodes(_enabled);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('追蹤聯賽設定'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            TextButton(
              onPressed: () => _selectAll(true),
              child: const Text('全選全球'),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.pitchGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.pitchGreen.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.public_rounded,
                          color: AppTheme.pitchGreen,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '已按你嘅要求收錄全球 22 個主流可投注聯賽，並永久排除香港本地賽事。',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...LeagueRegion.values.map((region) {
                    final leagues = GlobalLeagues.all
                        .where((l) => l.region == region)
                        .toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            region.label,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.accentCyan,
                            ),
                          ),
                        ),
                        Card(
                          child: Column(
                            children: leagues.map((league) {
                              final checked = _enabled.contains(league.code);
                              return SwitchListTile(
                                value: checked,
                                onChanged: (v) => _toggle(league.code, v),
                                title: Text(
                                  '${league.countryFlag} ${league.nameZh}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  league.nameEn,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    );
                  }),
                ],
              ),
      ),
    );
  }
}
