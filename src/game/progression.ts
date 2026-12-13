import {
  BIRD_SKINS,
  GamePhysics,
  getBirdSkin,
  getMapById,
  clamp,
  type BirdSkinId,
} from './config';
import type {
  AchievementDef,
  AchievementStats,
  CoinExchangeResult,
  PillarDiamondMilestoneResult,
} from './types';

export const CoinProgression = {
  pillarsPerMilestoneDiamond: 200,
  milestoneDiamondReward: 1,
  coinExchangeCost: 100,
  coinExchangeRewardDiamonds: 1,
  maxBirdUpgradeLevel: 5,

  nextPillarMilestoneTarget(claimedMilestones: number): number {
    const safeClaimed = Math.max(0, Math.floor(claimedMilestones));
    return (safeClaimed + 1) * CoinProgression.pillarsPerMilestoneDiamond;
  },

  claimPillarDiamondMilestones(
    totalPillars: number,
    claimedMilestones: number
  ): PillarDiamondMilestoneResult {
    const safeTotal = Math.max(0, Math.floor(totalPillars));
    const safeClaimed = Math.max(0, Math.floor(claimedMilestones));
    const earnedMilestones = Math.floor(
      safeTotal / CoinProgression.pillarsPerMilestoneDiamond
    );
    if (earnedMilestones <= safeClaimed) {
      return {
        diamondsAwarded: 0,
        newClaimedMilestones: safeClaimed,
        latestMilestonePillars: 0,
      };
    }
    const newlyClaimedCount = earnedMilestones - safeClaimed;
    const diamondsAwarded =
      newlyClaimedCount * CoinProgression.milestoneDiamondReward;
    return {
      diamondsAwarded,
      newClaimedMilestones: earnedMilestones,
      latestMilestonePillars:
        earnedMilestones * CoinProgression.pillarsPerMilestoneDiamond,
    };
  },

  exchangeCoinsForDiamond(
    goldenCoins: number,
    diamonds: number
  ): CoinExchangeResult {
    const safeCoins = Math.max(0, Math.floor(goldenCoins));
    const safeDiamonds = Math.max(0, Math.floor(diamonds));
    if (safeCoins < CoinProgression.coinExchangeCost) {
      const missing = CoinProgression.coinExchangeCost - safeCoins;
      return {
        ok: false,
        goldenCoins: safeCoins,
        diamonds: safeDiamonds,
        coinsSpent: 0,
        diamondsAdded: 0,
        errorMessage: `You Need ${missing} More Gold Coins To Exchange For 1 Diamond. Collect Coins Along Flight Paths To Reach 100!`,
      };
    }
    return {
      ok: true,
      goldenCoins: safeCoins - CoinProgression.coinExchangeCost,
      diamonds: safeDiamonds + CoinProgression.coinExchangeRewardDiamonds,
      coinsSpent: CoinProgression.coinExchangeCost,
      diamondsAdded: CoinProgression.coinExchangeRewardDiamonds,
    };
  },

  pillarsRequiredToReachLevel(level: number): number {
    const safeLv = Math.max(1, Math.floor(level));
    if (safeLv <= 1) return 0;
    const steps = safeLv - 1;
    // Level 1 -> 2: 8, Level 2 -> 3: 13, Level 3 -> 4: 18... (5*k + 3)
    return Math.floor(((steps * (2 * 8 + (steps - 1) * 5)) / 2));
  },

  levelFromTotalPillars(totalPillars: number): number {
    const safePillars = Math.max(0, Math.floor(totalPillars));
    let lv = 1;
    while (
      lv < 200 &&
      safePillars >= CoinProgression.pillarsRequiredToReachLevel(lv + 1)
    ) {
      lv++;
    }
    return lv;
  },

  pillarsIntoCurrentLevel(totalPillars: number): number {
    const lv = CoinProgression.levelFromTotalPillars(totalPillars);
    const start = CoinProgression.pillarsRequiredToReachLevel(lv);
    return Math.max(0, totalPillars - start);
  },

  pillarsSpanForCurrentLevel(totalPillars: number): number {
    const lv = CoinProgression.levelFromTotalPillars(totalPillars);
    const start = CoinProgression.pillarsRequiredToReachLevel(lv);
    const next = CoinProgression.pillarsRequiredToReachLevel(lv + 1);
    return Math.max(1, next - start);
  },

  pillarsRemainingToNextLevel(totalPillars: number): number {
    const span = CoinProgression.pillarsSpanForCurrentLevel(totalPillars);
    const into = CoinProgression.pillarsIntoCurrentLevel(totalPillars);
    return Math.max(0, span - into);
  },

  progressInCurrentLevel(totalPillars: number): number {
    const span = CoinProgression.pillarsSpanForCurrentLevel(totalPillars);
    const into = CoinProgression.pillarsIntoCurrentLevel(totalPillars);
    return clamp(into / span, 0, 1);
  },

  rankTitleForLevel(level: number): string {
    const lv = Math.max(1, Math.floor(level));
    if (lv < 3) return 'Rookie Glider';
    if (lv < 6) return 'Sky Cadet';
    if (lv < 10) return 'Wind Ace';
    if (lv < 15) return 'Storm Voyager';
    if (lv < 22) return 'Starlight Captain';
    if (lv < 32) return 'Cosmic Marshal';
    return 'Celestial Legend';
  },

  speedBonusForLevel(level: number): number {
    const lv = Math.max(1, Math.floor(level));
    return Math.min(0.32, (lv - 1) * 0.015);
  },

  birdUpgradeLevelFor(
    birdKey: string,
    upgrades: Record<string, number> | undefined
  ): number {
    if (!upgrades) return 0;
    return clamp(Math.floor(upgrades[birdKey] ?? 0), 0, 5);
  },

  birdUpgradeCostDiamonds(currentUpgradeLevel: number): number {
    const lv = clamp(Math.floor(currentUpgradeLevel), 0, 4);
    return [35, 75, 140, 240, 390][lv];
  },

  isBirdUnlocked(birdId: BirdSkinId, purchasedIds: string[]): boolean {
    const bird = getBirdSkin(birdId);
    if (bird.diamondPrice === 0) return true;
    return purchasedIds.includes(bird.id);
  },

  isPremiumSkinUnlocked(skinId: string, purchasedIds: string[]): boolean {
    return purchasedIds.includes(skinId);
  },

  isMapUnlocked(mapId: string, unlockedMaps: string[]): boolean {
    const map = getMapById(mapId);
    if (map.diamondPrice === 0) return true;
    return unlockedMaps.includes(map.id);
  },

  pillarsPerDiamondForLevel(level: number): number {
    const lv = Math.max(1, Math.floor(level));
    if (lv <= 2) return 5;
    if (lv <= 5) return 6;
    if (lv <= 9) return 7;
    return 8;
  },

  diamondDropChanceForLevel(level: number): number {
    const lv = Math.max(1, Math.floor(level));
    return clamp(0.45 + (lv - 1) * 0.04, 0.45, 0.85);
  },

  diamondJackpotChanceForLevel(level: number): number {
    const lv = Math.max(1, Math.floor(level));
    return clamp(0.1 + (lv - 1) * 0.03, 0.1, 0.35);
  },

  diamondVerticalOffsetForLevel(level: number, spawnIdx: number): number {
    const lv = Math.max(1, Math.floor(level));
    const amp = Math.min(44, 18 + lv * 3);
    return spawnIdx % 2 === 0 ? -amp : amp;
  },

  diamondBobAmplitudeForLevel(level: number): number {
    return Math.min(14, 7 + Math.max(0, level - 1) * 0.7);
  },

  diamondBobSpeedForLevel(level: number): number {
    return Math.min(4.6, 2.8 + Math.max(0, level - 1) * 0.15);
  },

  diamondCollectRadiusForLevel(level: number): number {
    return clamp(22 - Math.max(0, level - 1) * 0.3, 17, 22);
  },

  coinBobAmplitudeForLevel(level: number): number {
    return Math.min(12, 5.5 + Math.max(0, level - 1) * 0.5);
  },

  coinBobSpeedForLevel(level: number): number {
    return Math.min(3.8, 2.4 + Math.max(0, level - 1) * 0.12);
  },

  coinCollectRadiusForLevel(level: number): number {
    return clamp(23 - Math.max(0, level - 1) * 0.2, 18, 23);
  },
};

