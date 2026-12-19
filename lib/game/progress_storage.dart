import 'dart:convert';
import 'dart:math' as math;

import 'game_config.dart';
import 'game_state.dart';
import 'sfx.dart';

class PlayerProgressSnapshot {
  const PlayerProgressSnapshot({
    required this.version,
    required this.updatedAt,
    this.playerName = defaultPlayerName,
    required this.currentLevel,
    required this.highestLevel,
    required this.bestScore,
    required this.bestDistance,
    this.totalDistance = 0,
    required this.totalPillars,
    this.claimedPillarMilestones = 0,
    this.claimedLevelRewards = const <int>[],
    required this.totalDiamondsCollected,
    required this.diamonds,
    required this.goldenCoins,
    this.totalLifelinesUsed = 0,
    this.lifelinesToReachLevel = 0,
    required this.unlockedMaps,
    required this.purchasedBirds,
    required this.birdUpgrades,
    required this.selectedMap,
    required this.selectedBird,
    required this.selectedPremiumBird,
    required this.unlockedAchievements,
    required this.difficulty,
    required this.mode,
    required this.muted,
    this.sfxEnabled = true,
    this.bgmEnabled = true,
    this.graphicsQuality = 'high',
  });

  static const int saveVersion = 2;
  static const String defaultPlayerName = 'Player';
  static const int maxPlayerNameLength = 18;

  final int version;
  final String updatedAt;
  final String playerName;
  final int currentLevel;
  final int highestLevel;
  final int bestScore;
  final int bestDistance;
  final int totalDistance;
  final int totalPillars;
  final int claimedPillarMilestones;
  final List<int> claimedLevelRewards;
  final int totalDiamondsCollected;
  final int diamonds;
  final int goldenCoins;
  final int totalLifelinesUsed;
  final int lifelinesToReachLevel;
  final List<String> unlockedMaps;
  final List<String> purchasedBirds;
  final Map<String, int> birdUpgrades;
  final String selectedMap;
  final String selectedBird;
  final String? selectedPremiumBird;
  final List<String> unlockedAchievements;
  final String difficulty;
  final String mode;
  final bool muted;
  final bool sfxEnabled;
  final bool bgmEnabled;
  final String graphicsQuality;

  static String sanitizePlayerName(
    String? raw, {
    String fallback = defaultPlayerName,
  }) {
    if (raw == null) return fallback;
    final String normalized = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (normalized.isEmpty) return fallback;
    if (normalized.length > maxPlayerNameLength) {
      return normalized.substring(0, maxPlayerNameLength).trimRight();
    }
    return normalized;
  }

