import 'dart:js_interop';

void setNativeStorageDirForTesting(String? dirPath) {}

@JS('flappySfx')
external void _jsPlayFlappySfx(JSString soundName, JSNumber pitch);

@JS('flappySetMuted')
external void _jsSetMuted(JSBoolean muted);

@JS('flappyGetMuted')
external bool? _jsGetMuted();

@JS('flappySetSfxEnabled')
external void _jsSetSfxEnabled(JSBoolean enabled);

@JS('flappyGetSfxEnabled')
external bool? _jsGetSfxEnabled();

@JS('flappySetBgmEnabled')
external void _jsSetBgmEnabled(JSBoolean enabled);

@JS('flappyGetBgmEnabled')
external bool? _jsGetBgmEnabled();

@JS('flappyGetTotalDistance')
external int? _jsGetTotalDistance();

@JS('flappySetTotalDistance')
external void _jsSetTotalDistance(int distance);

@JS('flappyGetGraphicsQuality')
external String? _jsGetGraphicsQuality();

@JS('flappySetGraphicsQuality')
external void _jsSetGraphicsQuality(String quality);

@JS('flappySetPaused')
external void _jsSetPaused(JSBoolean paused);

@JS('flappyStartBgm')
external void _jsStartBgm();

@JS('flappyStopBgm')
external void _jsStopBgm();

@JS('flappyGetUnifiedSave')
external String? _jsGetUnifiedSave();

@JS('flappySetUnifiedSave')
external void _jsSetUnifiedSave(String json);

@JS('flappyGetPlayerName')
external String? _jsGetPlayerName();

@JS('flappySetPlayerName')
external void _jsSetPlayerName(String name);

@JS('flappyGetBestScore')
external int? _jsGetBestScore();

@JS('flappySetBestScore')
external void _jsSetBestScore(int score);

@JS('flappyGetBestDistance')
external int? _jsGetBestDistance();

@JS('flappySetBestDistance')
external void _jsSetBestDistance(int distance);

@JS('flappyGetCurrentLevel')
external int? _jsGetCurrentLevel();

@JS('flappySetCurrentLevel')
external void _jsSetCurrentLevel(int level);

@JS('flappyGetHighestLevel')
external int? _jsGetHighestLevel();

@JS('flappySetHighestLevel')
external void _jsSetHighestLevel(int level);

@JS('flappyGetTotalHearts')
external int? _jsGetTotalHearts();

@JS('flappySetTotalHearts')
external void _jsSetTotalHearts(int hearts);

@JS('flappyGetSelectedMap')
external String? _jsGetSelectedMap();

@JS('flappySetSelectedMap')
external void _jsSetSelectedMap(String mapId);

@JS('flappyGetDifficulty')
external String? _jsGetDifficulty();

@JS('flappySetDifficulty')
external void _jsSetDifficulty(String difficulty);

@JS('flappyGetMode')
external String? _jsGetMode();

@JS('flappySetMode')
external void _jsSetMode(String mode);

@JS('flappyGetDailyStorage')
external String? _jsGetDailyStorage();

@JS('flappySetDailyStorage')
external void _jsSetDailyStorage(String json);

@JS('flappyGetSelectedBird')
external String? _jsGetSelectedBird();

@JS('flappySetSelectedBird')
external void _jsSetSelectedBird(String birdId);

@JS('flappyGetSpentHearts')
external int? _jsGetSpentHearts();

@JS('flappySetSpentHearts')
external void _jsSetSpentHearts(int hearts);

@JS('flappyGetPurchasedBirds')
external String? _jsGetPurchasedBirds();

@JS('flappySetPurchasedBirds')
external void _jsSetPurchasedBirds(String json);

@JS('flappyGetSelectedPremiumBird')
external String? _jsGetSelectedPremiumBird();

@JS('flappySetSelectedPremiumBird')
external void _jsSetSelectedPremiumBird(String skinId);

@JS('flappyGetBirdUpgrades')
external String? _jsGetBirdUpgrades();

@JS('flappySetBirdUpgrades')
external void _jsSetBirdUpgrades(String json);

@JS('flappyGetGoldenCoins')
external int? _jsGetGoldenCoins();

@JS('flappySetGoldenCoins')
external void _jsSetGoldenCoins(int coins);

@JS('flappyGetGoldenHearts')
external int? _jsGetGoldenHearts();

@JS('flappySetGoldenHearts')
external void _jsSetGoldenHearts(int hearts);

@JS('flappyGetDiamonds')
external int? _jsGetDiamonds();

@JS('flappySetDiamonds')
external void _jsSetDiamonds(int diamonds);