export const ACHIEVEMENTS: AchievementDef[] = [
  {
    id: 'pillars_25',
    title: 'Sky Explorer',
    description: 'Clear 25 Total Sky Pillars',
    diamondReward: 10,
  },
  {
    id: 'pillars_100',
    title: 'Century Flyer',
    description: 'Clear 100 Total Sky Pillars',
    diamondReward: 25,
  },
  {
    id: 'pillars_250',
    title: 'Horizon Master',
    description: 'Clear 250 Total Sky Pillars',
    diamondReward: 60,
  },
  {
    id: 'score_25',
    title: 'Sharp Pilot',
    description: 'Reach A Single-Run Score Of 25',
    diamondReward: 15,
  },
  {
    id: 'score_60',
    title: 'Arcade Legend',
    description: 'Reach A Single-Run Score Of 60',
    diamondReward: 40,
  },
  {
    id: 'coins_45',
    title: 'Gold Challenger',
    description: 'Hold 45 Golden Coins To Unlock Gold Rank',
    diamondReward: 20,
  },
  {
    id: 'coins_185',
    title: 'Diamond Contender',
    description: 'Hold 185 Golden Coins To Unlock Diamond Rank',
    diamondReward: 50,
  },
  {
    id: 'coins_450',
    title: 'Grandmaster Wings',
    description: 'Hold 450 Golden Coins To Reach Grandmaster',
    diamondReward: 120,
  },
  {
    id: 'birds_3',
    title: 'Wing Collector',
    description: 'Unlock 3 Different Bird Flyers',
    diamondReward: 20,
  },
  {
    id: 'maps_5',
    title: 'World Traveler',
    description: 'Unlock 5 Sky Stage Worlds',
    diamondReward: 35,
  },
];

