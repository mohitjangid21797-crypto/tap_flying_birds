import 'dart:convert';
import 'dart:io';

/// Pure-Dart atomic persistent storage for non-web targets (Android/iOS/Desktop/VM tests).
/// Stores key-value entries in a persistent JSON file with `.tmp` -> rename atomic writes
/// and `.bak` corruption recovery so player progress survives restarts & device reboots.
class _NativeLocalStorage {
  static String? _customStorageDir;
  static Map<String, dynamic>? _memoryCache;

  static void setStorageDirectoryForTesting(String? dirPath) {
    _customStorageDir = dirPath;
    _memoryCache = null;
  }

  static Directory _resolveStorageDir() {
    if (_customStorageDir != null && _customStorageDir!.isNotEmpty) {
      return Directory(_customStorageDir!);
    }
    final String? appData = Platform.environment['APPDATA'] ??
        Platform.environment['LOCALAPPDATA'] ??
        Platform.environment['HOME'];
    if (appData != null && appData.isNotEmpty) {
      return Directory('$appData${Platform.pathSeparator}.tap_flying_bird');
    }
    return Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}tap_flying_bird',
    );
  }

  static File _primaryFile() => File(
        '${_resolveStorageDir().path}${Platform.pathSeparator}flappy_progress_kv.json',
      );

  static File _backupFile() => File(
        '${_resolveStorageDir().path}${Platform.pathSeparator}flappy_progress_kv.bak',
      );

  static Map<String, dynamic> _readStore() {
    if (_memoryCache != null) return _memoryCache!;
    for (final File f in <File>[_primaryFile(), _backupFile()]) {
      try {
        if (f.existsSync()) {
          final String raw = f.readAsStringSync();
          if (raw.trim().isNotEmpty) {
            final dynamic decoded = jsonDecode(raw);
            if (decoded is Map) {
              _memoryCache = Map<String, dynamic>.from(decoded);
              return _memoryCache!;
            }
          }
        }
      } catch (_) {
        // Fallback to backup or empty map if file is corrupted
      }
    }
    _memoryCache = <String, dynamic>{};
    return _memoryCache!;
  }

  static void _flushStore(Map<String, dynamic> store) {
    try {
      final Directory dir = _resolveStorageDir();
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final String encoded = jsonEncode(store);
      final File primary = _primaryFile();
      final File tmp = File('${primary.path}.tmp');
      tmp.writeAsStringSync(encoded, flush: true);
      if (primary.existsSync()) {
        try {
          primary.copySync(_backupFile().path);
        } catch (_) {}
      }
      tmp.renameSync(primary.path);
    } catch (_) {
      // Ignore unrecoverable filesystem errors (e.g. sandboxed test environments)
    }
  }

  static int? readInt(String key) {
    final dynamic v = _readStore()[key];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static void writeInt(String key, int value) {
    final Map<String, dynamic> store = _readStore();
    if (store[key] == value) return;
    store[key] = value;
    _flushStore(store);
  }

  static String? readString(String key) {
    final dynamic v = _readStore()[key];
    if (v is String && v.isNotEmpty) return v;
    return null;
  }

  static void writeString(String key, String value) {
    final Map<String, dynamic> store = _readStore();
    if (value.isEmpty) {
      if (!store.containsKey(key)) return;
      store.remove(key);
    } else {
      if (store[key] == value) return;
      store[key] = value;
    }
    _flushStore(store);
  }

  static bool? readBool(String key) {
    final dynamic v = _readStore()[key];
    if (v is bool) return v;
    if (v is String) {
      if (v == 'true') return true;
      if (v == 'false') return false;
    }
    return null;
  }

  static void writeBool(String key, bool value) {
    final Map<String, dynamic> store = _readStore();
    if (store[key] == value) return;
    store[key] = value;
    _flushStore(store);
  }
}

void setNativeStorageDirForTesting(String? dirPath) =>
    _NativeLocalStorage.setStorageDirectoryForTesting(dirPath);

void playWebSfx(String soundName, [double pitch = 1.0]) {
  // No-op on non-web platforms; native MethodChannel handles mobile audio.
}

void setWebMuted(bool muted) =>
    _NativeLocalStorage.writeBool('flappy_muted', muted);

bool? readWebMuted() => _NativeLocalStorage.readBool('flappy_muted');

void setWebSfxEnabled(bool enabled) =>
    _NativeLocalStorage.writeBool('flappy_sfx_enabled', enabled);

bool? readWebSfxEnabled() => _NativeLocalStorage.readBool('flappy_sfx_enabled');

void setWebBgmEnabled(bool enabled) =>
    _NativeLocalStorage.writeBool('flappy_bgm_enabled', enabled);

bool? readWebBgmEnabled() => _NativeLocalStorage.readBool('flappy_bgm_enabled');

int? readWebTotalDistance() =>
    _NativeLocalStorage.readInt('flappy_total_distance');

void writeWebTotalDistance(int distance) =>
    _NativeLocalStorage.writeInt('flappy_total_distance', distance);

String? readWebGraphicsQuality() =>
    _NativeLocalStorage.readString('flappy_graphics_quality');

void writeWebGraphicsQuality(String quality) =>
    _NativeLocalStorage.writeString('flappy_graphics_quality', quality);

void setWebPaused(bool paused) {}

void startWebBgm() {}

void stopWebBgm() {}

String? readWebUnifiedSave() =>
    _NativeLocalStorage.readString('flappy_save_v2');

void writeWebUnifiedSave(String json) =>
    _NativeLocalStorage.writeString('flappy_save_v2', json);