@JS('flappyGetTotalDiamondsCollected')
external int? _jsGetTotalDiamondsCollected();

@JS('flappySetTotalDiamondsCollected')
external void _jsSetTotalDiamondsCollected(int diamonds);

@JS('flappyGetTotalPillars')
external int? _jsGetTotalPillars();

@JS('flappySetTotalPillars')
external void _jsSetTotalPillars(int pillars);

@JS('flappyGetClaimedPillarMilestones')
external int? _jsGetClaimedPillarMilestones();

@JS('flappySetClaimedPillarMilestones')
external void _jsSetClaimedPillarMilestones(int milestones);

@JS('flappyGetUnlockedMaps')
external String? _jsGetUnlockedMaps();

@JS('flappySetUnlockedMaps')
external void _jsSetUnlockedMaps(String json);

@JS('flappyGetAchievements')
external String? _jsGetAchievements();

@JS('flappySetAchievements')
external void _jsSetAchievements(String json);

@JS('flappyGetLastHeartsRemaining')
external int? _jsGetLastHeartsRemaining();

@JS('flappySetLastHeartsRemaining')
external void _jsSetLastHeartsRemaining(int hearts);

void playWebSfx(String soundName, [double pitch = 1.0]) {
  try {
    _jsPlayFlappySfx(soundName.toJS, pitch.toJS);
  } catch (_) {}
}

void setWebMuted(bool muted) {
  try {
    _jsSetMuted(muted.toJS);
  } catch (_) {}
}

bool? readWebMuted() {
  try {
    return _jsGetMuted();
  } catch (_) {
    return null;
  }
}

void setWebSfxEnabled(bool enabled) {
  try {
    _jsSetSfxEnabled(enabled.toJS);
  } catch (_) {}
}

bool? readWebSfxEnabled() {
  try {
    return _jsGetSfxEnabled();
  } catch (_) {
    return null;
  }
}

void setWebBgmEnabled(bool enabled) {
  try {
    _jsSetBgmEnabled(enabled.toJS);
  } catch (_) {}
}

bool? readWebBgmEnabled() {
  try {
    return _jsGetBgmEnabled();
  } catch (_) {
    return null;
  }
}

int? readWebTotalDistance() {
  try {
    return _jsGetTotalDistance();
  } catch (_) {
    return null;
  }
}

void writeWebTotalDistance(int distance) {
  try {
    _jsSetTotalDistance(distance);
  } catch (_) {}
}

