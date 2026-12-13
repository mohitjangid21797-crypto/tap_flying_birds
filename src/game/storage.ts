import {
  DIFFICULTY_VALUES,
  GAME_MODE_VALUES,
  GRAPHICS_QUALITY_VALUES,
  getMapById,
  type DifficultyLevel,
  type GameMode,
  type GraphicsQuality,
} from './config';
import { CoinProgression } from './progression';
import type { PlayerProgressSnapshot } from './types';

export const DEFAULT_PLAYER_NAME = 'Sky Pilot';
export const SAVE_VERSION = 1;

const KEYS = {
  bestScore: 'flappy_best_score',
  bestDistance: 'flappy_best_distance',
  totalDistance: 'flappy_total_distance',
  totalPillars: 'flappy_total_pillars',
  claimedPillarMilestones: 'flappy_claimed_pillar_milestones',
  goldenCoins: 'flappy_golden_coins',
  goldenCoinsLegacy: 'flappy_golden_hearts',
  diamonds: 'flappy_diamonds',
  totalDiamonds: 'flappy_total_diamonds',
  currentLevel: 'flappy_current_level',
  highestLevel: 'flappy_highest_level',
  lifelinesUsed: 'flappy_lifelines_used',
  lifelinesForLevel: 'flappy_lifelines_for_level',
  playerName: 'flappy_player_name',
  unlockedMaps: 'flappy_unlocked_maps',
  purchasedBirds: 'flappy_purchased_birds',
  birdUpgrades: 'flappy_bird_upgrades',
  achievements: 'flappy_unlocked_achievements',
  selectedMap: 'flappy_selected_map',
  selectedBird: 'flappy_selected_bird',
  selectedPremiumBird: 'flappy_selected_premium_bird',
  difficulty: 'flappy_difficulty',
  mode: 'flappy_mode',
  muted: 'flappy_muted',
  sfxEnabled: 'flappy_sfx_enabled',
  bgmEnabled: 'flappy_bgm_enabled',
  graphicsQuality: 'flappy_graphics_quality',
  progressSnapshot: 'flappy_bird_progress_v1',
} as const;

function readStr(key: string): string | null {
  try {
    return window.localStorage.getItem(key);
  } catch {
    return null;
  }
}

function writeStr(key: string, val: string): void {
  try {
    window.localStorage.setItem(key, val);
  } catch {
    // Ignore storage quota / privacy mode failures
  }
}