int? readWebBestScore() => _NativeLocalStorage.readInt('flappy_best_score');

void writeWebBestScore(int score) =>
    _NativeLocalStorage.writeInt('flappy_best_score', score);

int? readWebBestDistance() =>
    _NativeLocalStorage.readInt('flappy_best_distance');

void writeWebBestDistance(int distance) =>
    _NativeLocalStorage.writeInt('flappy_best_distance', distance);

int? readWebCurrentLevel() =>
    _NativeLocalStorage.readInt('flappy_current_level');

void writeWebCurrentLevel(int level) =>
    _NativeLocalStorage.writeInt('flappy_current_level', level);

int? readWebHighestLevel() =>
    _NativeLocalStorage.readInt('flappy_highest_level');

void writeWebHighestLevel(int level) =>
    _NativeLocalStorage.writeInt('flappy_highest_level', level);

int? readWebTotalHearts() =>
    _NativeLocalStorage.readInt('flappy_total_hearts');

void writeWebTotalHearts(int hearts) =>
    _NativeLocalStorage.writeInt('flappy_total_hearts', hearts);

String? readWebSelectedMap() =>
    _NativeLocalStorage.readString('flappy_selected_map');

void writeWebSelectedMap(String mapId) =>
    _NativeLocalStorage.writeString('flappy_selected_map', mapId);

String? readWebDifficulty() =>
    _NativeLocalStorage.readString('flappy_difficulty');

void writeWebDifficulty(String difficulty) =>
    _NativeLocalStorage.writeString('flappy_difficulty', difficulty);

String? readWebMode() => _NativeLocalStorage.readString('flappy_mode');

void writeWebMode(String mode) =>
    _NativeLocalStorage.writeString('flappy_mode', mode);

String? readWebDailyStorage() =>
    _NativeLocalStorage.readString('flappy_daily_leaderboard_v1');

void writeWebDailyStorage(String json) =>
    _NativeLocalStorage.writeString('flappy_daily_leaderboard_v1', json);

String? readWebSelectedBird() =>
    _NativeLocalStorage.readString('flappy_selected_bird');

void writeWebSelectedBird(String birdId) =>
    _NativeLocalStorage.writeString('flappy_selected_bird', birdId);

int? readWebSpentHearts() =>
    _NativeLocalStorage.readInt('flappy_spent_hearts');

void writeWebSpentHearts(int hearts) =>
    _NativeLocalStorage.writeInt('flappy_spent_hearts', hearts);

String? readWebPurchasedBirds() =>
    _NativeLocalStorage.readString('flappy_purchased_birds');

void writeWebPurchasedBirds(String json) =>
    _NativeLocalStorage.writeString('flappy_purchased_birds', json);

String? readWebSelectedPremiumBird() =>
    _NativeLocalStorage.readString('flappy_selected_premium_bird');

void writeWebSelectedPremiumBird(String skinId) =>
    _NativeLocalStorage.writeString('flappy_selected_premium_bird', skinId);

String? readWebBirdUpgrades() =>
    _NativeLocalStorage.readString('flappy_bird_upgrades');

void writeWebBirdUpgrades(String json) =>
    _NativeLocalStorage.writeString('flappy_bird_upgrades', json);

int? readWebGoldenCoins() =>
    _NativeLocalStorage.readInt('flappy_golden_coins');

void writeWebGoldenCoins(int coins) =>
    _NativeLocalStorage.writeInt('flappy_golden_coins', coins);

int? readWebGoldenHearts() =>
    _NativeLocalStorage.readInt('flappy_golden_hearts');

void writeWebGoldenHearts(int hearts) =>
    _NativeLocalStorage.writeInt('flappy_golden_hearts', hearts);

int? readWebDiamonds() => _NativeLocalStorage.readInt('flappy_diamonds');

void writeWebDiamonds(int diamonds) =>
    _NativeLocalStorage.writeInt('flappy_diamonds', diamonds);

int? readWebTotalDiamondsCollected() =>
    _NativeLocalStorage.readInt('flappy_total_diamonds_collected');

void writeWebTotalDiamondsCollected(int diamonds) =>
    _NativeLocalStorage.writeInt('flappy_total_diamonds_collected', diamonds);

int? readWebTotalPillars() =>
    _NativeLocalStorage.readInt('flappy_total_pillars');

void writeWebTotalPillars(int pillars) =>
    _NativeLocalStorage.writeInt('flappy_total_pillars', pillars);

int? readWebClaimedPillarMilestones() =>
    _NativeLocalStorage.readInt('flappy_claimed_pillar_milestones');

void writeWebClaimedPillarMilestones(int milestones) =>
    _NativeLocalStorage.writeInt('flappy_claimed_pillar_milestones', milestones);

String? readWebUnlockedMaps() =>
    _NativeLocalStorage.readString('flappy_unlocked_maps');

void writeWebUnlockedMaps(String json) =>
    _NativeLocalStorage.writeString('flappy_unlocked_maps', json);

String? readWebAchievements() =>
    _NativeLocalStorage.readString('flappy_achievements');

void writeWebAchievements(String json) =>
    _NativeLocalStorage.writeString('flappy_achievements', json);

int? readWebLastHeartsRemaining() =>
    _NativeLocalStorage.readInt('flappy_last_hearts_remaining');

void writeWebLastHeartsRemaining(int hearts) =>
    _NativeLocalStorage.writeInt('flappy_last_hearts_remaining', hearts);

String? readWebPlayerName() =>
    _NativeLocalStorage.readString('flappy_player_name');

void writeWebPlayerName(String name) =>
    _NativeLocalStorage.writeString('flappy_player_name', name);