String? readWebGraphicsQuality() {
  try {
    final String? val = _jsGetGraphicsQuality();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebGraphicsQuality(String quality) {
  try {
    _jsSetGraphicsQuality(quality);
  } catch (_) {}
}

void setWebPaused(bool paused) {
  try {
    _jsSetPaused(paused.toJS);
  } catch (_) {}
}

void startWebBgm() {
  try {
    _jsStartBgm();
  } catch (_) {}
}

void stopWebBgm() {
  try {
    _jsStopBgm();
  } catch (_) {}
}

String? readWebUnifiedSave() {
  try {
    final String? val = _jsGetUnifiedSave();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebUnifiedSave(String json) {
  try {
    _jsSetUnifiedSave(json);
  } catch (_) {}
}

int? readWebBestScore() {
  try {
    return _jsGetBestScore();
  } catch (_) {
    return null;
  }
}

void writeWebBestScore(int score) {
  try {
    _jsSetBestScore(score);
  } catch (_) {}
}

int? readWebBestDistance() {
  try {
    return _jsGetBestDistance();
  } catch (_) {
    return null;
  }
}

void writeWebBestDistance(int distance) {
  try {
    _jsSetBestDistance(distance);
  } catch (_) {}
}

int? readWebCurrentLevel() {
  try {
    return _jsGetCurrentLevel();
  } catch (_) {
    return null;
  }
}

void writeWebCurrentLevel(int level) {
  try {
    _jsSetCurrentLevel(level);
  } catch (_) {}
}

int? readWebHighestLevel() {
  try {
    return _jsGetHighestLevel();
  } catch (_) {
    return null;
  }
}

void writeWebHighestLevel(int level) {
  try {
    _jsSetHighestLevel(level);
  } catch (_) {}
}

int? readWebTotalHearts() {
  try {
    return _jsGetTotalHearts();
  } catch (_) {
    return null;
  }
}

void writeWebTotalHearts(int hearts) {
  try {
    _jsSetTotalHearts(hearts);
  } catch (_) {}
}

String? readWebSelectedMap() {
  try {
    final String? val = _jsGetSelectedMap();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebSelectedMap(String mapId) {
  try {
    _jsSetSelectedMap(mapId);
  } catch (_) {}
}

String? readWebDifficulty() {
  try {
    final String? val = _jsGetDifficulty();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebDifficulty(String difficulty) {
  try {
    _jsSetDifficulty(difficulty);
  } catch (_) {}
}

String? readWebMode() {
  try {
    final String? val = _jsGetMode();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebMode(String mode) {
  try {
    _jsSetMode(mode);
  } catch (_) {}
}

String? readWebDailyStorage() {
  try {
    final String? val = _jsGetDailyStorage();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebDailyStorage(String json) {
  try {
    _jsSetDailyStorage(json);
  } catch (_) {}
}

String? readWebSelectedBird() {
  try {
    final String? val = _jsGetSelectedBird();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebSelectedBird(String birdId) {
  try {
    _jsSetSelectedBird(birdId);
  } catch (_) {}
}

int? readWebSpentHearts() {
  try {
    return _jsGetSpentHearts();
  } catch (_) {
    return null;
  }
}

void writeWebSpentHearts(int hearts) {
  try {
    _jsSetSpentHearts(hearts);
  } catch (_) {}
}

String? readWebPurchasedBirds() {
  try {
    final String? val = _jsGetPurchasedBirds();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebPurchasedBirds(String json) {
  try {
    _jsSetPurchasedBirds(json);
  } catch (_) {}
}

String? readWebSelectedPremiumBird() {
  try {
    final String? val = _jsGetSelectedPremiumBird();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebSelectedPremiumBird(String skinId) {
  try {
    _jsSetSelectedPremiumBird(skinId);
  } catch (_) {}
}

String? readWebBirdUpgrades() {
  try {
    final String? val = _jsGetBirdUpgrades();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebBirdUpgrades(String json) {
  try {
    _jsSetBirdUpgrades(json);
  } catch (_) {}
}

int? readWebGoldenCoins() {
  try {
    return _jsGetGoldenCoins();
  } catch (_) {
    return null;
  }
}

void writeWebGoldenCoins(int coins) {
  try {
    _jsSetGoldenCoins(coins);
  } catch (_) {}
}

int? readWebGoldenHearts() {
  try {
    return _jsGetGoldenHearts();
  } catch (_) {
    return null;
  }
}

void writeWebGoldenHearts(int hearts) {
  try {
    _jsSetGoldenHearts(hearts);
  } catch (_) {}
}

int? readWebDiamonds() {
  try {
    return _jsGetDiamonds();
  } catch (_) {
    return null;
  }
}

void writeWebDiamonds(int diamonds) {
  try {
    _jsSetDiamonds(diamonds);
  } catch (_) {}
}

int? readWebTotalDiamondsCollected() {
  try {
    return _jsGetTotalDiamondsCollected();
  } catch (_) {
    return null;
  }
}

void writeWebTotalDiamondsCollected(int diamonds) {
  try {
    _jsSetTotalDiamondsCollected(diamonds);
  } catch (_) {}
}

int? readWebTotalPillars() {
  try {
    return _jsGetTotalPillars();
  } catch (_) {
    return null;
  }
}

void writeWebTotalPillars(int pillars) {
  try {
    _jsSetTotalPillars(pillars);
  } catch (_) {}
}

int? readWebClaimedPillarMilestones() {
  try {
    return _jsGetClaimedPillarMilestones();
  } catch (_) {
    return null;
  }
}

void writeWebClaimedPillarMilestones(int milestones) {
  try {
    _jsSetClaimedPillarMilestones(milestones);
  } catch (_) {}
}

String? readWebUnlockedMaps() {
  try {
    final String? val = _jsGetUnlockedMaps();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebUnlockedMaps(String json) {
  try {
    _jsSetUnlockedMaps(json);
  } catch (_) {}
}

String? readWebAchievements() {
  try {
    final String? val = _jsGetAchievements();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebAchievements(String json) {
  try {
    _jsSetAchievements(json);
  } catch (_) {}
}

int? readWebLastHeartsRemaining() {
  try {
    return _jsGetLastHeartsRemaining();
  } catch (_) {
    return null;
  }
}

void writeWebLastHeartsRemaining(int hearts) {
  try {
    _jsSetLastHeartsRemaining(hearts);
  } catch (_) {}
}

String? readWebPlayerName() {
  try {
    final String? val = _jsGetPlayerName();
    if (val == null || val.isEmpty) return null;
    return val;
  } catch (_) {
    return null;
  }
}

void writeWebPlayerName(String name) {
  try {
    _jsSetPlayerName(name);
  } catch (_) {}
}
