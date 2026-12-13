import type {
  DifficultyLevel,
  GameMode,
  GraphicsQuality,
  ObstacleKind,
  RankBadge,
} from './config';

export type GamePhase = 'ready' | 'playing' | 'paused' | 'dying' | 'gameOver';

export type MilestoneBannerKind = 'levelUp' | 'rankUp' | 'pillarDiamond';

export interface MilestoneBannerEvent {
  kind: MilestoneBannerKind;
  duration: number;
  level?: number;
  prevLevel?: number;
  rankBadge?: RankBadge;
  prevRankBadge?: RankBadge;
  diamondsAwarded?: number;
  milestonePillars?: number;
  dedupeKey: string;
}

export interface PillarDiamondMilestoneResult {
  diamondsAwarded: number;
  newClaimedMilestones: number;
  latestMilestonePillars: number;
}

export interface CoinExchangeResult {
  ok: boolean;
  goldenCoins: number;
  diamonds: number;
  coinsSpent: number;
  diamondsAdded: number;
  errorMessage?: string;
}

export interface PipePair {
  x: number;
  baseGapCenterY: number;
  gapHeight: number;
  kind: ObstacleKind;
  hoverAmplitude: number;
  hoverSpeed: number;
  phase: number;
  gapPulseAmplitude: number;
  gapPulseSpeed: number;
  passed: boolean;
}

export interface CoinPickup {
  x: number;
  baseY: number;
  phase: number;
  bobAmplitude: number;
  bobSpeed: number;
  collectRadius: number;
  value: number;
  collected: boolean;
}

export interface DiamondPickup {
  x: number;
  baseY: number;
  phase: number;
  bobAmplitude: number;
  bobSpeed: number;
  collectRadius: number;
  value: number;
  collected: boolean;
}

export interface SkyCloud {
  x: number;
  y: number;
  scale: number;
  speedFactor: number;
}

export type ParticleKind = 'spark' | 'feather' | 'trail';

export interface FlapParticle {
  x: number;
  y: number;
  vx: number;
  vy: number;
  size: number;
  life: number;
  maxLife: number;
  color: string;
  kind: ParticleKind;
  gravity: number;
  drag: number;
  rotation: number;
  spin: number;
}

export interface FloatingFeedback {
  x: number;
  y: number;
  text: string;
  color: string;
  life: number;
  maxLife: number;
}

export interface AchievementDef {
  id: string;
  title: string;
  description: string;
  diamondReward: number;
}

export interface AchievementStats {
  totalPillars: number;
  bestScore: number;
  goldenCoins: number;
  unlockedBirdsCount: number;
  unlockedMapsCount: number;
}

export interface PlayerProgressSnapshot {
  version: number;
  updatedAt: string;
  playerName: string;
  currentLevel: number;
  highestLevel: number;
  bestScore: number;
  bestDistance: number;
  totalDistance: number;
  totalPillars: number;
  claimedPillarMilestones: number;
  totalDiamondsCollected: number;
  diamonds: number;
  goldenCoins: number;
  totalLifelinesUsed: number;
  lifelinesToReachLevel: number;
  unlockedMaps: string[];
  purchasedBirds: string[];
  birdUpgrades: Record<string, number>;
  selectedMap: string;
  selectedBird: string;
  selectedPremiumBird: string | null;
  unlockedAchievements: string[];
  difficulty: DifficultyLevel;
  mode: GameMode;
  muted: boolean;
  sfxEnabled: boolean;
  bgmEnabled: boolean;
  graphicsQuality: GraphicsQuality;
}