export function evaluateNewAchievements(
  stats: AchievementStats,
  unlockedIds: string[]
): AchievementDef[] {
  const earned = new Set(unlockedIds);
  const newly: AchievementDef[] = [];
  for (const ach of ACHIEVEMENTS) {
    if (earned.has(ach.id)) continue;
    let met = false;
    switch (ach.id) {
      case 'pillars_25':
        met = stats.totalPillars >= 25;
        break;
      case 'pillars_100':
        met = stats.totalPillars >= 100;
        break;
      case 'pillars_250':
        met = stats.totalPillars >= 250;
        break;
      case 'score_25':
        met = stats.bestScore >= 25;
        break;
      case 'score_60':
        met = stats.bestScore >= 60;
        break;
      case 'coins_45':
        met = stats.goldenCoins >= 45;
        break;
      case 'coins_185':
        met = stats.goldenCoins >= 185;
        break;
      case 'coins_450':
        met = stats.goldenCoins >= 450;
        break;
      case 'birds_3':
        met = stats.unlockedBirdsCount >= 3;
        break;
      case 'maps_5':
        met = stats.unlockedMapsCount >= 5;
        break;
    }
    if (met) newly.push(ach);
  }
  return newly;
}

export function getUnlockedBirdsCount(purchasedBirds: string[]): number {
  let count = 0;
  for (const b of BIRD_SKINS) {
    if (CoinProgression.isBirdUnlocked(b.id, purchasedBirds)) {
      count++;
    }
  }
  return count;
}

export function computePipeGapCenter(
  baseGapCenterY: number,
  hoverAmplitude: number,
  hoverSpeed: number,
  phase: number,
  elapsedTime: number
): number {
  if (hoverAmplitude <= 0) return baseGapCenterY;
  return (
    baseGapCenterY + Math.sin(elapsedTime * hoverSpeed + phase) * hoverAmplitude
  );
}

export function computeCurrentGapHeight(
  gapHeight: number,
  gapPulseAmplitude: number,
  gapPulseSpeed: number,
  phase: number,
  elapsedTime: number
): number {
  if (gapPulseAmplitude <= 0) return gapHeight;
  return (
    gapHeight +
    Math.sin(elapsedTime * gapPulseSpeed + phase * 1.3) * gapPulseAmplitude
  );
}

export function getTopPipeBottom(
  gapCenterY: number,
  currentGapHeight: number
): number {
  return gapCenterY - currentGapHeight / 2;
}

export function getBottomPipeTop(
  gapCenterY: number,
  currentGapHeight: number
): number {
  return gapCenterY + currentGapHeight / 2;
}

export const SKY_DRONE_HIT_RADIUS = 24;

export function circleIntersectsRect(
  cx: number,
  cy: number,
  r: number,
  rx: number,
  ry: number,
  rw: number,
  rh: number
): boolean {
  const closestX = clamp(cx, rx, rx + rw);
  const closestY = clamp(cy, ry, ry + rh);
  const dx = cx - closestX;
  const dy = cy - closestY;
  return dx * dx + dy * dy < r * r;
}

export function pipeVerticalBounds(
  gapCenterY: number,
  gapHeight: number,
  groundTop: number
): { topBottom: number; bottomTop: number } {
  const half = Math.max(46, gapHeight / 2);
  return {
    topBottom: clamp(gapCenterY - half, 0, groundTop),
    bottomTop: clamp(gapCenterY + half, 0, groundTop),
  };
}

export function getCoinMinHorizGap(speed: number): number {
  return clamp(speed * 0.4, 88, 128);
}

export function clampSafeCoinY(
  rawY: number,
  gapCenterY: number,
  gapHeight: number,
  groundTop: number,
  bobAmplitude: number
): number {
  const topLim = Math.max(76, gapCenterY - gapHeight / 2 + 26 + bobAmplitude);
  const botLim = Math.min(
    groundTop - 42 - bobAmplitude,
    gapCenterY + gapHeight / 2 - 26 - bobAmplitude
  );
  if (topLim <= botLim) {
    return clamp(rawY, topLim, botLim);
  }
  return clamp(gapCenterY, 76, groundTop - 42);
}

export function hasSafeCollectibleClearance(
  x: number,
  y: number,
  existingCoins: Array<{ x: number; baseY: number; collected: boolean }>,
  existingDiamonds: Array<{ x: number; baseY: number; collected: boolean }>,
  minHorizGap: number,
  minVertGap = 44,
  minEuclid = 76
): boolean {
  const all = [...existingCoins, ...existingDiamonds];
  for (const item of all) {
    if (item.collected) continue;
    const dx = Math.abs(x - item.x);
    const dy = Math.abs(y - item.baseY);
    if (dx < minHorizGap && dy < minVertGap) return false;
    if (dx * dx + dy * dy < minEuclid * minEuclid) return false;
  }
  return true;
}

export { GamePhysics };