function readInt(key: string, fallback = 0): number {
  const raw = readStr(key);
  if (raw === null) return fallback;
  const parsed = parseInt(raw, 10);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function readBool(key: string, fallback: boolean): boolean {
  const raw = readStr(key);
  if (raw === '1' || raw === 'true') return true;
  if (raw === '0' || raw === 'false') return false;
  return fallback;
}

function readCsvList(key: string): string[] {
  const raw = readStr(key);
  if (!raw) return [];
  return raw
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
}

export function sanitizePlayerName(
  raw: string | null | undefined,
  fallback = DEFAULT_PLAYER_NAME
): string {
  const cleaned = (raw ?? '')
    .replace(/\s+/g, ' ')
    .replace(/[\r\n]/g, '')
    .trim();
  if (!cleaned) return fallback;
  return cleaned.length > 18 ? cleaned.slice(0, 18) : cleaned;
}

export function sanitizeSnapshot(
  raw: PlayerProgressSnapshot
): PlayerProgressSnapshot {
  const totalPillars = Math.max(0, raw.totalPillars);
  const claimedPillarMilestones = Math.max(0, raw.claimedPillarMilestones);
  const derivedLevel = CoinProgression.levelFromTotalPillars(totalPillars);
  const currentLevel = Math.max(1, Math.max(raw.currentLevel, derivedLevel));
  const highestLevel = Math.max(currentLevel, raw.highestLevel);

  const unlockedMapsSet = new Set<string>(['skyPastel', ...raw.unlockedMaps]);
  const purchasedBirdsSet = new Set<string>(['skyCap', ...raw.purchasedBirds]);

  const upgrades: Record<string, number> = {};
  for (const [k, v] of Object.entries(raw.birdUpgrades ?? {})) {
    const cleanKey = k.trim();
    if (!cleanKey) continue;
    const clamped = Math.max(0, Math.min(5, Math.floor(v)));
    if (clamped > 0) upgrades[cleanKey] = clamped;
  }

  const chosenMap = getMapById(raw.selectedMap);
  const selectedMap = CoinProgression.isMapUnlocked(chosenMap.id, [
    ...unlockedMapsSet,
  ])
    ? chosenMap.id
    : 'skyPastel';

  const difficulty: DifficultyLevel = DIFFICULTY_VALUES.includes(raw.difficulty)
    ? raw.difficulty
    : 'normal';
  const mode: GameMode = GAME_MODE_VALUES.includes(raw.mode)
    ? raw.mode
    : 'classic';
  const graphicsQuality: GraphicsQuality = GRAPHICS_QUALITY_VALUES.includes(
    raw.graphicsQuality
  )
    ? raw.graphicsQuality
    : 'high';

  return {
    version: SAVE_VERSION,
    updatedAt: raw.updatedAt || new Date().toISOString(),
    playerName: sanitizePlayerName(raw.playerName),
    currentLevel,
    highestLevel,
    bestScore: Math.max(0, raw.bestScore),
    bestDistance: Math.max(0, raw.bestDistance),
    totalDistance: Math.max(raw.bestDistance, raw.totalDistance),
    totalPillars,
    claimedPillarMilestones,
    totalDiamondsCollected: Math.max(0, raw.totalDiamondsCollected),
    diamonds: Math.max(0, raw.diamonds),
    goldenCoins: Math.max(0, raw.goldenCoins),
    totalLifelinesUsed: Math.max(0, raw.totalLifelinesUsed),
    lifelinesToReachLevel: Math.max(0, raw.lifelinesToReachLevel),
    unlockedMaps: [...unlockedMapsSet],
    purchasedBirds: [...purchasedBirdsSet],
    birdUpgrades: upgrades,
    selectedMap,
    selectedBird: raw.selectedBird || 'skyCap',
    selectedPremiumBird: raw.selectedPremiumBird || null,
    unlockedAchievements: Array.from(new Set(raw.unlockedAchievements ?? [])),
    difficulty,
    mode,
    muted: Boolean(raw.muted),
    sfxEnabled: raw.sfxEnabled !== false,
    bgmEnabled: raw.bgmEnabled !== false,
    graphicsQuality,
  };
}

export function loadProgressSnapshot(): PlayerProgressSnapshot {
  let jsonSnap: Partial<PlayerProgressSnapshot> | null = null;
  const rawJson = readStr(KEYS.progressSnapshot);
  if (rawJson) {
    try {
      const parsed = JSON.parse(rawJson);
      if (parsed && typeof parsed === 'object') {
        jsonSnap = parsed as Partial<PlayerProgressSnapshot>;
      }
    } catch {
      jsonSnap = null;
    }
  }

  const hasStoredCoinsKey =
    readStr(KEYS.goldenCoins) !== null ||
    (jsonSnap !== null && typeof jsonSnap.goldenCoins === 'number');
  const legacyCoins = readInt(KEYS.goldenCoinsLegacy, 0);
  const directCoins = readInt(KEYS.goldenCoins, legacyCoins);
  const resolvedCoins = hasStoredCoinsKey
    ? Math.max(0, Math.floor(jsonSnap?.goldenCoins ?? directCoins))
    : Math.max(0, legacyCoins);

  const directDiamonds = readInt(KEYS.diamonds, 0);
  const resolvedDiamonds =
    typeof jsonSnap?.diamonds === 'number'
      ? Math.max(0, jsonSnap.diamonds)
      : Math.max(0, directDiamonds);

  const totalPillars = Math.max(
    readInt(KEYS.totalPillars, 0),
    jsonSnap?.totalPillars ?? 0
  );
  const claimedPillarMilestones = Math.max(
    readInt(KEYS.claimedPillarMilestones, 0),
    jsonSnap?.claimedPillarMilestones ?? 0
  );

  const bestScore = Math.max(
    readInt(KEYS.bestScore, 0),
    jsonSnap?.bestScore ?? 0
  );
  const bestDistance = Math.max(
    readInt(KEYS.bestDistance, 0),
    jsonSnap?.bestDistance ?? 0
  );
  const totalDistance = Math.max(
    readInt(KEYS.totalDistance, 0),
    jsonSnap?.totalDistance ?? 0
  );
  const totalDiamondsCollected = Math.max(
    Math.max(readInt(KEYS.totalDiamonds, 0), jsonSnap?.totalDiamondsCollected ?? 0),
    resolvedDiamonds
  );

  const unlockedMaps = Array.from(
    new Set<string>([
      'skyPastel',
      ...readCsvList(KEYS.unlockedMaps),
      ...(jsonSnap?.unlockedMaps ?? []),
    ])
  );
  const purchasedBirds = Array.from(
    new Set<string>([
      'skyCap',
      ...readCsvList(KEYS.purchasedBirds),
      ...(jsonSnap?.purchasedBirds ?? []),
    ])
  );
  const unlockedAchievements = Array.from(
    new Set<string>([
      ...readCsvList(KEYS.achievements),
      ...(jsonSnap?.unlockedAchievements ?? []),
    ])
  );

  let directUpgrades: Record<string, number> = {};
  const rawUpg = readStr(KEYS.birdUpgrades);
  if (rawUpg) {
    try {
      directUpgrades = JSON.parse(rawUpg) as Record<string, number>;
    } catch {
      directUpgrades = {};
    }
  }
  const mergedUpgrades: Record<string, number> = { ...directUpgrades };
  if (jsonSnap?.birdUpgrades) {
    for (const [k, v] of Object.entries(jsonSnap.birdUpgrades)) {
      mergedUpgrades[k] = Math.max(mergedUpgrades[k] ?? 0, v);
    }
  }

  return sanitizeSnapshot({
    version: SAVE_VERSION,
    updatedAt: jsonSnap?.updatedAt ?? new Date().toISOString(),
    playerName:
      jsonSnap?.playerName ?? readStr(KEYS.playerName) ?? DEFAULT_PLAYER_NAME,
    currentLevel: Math.max(
      readInt(KEYS.currentLevel, 1),
      jsonSnap?.currentLevel ?? 1
    ),
    highestLevel: Math.max(
      readInt(KEYS.highestLevel, 1),
      jsonSnap?.highestLevel ?? 1
    ),
    bestScore,
    bestDistance,
    totalDistance,
    totalPillars,
    claimedPillarMilestones,
    totalDiamondsCollected,
    diamonds: resolvedDiamonds,
    goldenCoins: resolvedCoins,
    totalLifelinesUsed: Math.max(
      readInt(KEYS.lifelinesUsed, 0),
      jsonSnap?.totalLifelinesUsed ?? 0
    ),
    lifelinesToReachLevel: Math.max(
      readInt(KEYS.lifelinesForLevel, 0),
      jsonSnap?.lifelinesToReachLevel ?? 0
    ),
    unlockedMaps,
    purchasedBirds,
    birdUpgrades: mergedUpgrades,
    selectedMap:
      jsonSnap?.selectedMap ?? readStr(KEYS.selectedMap) ?? 'skyPastel',
    selectedBird:
      jsonSnap?.selectedBird ?? readStr(KEYS.selectedBird) ?? 'skyCap',
    selectedPremiumBird:
      jsonSnap?.selectedPremiumBird ?? readStr(KEYS.selectedPremiumBird),
    unlockedAchievements,
    difficulty:
      (jsonSnap?.difficulty as DifficultyLevel) ??
      (readStr(KEYS.difficulty) as DifficultyLevel) ??
      'normal',
    mode:
      (jsonSnap?.mode as GameMode) ??
      (readStr(KEYS.mode) as GameMode) ??
      'classic',
    muted:
      typeof jsonSnap?.muted === 'boolean'
        ? jsonSnap.muted
        : readBool(KEYS.muted, false),
    sfxEnabled:
      typeof jsonSnap?.sfxEnabled === 'boolean'
        ? jsonSnap.sfxEnabled
        : readBool(KEYS.sfxEnabled, true),
    bgmEnabled:
      typeof jsonSnap?.bgmEnabled === 'boolean'
        ? jsonSnap.bgmEnabled
        : readBool(KEYS.bgmEnabled, true),
    graphicsQuality:
      (jsonSnap?.graphicsQuality as GraphicsQuality) ??
      (readStr(KEYS.graphicsQuality) as GraphicsQuality) ??
      'high',
  });
}

export function saveProgressSnapshot(
  next: PlayerProgressSnapshot
): PlayerProgressSnapshot {
  const prev = loadProgressSnapshot();
  const merged = sanitizeSnapshot({
    ...next,
    updatedAt: new Date().toISOString(),
    bestScore: Math.max(prev.bestScore, next.bestScore),
    bestDistance: Math.max(prev.bestDistance, next.bestDistance),
    totalDistance: Math.max(prev.totalDistance, next.totalDistance),
    totalPillars: Math.max(prev.totalPillars, next.totalPillars),
    claimedPillarMilestones: Math.max(
      prev.claimedPillarMilestones,
      next.claimedPillarMilestones
    ),
    totalDiamondsCollected: Math.max(
      prev.totalDiamondsCollected,
      next.totalDiamondsCollected
    ),
    currentLevel: Math.max(prev.currentLevel, next.currentLevel),
    highestLevel: Math.max(prev.highestLevel, next.highestLevel),
    totalLifelinesUsed: Math.max(
      prev.totalLifelinesUsed,
      next.totalLifelinesUsed
    ),
    goldenCoins: Math.max(0, next.goldenCoins),
    diamonds: Math.max(0, next.diamonds),
    unlockedMaps: [...prev.unlockedMaps, ...next.unlockedMaps],
    purchasedBirds: [...prev.purchasedBirds, ...next.purchasedBirds],
    unlockedAchievements: [
      ...prev.unlockedAchievements,
      ...next.unlockedAchievements,
    ],
  });

  writeStr(KEYS.progressSnapshot, JSON.stringify(merged));
  writeStr(KEYS.playerName, merged.playerName);
  writeStr(KEYS.currentLevel, String(merged.currentLevel));
  writeStr(KEYS.highestLevel, String(merged.highestLevel));
  writeStr(KEYS.bestScore, String(merged.bestScore));
  writeStr(KEYS.bestDistance, String(merged.bestDistance));
  writeStr(KEYS.totalDistance, String(merged.totalDistance));
  writeStr(KEYS.totalPillars, String(merged.totalPillars));
  writeStr(
    KEYS.claimedPillarMilestones,
    String(merged.claimedPillarMilestones)
  );
  writeStr(KEYS.totalDiamonds, String(merged.totalDiamondsCollected));
  writeStr(KEYS.diamonds, String(merged.diamonds));
  writeStr(KEYS.goldenCoins, String(merged.goldenCoins));
  writeStr(KEYS.goldenCoinsLegacy, String(merged.goldenCoins));
  writeStr(KEYS.lifelinesUsed, String(merged.totalLifelinesUsed));
  writeStr(KEYS.lifelinesForLevel, String(merged.lifelinesToReachLevel));
  writeStr(KEYS.unlockedMaps, merged.unlockedMaps.join(','));
  writeStr(KEYS.purchasedBirds, merged.purchasedBirds.join(','));
  writeStr(KEYS.birdUpgrades, JSON.stringify(merged.birdUpgrades));
  writeStr(KEYS.achievements, merged.unlockedAchievements.join(','));
  writeStr(KEYS.selectedMap, merged.selectedMap);
  writeStr(KEYS.selectedBird, merged.selectedBird);
  writeStr(KEYS.selectedPremiumBird, merged.selectedPremiumBird ?? '');
  writeStr(KEYS.difficulty, merged.difficulty);
  writeStr(KEYS.mode, merged.mode);
  writeStr(KEYS.muted, merged.muted ? '1' : '0');
  writeStr(KEYS.sfxEnabled, merged.sfxEnabled ? '1' : '0');
  writeStr(KEYS.bgmEnabled, merged.bgmEnabled ? '1' : '0');
  writeStr(KEYS.graphicsQuality, merged.graphicsQuality);

  return merged;
}
