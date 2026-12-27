import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

/// Versioned local save data with safe JSON recovery.
class SaveSnapshot {
  static const int currentVersion = 2;

  int schemaVersion;
  SettingsState settings;
  CareerState career;
  StatsRecords stats;
  List<PlayerProfile> profiles;
  String activeProfileId;
  Set<String> unlockedAchievements;
  Map<String, int> chaseStars; // scenarioId -> 1..3
  String equippedBatId;
  String equippedJerseyId;
  TournamentState? activeTournament;
  Map<String, DailyChallengeRecord> dailyHistory;
  Set<String> processedMatchIds; // Prevents reward duplication
  bool tutorialCompleted;

  SaveSnapshot({
    this.schemaVersion = currentVersion,
    SettingsState? settings,
    CareerState? career,
    StatsRecords? stats,
    List<PlayerProfile>? profiles,
    this.activeProfileId = 'default',
    Set<String>? unlockedAchievements,
    Map<String, int>? chaseStars,
    this.equippedBatId = 'bat_classic',
    this.equippedJerseyId = 'jersey_team',
    this.activeTournament,
    Map<String, DailyChallengeRecord>? dailyHistory,
    Set<String>? processedMatchIds,
    this.tutorialCompleted = false,
  }) : settings = settings ?? SettingsState(),
       career = career ?? CareerState(),
       stats = stats ?? StatsRecords(),
       profiles = profiles ?? [PlayerProfile(id: 'default', name: 'Player 1')],
       unlockedAchievements = unlockedAchievements ?? {},
       chaseStars = chaseStars ?? {},
       dailyHistory = dailyHistory ?? {},
       processedMatchIds = processedMatchIds ?? {};

  int get totalChaseStars =>
      chaseStars.values.fold<int>(0, (sum, s) => sum + s);

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'settings': settings.toJson(),
    'career': career.toJson(),
    'stats': stats.toJson(),
    'profiles': profiles.map((p) => p.toJson()).toList(),
    'activeProfileId': activeProfileId,
    'unlockedAchievements': unlockedAchievements.toList(),
    'chaseStars': chaseStars,
    'equippedBatId': equippedBatId,
    'equippedJerseyId': equippedJerseyId,
    'activeTournament': activeTournament?.toJson(),
    'dailyHistory': dailyHistory.map((k, v) => MapEntry(k, v.toJson())),
    'processedMatchIds': processedMatchIds.toList(),
    'tutorialCompleted': tutorialCompleted,
  };

  factory SaveSnapshot.fromJson(Map<String, dynamic> json) {
    final rawProfiles = (json['profiles'] as List<dynamic>? ?? [])
        .map((e) => PlayerProfile.fromJson(e as Map<String, dynamic>))
        .toList();
    final safeProfiles = rawProfiles.isEmpty
        ? [PlayerProfile(id: 'default', name: 'Player 1')]
        : rawProfiles;

    final rawStars = (json['chaseStars'] as Map<String, dynamic>? ?? {});
    final stars = <String, int>{};
    rawStars.forEach((k, v) {
      if (v is num) stars[k] = v.toInt().clamp(0, 3);
    });

    final rawDaily = (json['dailyHistory'] as Map<String, dynamic>? ?? {});
    final daily = <String, DailyChallengeRecord>{};
    rawDaily.forEach((k, v) {
      if (v is Map<String, dynamic>) {
        daily[k] = DailyChallengeRecord.fromJson(v);
      }
    });

    final loadedVersion = json['schemaVersion'] as int? ?? 1;
    final migratedSettings = json['settings'] is Map<String, dynamic>
        ? SettingsState.fromJson(json['settings'] as Map<String, dynamic>)
        : SettingsState();
    return SaveSnapshot(
      // Migrate v1 saves seamlessly into v2 while preserving all progress.
      schemaVersion: loadedVersion < currentVersion
          ? currentVersion
          : loadedVersion,
      settings: migratedSettings,
      career: json['career'] is Map<String, dynamic>
          ? CareerState.fromJson(json['career'] as Map<String, dynamic>)
          : CareerState(),
      stats: json['stats'] is Map<String, dynamic>
          ? StatsRecords.fromJson(json['stats'] as Map<String, dynamic>)
          : StatsRecords(),
      profiles: safeProfiles,
      activeProfileId:
          json['activeProfileId'] as String? ?? safeProfiles.first.id,
      unlockedAchievements:
          (json['unlockedAchievements'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toSet(),
      chaseStars: stars,
      equippedBatId: json['equippedBatId'] as String? ?? 'bat_classic',
      equippedJerseyId: json['equippedJerseyId'] as String? ?? 'jersey_team',
      activeTournament: json['activeTournament'] is Map<String, dynamic>
          ? TournamentState.fromJson(
              json['activeTournament'] as Map<String, dynamic>,
            )
          : null,
      dailyHistory: daily,
      processedMatchIds: (json['processedMatchIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet(),
      tutorialCompleted: json['tutorialCompleted'] as bool? ?? false,
    );
  }
}

class PersistenceService {
  static const String _storageKey = 'cricketmania_save_v1';

  Future<SaveSnapshot> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return SaveSnapshot();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return SaveSnapshot();
      return SaveSnapshot.fromJson(decoded);
    } catch (_) {
      // Safe recovery from corrupted or incompatible save data.
      return SaveSnapshot();
    }
  }

  Future<void> save(SaveSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    // Bound processedMatchIds to last 250 entries to avoid unbounded growth
    if (snapshot.processedMatchIds.length > 250) {
      snapshot.processedMatchIds = snapshot.processedMatchIds
          .skip(snapshot.processedMatchIds.length - 250)
          .toSet();
    }
    await prefs.setString(_storageKey, jsonEncode(snapshot.toJson()));
  }

  Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