  factory PlayerProgressSnapshot.defaults([String? _]) {
    return PlayerProgressSnapshot(
      version: saveVersion,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true)
          .toIso8601String(),
      playerName: defaultPlayerName,
      currentLevel: 1,
      highestLevel: 1,
      bestScore: 0,
      bestDistance: 0,
      totalDistance: 0,
      totalPillars: 0,
      claimedPillarMilestones: 0,
      claimedLevelRewards: const <int>[],
      totalDiamondsCollected: 0,
      diamonds: 0,
      goldenCoins: 0,
      totalLifelinesUsed: 0,
      lifelinesToReachLevel: 0,
      unlockedMaps: <String>[GameMap.skyPastel.id],
      purchasedBirds: <String>[BirdSkin.skyCap.name],
      birdUpgrades: const <String, int>{},
      selectedMap: GameMap.skyPastel.id,
      selectedBird: BirdSkin.skyCap.name,
      selectedPremiumBird: null,
      unlockedAchievements: const <String>[],
      difficulty: DifficultyLevel.normal.name,
      mode: GameMode.classic.name,
      muted: false,
      sfxEnabled: true,
      bgmEnabled: true,
      graphicsQuality: GraphicsQuality.high.name,
    );
  }

  PlayerProgressSnapshot copyWith({
    String? updatedAt,
    String? playerName,
    int? currentLevel,
    int? highestLevel,
    int? bestScore,
    int? bestDistance,
    int? totalDistance,
    int? totalPillars,
    int? claimedPillarMilestones,
    List<int>? claimedLevelRewards,
    int? totalDiamondsCollected,
    int? diamonds,
    int? goldenCoins,
    int? totalLifelinesUsed,
    int? lifelinesToReachLevel,
    List<String>? unlockedMaps,
    List<String>? purchasedBirds,
    Map<String, int>? birdUpgrades,
    String? selectedMap,
    String? selectedBird,
    Object? selectedPremiumBird = _sentinel,
    List<String>? unlockedAchievements,
    String? difficulty,
    String? mode,
    bool? muted,
    bool? sfxEnabled,
    bool? bgmEnabled,
    String? graphicsQuality,
  }) {
    return PlayerProgressSnapshot(
      version: saveVersion,
      updatedAt: updatedAt ?? this.updatedAt,
      playerName: playerName != null
          ? sanitizePlayerName(playerName, fallback: this.playerName)
          : this.playerName,
      currentLevel: currentLevel ?? this.currentLevel,
      highestLevel: highestLevel ?? this.highestLevel,
      bestScore: bestScore ?? this.bestScore,
      bestDistance: bestDistance ?? this.bestDistance,
      totalDistance: totalDistance ?? this.totalDistance,
      totalPillars: totalPillars ?? this.totalPillars,
      claimedPillarMilestones:
          claimedPillarMilestones ?? this.claimedPillarMilestones,
      claimedLevelRewards: claimedLevelRewards ?? this.claimedLevelRewards,
      totalDiamondsCollected:
          totalDiamondsCollected ?? this.totalDiamondsCollected,
      diamonds: diamonds ?? this.diamonds,
      goldenCoins: goldenCoins ?? this.goldenCoins,
      totalLifelinesUsed: totalLifelinesUsed ?? this.totalLifelinesUsed,
      lifelinesToReachLevel:
          lifelinesToReachLevel ?? this.lifelinesToReachLevel,
      unlockedMaps: unlockedMaps ?? this.unlockedMaps,
      purchasedBirds: purchasedBirds ?? this.purchasedBirds,
      birdUpgrades: birdUpgrades ?? this.birdUpgrades,
      selectedMap: selectedMap ?? this.selectedMap,
      selectedBird: selectedBird ?? this.selectedBird,
      selectedPremiumBird: identical(selectedPremiumBird, _sentinel)
          ? this.selectedPremiumBird
          : selectedPremiumBird as String?,
      unlockedAchievements: unlockedAchievements ?? this.unlockedAchievements,
      difficulty: difficulty ?? this.difficulty,
      mode: mode ?? this.mode,
      muted: muted ?? this.muted,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      bgmEnabled: bgmEnabled ?? this.bgmEnabled,
      graphicsQuality: graphicsQuality ?? this.graphicsQuality,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': saveVersion,
        'updatedAt': updatedAt,
        'playerName': playerName,
        'currentLevel': currentLevel,
        'highestLevel': highestLevel,
        'bestScore': bestScore,
        'bestDistance': bestDistance,
        'totalDistance': totalDistance,
        'totalPillars': totalPillars,
        'claimedPillarMilestones': claimedPillarMilestones,
        'claimedLevelRewards': claimedLevelRewards,
        'totalDiamondsCollected': totalDiamondsCollected,
        'diamonds': diamonds,
        'goldenCoins': goldenCoins,
        'totalLifelinesUsed': totalLifelinesUsed,
        'lifelinesToReachLevel': lifelinesToReachLevel,
        'unlockedMaps': unlockedMaps,
        'purchasedBirds': purchasedBirds,
        'birdUpgrades': birdUpgrades,
        'selectedMap': selectedMap,
        'selectedBird': selectedBird,
        'selectedPremiumBird': selectedPremiumBird,
        'unlockedAchievements': unlockedAchievements,
        'difficulty': difficulty,
        'mode': mode,
        'muted': muted,
        'sfxEnabled': sfxEnabled,
        'bgmEnabled': bgmEnabled,
        'graphicsQuality': graphicsQuality,
      };

  static int _clampNonNegInt(dynamic v, [int fallback = 0]) {
    if (v is num && v.isFinite) {
      return math.max(0, v.toInt());
    }
    if (v is String) {
      final int? parsed = int.tryParse(v.trim());
      if (parsed != null) return math.max(0, parsed);
    }
    return fallback;
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<String>().where((String s) => s.isNotEmpty).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<String>()
              .where((String s) => s.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    return <String>[];
  }

  static List<int> _parseIntList(dynamic raw) {
    final Set<int> out = <int>{};
    dynamic src = raw;
    if (src is String && src.isNotEmpty) {
      try {
        src = jsonDecode(src);
      } catch (_) {
        src = null;
      }
    }
    if (src is List) {
      for (final dynamic item in src) {
        final int val = _clampNonNegInt(item, 0);
        if (val > 0) out.add(val);
      }
    }
    final List<int> sorted = out.toList()..sort();
    return sorted;
  }

  static Map<String, int> _parseUpgrades(dynamic raw) {
    dynamic src = raw;
    if (src is String && src.isNotEmpty) {
      try {
        src = jsonDecode(src);
      } catch (_) {
        src = null;
      }
    }
    if (src is! Map) return <String, int>{};
    final Map<String, int> out = <String, int>{};
    for (final MapEntry<dynamic, dynamic> entry in src.entries) {
      if (entry.key is String) {
        final int lv = _clampNonNegInt(entry.value, 0)
            .clamp(0, CoinProgression.maxBirdUpgradeLevel);
        if (lv > 0) {
          out[entry.key as String] = lv;
        }
      }
    }
    return out;
  }

  static String normalizeModeName(String? rawMode) {
    if (rawMode == GameMode.speedUp.name) {
      return GameMode.speedUp.name;
    }
    return GameMode.classic.name;
  }

  static PlayerProgressSnapshot sanitize(
    Map<String, dynamic>? raw, [
    String? _,
  ]) {
    final PlayerProgressSnapshot def = PlayerProgressSnapshot.defaults();
    if (raw == null) return def;

    final int totalPillars = _clampNonNegInt(raw['totalPillars'], 0);
    final int derivedLv = CoinProgression.levelFromTotalPillars(totalPillars);
    final int currentLevel = math.max(
      1,
      math.max(derivedLv, _clampNonNegInt(raw['currentLevel'], derivedLv)),
    );
    final int highestLevel = math.max(
      currentLevel,
      _clampNonNegInt(raw['highestLevel'], currentLevel),
    );

    final String selectedMap = (raw['selectedMap'] is String &&
            (raw['selectedMap'] as String).isNotEmpty &&
            GameMap.byId(raw['selectedMap'] as String) != null)
        ? raw['selectedMap'] as String
        : def.selectedMap;

    String selectedBird = def.selectedBird;
    if (raw['selectedBird'] is String) {
      for (final BirdSkin b in BirdSkin.values) {
        if (b.name == raw['selectedBird']) {
          selectedBird = b.name;
          break;
        }
      }
    }

    String? selectedPremium;
    if (raw['selectedPremiumBird'] is String &&
        (raw['selectedPremiumBird'] as String).isNotEmpty) {
      for (final PremiumBirdSkin p in PremiumBirdSkin.values) {
        if (p.name == raw['selectedPremiumBird']) {
          selectedPremium = p.name;
          break;
        }
      }
    }

    final Set<String> mapsSet = <String>{
      GameMap.skyPastel.id,
      selectedMap,
      ..._parseStringList(raw['unlockedMaps']),
    };
    final Set<String> birdsSet = <String>{
      BirdSkin.skyCap.name,
      selectedBird,
      ?selectedPremium,
      ..._parseStringList(raw['purchasedBirds']),
    };

    final int diamonds = _clampNonNegInt(raw['diamonds'], 0);
    final int totalDiamonds = math.max(
      diamonds,
      _clampNonNegInt(raw['totalDiamondsCollected'], diamonds),
    );

    final int goldenCoins = raw.containsKey('goldenCoins')
        ? _clampNonNegInt(raw['goldenCoins'], 0)
        : _clampNonNegInt(raw['goldenHearts'], 0);
    final int claimedPillarMilestones =
        _clampNonNegInt(raw['claimedPillarMilestones'], 0);
    final int lifelinesToReachLevel =
        _clampNonNegInt(raw['lifelinesToReachLevel'], 0);
    final int totalLifelinesUsed = math.max(
      lifelinesToReachLevel,
      _clampNonNegInt(raw['totalLifelinesUsed'], 0),
    );

    String diffName = def.difficulty;
    if (raw['difficulty'] is String) {
      for (final DifficultyLevel d in DifficultyLevel.values) {
        if (d.name == raw['difficulty']) {
          diffName = d.name;
          break;
        }
      }
    }

    final String modeName =
        normalizeModeName(raw['mode'] is String ? raw['mode'] as String : null);

    String qualityName = def.graphicsQuality;
    if (raw['graphicsQuality'] is String) {
      for (final GraphicsQuality q in GraphicsQuality.values) {
        if (q.name == raw['graphicsQuality']) {
          qualityName = q.name;
          break;
        }
      }
    }

    final int bestDistance = _clampNonNegInt(raw['bestDistance'], 0);
    final int totalDistance = math.max(
      bestDistance,
      _clampNonNegInt(raw['totalDistance'], bestDistance),
    );

    final String playerName = sanitizePlayerName(
      raw['playerName'] is String ? raw['playerName'] as String : null,
      fallback: defaultPlayerName,
    );

    return PlayerProgressSnapshot(
      version: saveVersion,
      updatedAt: (raw['updatedAt'] is String &&
              (raw['updatedAt'] as String).isNotEmpty)
          ? raw['updatedAt'] as String
          : DateTime.now().toUtc().toIso8601String(),
      playerName: playerName,
      currentLevel: currentLevel,
      highestLevel: highestLevel,
      bestScore: _clampNonNegInt(raw['bestScore'], 0),
      bestDistance: bestDistance,
      totalDistance: totalDistance,
      totalPillars: totalPillars,
      claimedPillarMilestones: claimedPillarMilestones,
      claimedLevelRewards: _parseIntList(raw['claimedLevelRewards']),
      totalDiamondsCollected: totalDiamonds,
      diamonds: diamonds,
      goldenCoins: goldenCoins,
      totalLifelinesUsed: totalLifelinesUsed,
      lifelinesToReachLevel: lifelinesToReachLevel,
      unlockedMaps: mapsSet.toList(),
      purchasedBirds: birdsSet.toList(),
      birdUpgrades: _parseUpgrades(raw['birdUpgrades']),
      selectedMap: selectedMap,
      selectedBird: selectedBird,
      selectedPremiumBird: selectedPremium,
      unlockedAchievements:
          _parseStringList(raw['unlockedAchievements']).toSet().toList(),
      difficulty: diffName,
      mode: modeName,
      muted: raw['muted'] == true,
      sfxEnabled: raw['sfxEnabled'] != false,
      bgmEnabled: raw['bgmEnabled'] != false,
      graphicsQuality: qualityName,
    );
  }
}

const Object _sentinel = Object();

class ProgressStorageService {
  ProgressStorageService(this._sfx);

  final SoundController _sfx;
  PlayerProgressSnapshot? _cache;
  bool _dirty = false;
  DateTime? _lastFlushAt;

  static const int _distanceSaveIntervalMs = 1400;

  PlayerProgressSnapshot load([String? _]) {
    final String? unifiedRaw = _sfx.loadUnifiedSaveJson();
    Map<String, dynamic>? primaryMap;
    if (unifiedRaw != null && unifiedRaw.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(unifiedRaw);
        if (decoded is Map) {
          primaryMap = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    // Also inspect legacy keys so existing progress is preserved on upgrade
    final String? legacyName = _sfx.loadPlayerName();
    final int legacyBest = _sfx.loadBestScore();
    final int legacyDist = _sfx.loadBestDistance();
    final int legacyTotalDist = _sfx.loadTotalDistance();
    final int legacyPillars = _sfx.loadTotalPillars();
    final int legacyClaimedMilestones = _sfx.loadClaimedPillarMilestones();
    final int legacyCurrLv = _sfx.loadCurrentLevel();
    final int legacyHighLv = _sfx.loadHighestLevel();
    final int legacyDiamonds = _sfx.loadDiamonds();
    final int legacyTotalDiamonds = _sfx.loadTotalDiamondsCollected();
    final int legacyGoldenCoins = _sfx.loadGoldenCoins();
    final List<String> legacyMaps =
        PlayerProgressSnapshot._parseStringList(_sfx.loadUnlockedMapsJson());
    final List<String> legacyBirds =
        PlayerProgressSnapshot._parseStringList(_sfx.loadPurchasedBirdsJson());
    final List<String> legacyAch =
        PlayerProgressSnapshot._parseStringList(_sfx.loadAchievementsJson());
    final Map<String, int> legacyUpgrades =
        PlayerProgressSnapshot._parseUpgrades(_sfx.loadBirdUpgradesJson());
    final String? legacySelectedMap = _sfx.loadSelectedMap();
    final String? legacySelectedBird = _sfx.loadSelectedBird();
    final String? legacySelectedPrem = _sfx.loadSelectedPremiumBird();
    final String? legacyDiff = _sfx.loadDifficulty();
    final String? legacyMode = _sfx.loadMode();
    final bool? legacyMuted = _sfx.loadMuted();
    final bool? legacySfxEnabled = _sfx.loadSfxEnabled();
    final bool? legacyBgmEnabled = _sfx.loadBgmEnabled();
    final String? legacyQuality = _sfx.loadGraphicsQuality();

    final bool hasLegacy = (legacyName != null && legacyName.isNotEmpty) ||
        legacyBest > 0 ||
        legacyDist > 0 ||
        legacyTotalDist > 0 ||
        legacyPillars > 0 ||
        legacyDiamonds > 0 ||
        legacyGoldenCoins > 0 ||
        legacyMaps.isNotEmpty ||
        legacyBirds.isNotEmpty ||
        legacyAch.isNotEmpty ||
        legacySelectedMap != null ||
        legacySelectedBird != null ||
        legacySfxEnabled != null ||
        legacyBgmEnabled != null ||
        legacyQuality != null;

    PlayerProgressSnapshot snapshot;
    if (primaryMap != null) {
      snapshot = PlayerProgressSnapshot.sanitize(primaryMap);
      if ((!primaryMap.containsKey('playerName') ||
              (primaryMap['playerName'] is String &&
                  (primaryMap['playerName'] as String).trim().isEmpty)) &&
          legacyName != null &&
          legacyName.trim().isNotEmpty) {
        snapshot = snapshot.copyWith(playerName: legacyName);
      }
      if (!primaryMap.containsKey('sfxEnabled') && legacySfxEnabled != null) {
        snapshot = snapshot.copyWith(sfxEnabled: legacySfxEnabled);
      }
      if (!primaryMap.containsKey('bgmEnabled') && legacyBgmEnabled != null) {
        snapshot = snapshot.copyWith(bgmEnabled: legacyBgmEnabled);
      }
      if (!primaryMap.containsKey('graphicsQuality') && legacyQuality != null) {
        snapshot = snapshot.copyWith(graphicsQuality: legacyQuality);
      }
      if (hasLegacy) {
        final int mergedPillars = math.max(snapshot.totalPillars, legacyPillars);
        final int derivedLv =
            CoinProgression.levelFromTotalPillars(mergedPillars);
        final int mergedCurrLv = math.max(
          derivedLv,
          math.max(snapshot.currentLevel, legacyCurrLv),
        );
        final int mergedHighLv = math.max(
          mergedCurrLv,
          math.max(snapshot.highestLevel, legacyHighLv),
        );
        final Map<String, int> mergedUpg = Map<String, int>.from(legacyUpgrades);
        for (final MapEntry<String, int> e in snapshot.birdUpgrades.entries) {
          mergedUpg[e.key] = math.max(mergedUpg[e.key] ?? 0, e.value);
        }
        final int mergedBestDist = math.max(snapshot.bestDistance, legacyDist);
        final int mergedTotalDist = math.max(
          mergedBestDist,
          math.max(snapshot.totalDistance, legacyTotalDist),
        );
        snapshot = snapshot.copyWith(
          currentLevel: mergedCurrLv,
          highestLevel: mergedHighLv,
          bestScore: math.max(snapshot.bestScore, legacyBest),
          bestDistance: mergedBestDist,
          totalDistance: mergedTotalDist,
          totalPillars: mergedPillars,
          claimedPillarMilestones: math.max(
            snapshot.claimedPillarMilestones,
            legacyClaimedMilestones,
          ),
          totalDiamondsCollected: math.max(
            snapshot.totalDiamondsCollected,
            math.max(legacyTotalDiamonds, legacyDiamonds),
          ),
          goldenCoins: primaryMap.containsKey('goldenCoins')
              ? snapshot.goldenCoins
              : math.max(snapshot.goldenCoins, legacyGoldenCoins),
          unlockedMaps: <String>{
            ...legacyMaps,
            ...snapshot.unlockedMaps,
          }.toList(),
          purchasedBirds: <String>{
            ...legacyBirds,
            ...snapshot.purchasedBirds,
          }.toList(),
          unlockedAchievements: <String>{
            ...legacyAch,
            ...snapshot.unlockedAchievements,
          }.toList(),
          birdUpgrades: mergedUpg,
        );
      }
    } else if (hasLegacy) {
      snapshot = PlayerProgressSnapshot.sanitize(<String, dynamic>{
        'playerName': legacyName,
        'currentLevel': legacyCurrLv,
        'highestLevel': legacyHighLv,
        'bestScore': legacyBest,
        'bestDistance': legacyDist,
        'totalDistance': math.max(legacyDist, legacyTotalDist),
        'totalPillars': legacyPillars,
        'claimedPillarMilestones': legacyClaimedMilestones,
        'diamonds': legacyDiamonds,
        'totalDiamondsCollected': math.max(legacyTotalDiamonds, legacyDiamonds),
        'goldenCoins': legacyGoldenCoins,
        'unlockedMaps': legacyMaps,
        'purchasedBirds': legacyBirds,
        'birdUpgrades': legacyUpgrades,
        'selectedMap': legacySelectedMap,
        'selectedBird': legacySelectedBird,
        'selectedPremiumBird': legacySelectedPrem,
        'unlockedAchievements': legacyAch,
        'difficulty': legacyDiff,
        'mode': legacyMode,
        'muted': legacyMuted ?? false,
        'sfxEnabled': legacySfxEnabled ?? true,
        'bgmEnabled': legacyBgmEnabled ?? true,
        'graphicsQuality': legacyQuality ?? GraphicsQuality.high.name,
      });
      _writeAll(snapshot);
    } else {
      snapshot = PlayerProgressSnapshot.defaults();
    }

    _cache = snapshot;
    _dirty = false;
    return snapshot;
  }

  PlayerProgressSnapshot saveSnapshot(
    PlayerProgressSnapshot next, {
    bool immediate = true,
  }) {
    final PlayerProgressSnapshot? prev = _cache;
    final int derivedLv =
        CoinProgression.levelFromTotalPillars(next.totalPillars);
    final int currLv = math.max(1, math.max(next.currentLevel, derivedLv));
    final int highLv = math.max(
      currLv,
      math.max(next.highestLevel, prev?.highestLevel ?? 1),
    );
    final int bestScore = math.max(next.bestScore, prev?.bestScore ?? 0);
    final int bestDist = math.max(next.bestDistance, prev?.bestDistance ?? 0);
    final int totalDist = math.max(
      bestDist,
      math.max(next.totalDistance, prev?.totalDistance ?? 0),
    );
    final int totalPillars =
        math.max(next.totalPillars, prev?.totalPillars ?? 0);
    final int claimedPillarMilestones = math.max(
      next.claimedPillarMilestones,
      prev?.claimedPillarMilestones ?? 0,
    );
    final int totalDiamonds = math.max(
      next.totalDiamondsCollected,
      math.max(prev?.totalDiamondsCollected ?? 0, next.diamonds),
    );
    final int goldenCoins = math.max(0, next.goldenCoins);
    final int totalLifelinesUsed = math.max(
      next.totalLifelinesUsed,
      prev?.totalLifelinesUsed ?? 0,
    );
    final int prevLevel = prev?.currentLevel ?? 1;
    final int rawLifelinesToLevel = currLv > prevLevel
        ? next.lifelinesToReachLevel
        : prevLevel > currLv
            ? (prev?.lifelinesToReachLevel ?? 0)
            : math.max(
                next.lifelinesToReachLevel,
                prev?.lifelinesToReachLevel ?? 0,
              );
    final int lifelinesToReachLevel =
        math.min(totalLifelinesUsed, math.max(0, rawLifelinesToLevel));

    final Set<String> maps = <String>{
      GameMap.skyPastel.id,
      next.selectedMap,
      ...?prev?.unlockedMaps,
      ...next.unlockedMaps,
    };
    final Set<String> birds = <String>{
      BirdSkin.skyCap.name,
      next.selectedBird,
      if (next.selectedPremiumBird != null) next.selectedPremiumBird!,
      ...?prev?.purchasedBirds,
      ...next.purchasedBirds,
    };
    final Set<String> achs = <String>{
      ...?prev?.unlockedAchievements,
      ...next.unlockedAchievements,
    };
    final Map<String, int> upgs = <String, int>{
      ...?prev?.birdUpgrades,
    };
    for (final MapEntry<String, int> e in next.birdUpgrades.entries) {
      upgs[e.key] = math.max(upgs[e.key] ?? 0, e.value);
    }

    final List<int> claimedLevelRewards = (<int>{
      ...?prev?.claimedLevelRewards,
      ...next.claimedLevelRewards,
    }.where((int lv) => lv > 0).toList()
      ..sort());

    final PlayerProgressSnapshot merged = next.copyWith(
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      playerName: PlayerProgressSnapshot.sanitizePlayerName(
        next.playerName,
        fallback: prev?.playerName ?? PlayerProgressSnapshot.defaultPlayerName,
      ),
      currentLevel: currLv,
      highestLevel: highLv,
      bestScore: bestScore,
      bestDistance: bestDist,
      totalDistance: totalDist,
      totalPillars: totalPillars,
      claimedPillarMilestones: claimedPillarMilestones,
      claimedLevelRewards: claimedLevelRewards,
      totalDiamondsCollected: totalDiamonds,
      goldenCoins: goldenCoins,
      totalLifelinesUsed: totalLifelinesUsed,
      lifelinesToReachLevel: lifelinesToReachLevel,
      unlockedMaps: maps.toList(),
      purchasedBirds: birds.toList(),
      unlockedAchievements: achs.toList(),
      birdUpgrades: upgs,
    );

    _cache = merged;
    _dirty = true;

    final DateTime now = DateTime.now();
    final bool debouncedDue = _lastFlushAt == null ||
        now.difference(_lastFlushAt!).inMilliseconds >= _distanceSaveIntervalMs;

    if (immediate || debouncedDue) {
      flush();
    }
    return merged;
  }

  void flush() {
    if (_cache == null) return;
    if (!_dirty && _sfx.loadUnifiedSaveJson() != null) return;
    _writeAll(_cache!);
    _dirty = false;
    _lastFlushAt = DateTime.now();
  }

  void _writeAll(PlayerProgressSnapshot s) {
    _sfx.saveUnifiedSaveJson(jsonEncode(s.toJson()));
    _sfx.savePlayerName(s.playerName);
    _sfx.saveBestScore(s.bestScore);
    _sfx.saveBestDistance(s.bestDistance);
    _sfx.saveTotalDistance(s.totalDistance);
    _sfx.saveCurrentLevel(s.currentLevel);
    _sfx.saveHighestLevel(s.highestLevel);
    _sfx.saveTotalPillars(s.totalPillars);
    _sfx.saveClaimedPillarMilestones(s.claimedPillarMilestones);
    _sfx.saveDiamonds(s.diamonds);
    _sfx.saveTotalDiamondsCollected(s.totalDiamondsCollected);
    _sfx.saveGoldenCoins(s.goldenCoins);
    _sfx.saveUnlockedMapsJson(jsonEncode(s.unlockedMaps));
    _sfx.savePurchasedBirdsJson(jsonEncode(s.purchasedBirds));
    _sfx.saveBirdUpgradesJson(jsonEncode(s.birdUpgrades));
    _sfx.saveSelectedMap(s.selectedMap);
    _sfx.saveSelectedBird(s.selectedBird);
    _sfx.saveSelectedPremiumBird(s.selectedPremiumBird);
    _sfx.saveAchievementsJson(jsonEncode(s.unlockedAchievements));
    _sfx.saveDifficulty(s.difficulty);
    _sfx.saveMode(s.mode);
    _sfx.saveMuted(s.muted);
    _sfx.saveSfxEnabled(s.sfxEnabled);
    _sfx.saveBgmEnabled(s.bgmEnabled);
    _sfx.saveGraphicsQuality(s.graphicsQuality);
  }
}
