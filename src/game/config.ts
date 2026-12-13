export function clamp(val: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, val));
}

export function hexToRgb(hex: string): { r: number; g: number; b: number } {
  const clean = hex.replace('#', '');
  const full =
    clean.length === 3
      ? clean
          .split('')
          .map((c) => c + c)
          .join('')
      : clean;
  const num = parseInt(full, 16);
  return {
    r: (num >> 16) & 255,
    g: (num >> 8) & 255,
    b: num & 255,
  };
}

export function withAlpha(hex: string, alpha: number): string {
  const { r, g, b } = hexToRgb(hex);
  return `rgba(${r}, ${g}, ${b}, ${clamp(alpha, 0, 1).toFixed(3)})`;
}

export function lerpColor(hexA: string, hexB: string, t: number): string {
  const k = clamp(t, 0, 1);
  const a = hexToRgb(hexA);
  const b = hexToRgb(hexB);
  const r = Math.round(a.r + (b.r - a.r) * k);
  const g = Math.round(a.g + (b.g - a.g) * k);
  const bl = Math.round(a.b + (b.b - a.b) * k);
  return `#${((1 << 24) + (r << 16) + (g << 8) + bl).toString(16).slice(1)}`;
}

export function shiftHslColor(
  hex: string,
  hueDelta: number,
  satDelta = 0,
  lightDelta = 0,
  minSat = 0
): string {
  const { r, g, b } = hexToRgb(hex);
  const rn = r / 255;
  const gn = g / 255;
  const bn = b / 255;
  const maxC = Math.max(rn, gn, bn);
  const minC = Math.min(rn, gn, bn);
  const l = (maxC + minC) * 0.5;
  let h = 0;
  let s = 0;

  if (maxC !== minC) {
    const d = maxC - minC;
    s = l > 0.5 ? d / (2 - maxC - minC) : d / (maxC + minC);
    if (maxC === rn) {
      h = (gn - bn) / d + (gn < bn ? 6 : 0);
    } else if (maxC === gn) {
      h = (bn - rn) / d + 2;
    } else {
      h = (rn - gn) / d + 4;
    }
    h *= 60;
  }

  const nh = (((h + hueDelta) % 360) + 360) % 360;
  const ns = clamp(s + satDelta, minSat, 0.96);
  const nl = clamp(l + lightDelta, 0.05, 0.95);

  const toHex = (v: number) =>
    clamp(Math.round(v * 255), 0, 255)
      .toString(16)
      .padStart(2, '0');

  if (ns <= 0.0001) {
    const gray = toHex(nl);
    return `#${gray}${gray}${gray}`;
  }

  const hn = nh / 360;
  const q = nl < 0.5 ? nl * (1 + ns) : nl + ns - nl * ns;
  const p = 2 * nl - q;

  const hue2rgb = (t: number) => {
    let tn = t;
    if (tn < 0) tn += 1;
    if (tn > 1) tn -= 1;
    if (tn < 1 / 6) return p + (q - p) * 6 * tn;
    if (tn < 0.5) return q;
    if (tn < 2 / 3) return p + (q - p) * (2 / 3 - tn) * 6;
    return p;
  };

  return `#${toHex(hue2rgb(hn + 1 / 3))}${toHex(hue2rgb(hn))}${toHex(
    hue2rgb(hn - 1 / 3)
  )}`;
}

// ============================================================================
// ENUMS & DIFFICULTY / GRAPHICS / MODE
// ============================================================================

export type DifficultyLevel = 'easy' | 'normal' | 'hard';

export const DIFFICULTY_VALUES: DifficultyLevel[] = ['easy', 'normal', 'hard'];

export const DIFFICULTY_CONFIG: Record<
  DifficultyLevel,
  {
    id: DifficultyLevel;
    label: string;
    speedDelta: number;
    gapDelta: number;
    accentColor: string;
  }
> = {
  easy: {
    id: 'easy',
    label: 'Easy',
    speedDelta: -30,
    gapDelta: 24,
    accentColor: '#10B981',
  },
  normal: {
    id: 'normal',
    label: 'Normal',
    speedDelta: 0,
    gapDelta: 0,
    accentColor: '#0EA5E9',
  },
  hard: {
    id: 'hard',
    label: 'Hard',
    speedDelta: 38,
    gapDelta: -22,
    accentColor: '#E53E3E',
  },
};

export type GraphicsQuality = 'low' | 'medium' | 'high';

export const GRAPHICS_QUALITY_VALUES: GraphicsQuality[] = [
  'low',
  'medium',
  'high',
];

export const GRAPHICS_QUALITY_CONFIG: Record<
  GraphicsQuality,
  {
    id: GraphicsQuality;
    label: string;
    hint: string;
    particleScale: number;
  }
> = {
  low: {
    id: 'low',
    label: 'Low',
    hint: 'Battery Saver & Max FPS',
    particleScale: 0.35,
  },
  medium: {
    id: 'medium',
    label: 'Medium',
    hint: 'Balanced Particles & Glow',
    particleScale: 0.68,
  },
  high: {
    id: 'high',
    label: 'High',
    hint: 'Full 3D Bloom & Rays',
    particleScale: 1.0,
  },
};

export type GameMode = 'classic' | 'speedUp';

export const GAME_MODE_VALUES: GameMode[] = ['classic', 'speedUp'];

export const GAME_MODE_CONFIG: Record<
  GameMode,
  {
    id: GameMode;
    label: string;
    subtitle: string;
    pipeSpeed: number;
    pipeGap: number;
    pipeSpacing: number;
    coinsEnabled: boolean;
    accelerates: boolean;
  }
> = {
  classic: {
    id: 'classic',
    label: 'Classic',
    subtitle: 'Balanced 3D Sky Pillars With Well-Spaced Golden Coins',
    pipeSpeed: 220,
    pipeGap: 152,
    pipeSpacing: 260,
    coinsEnabled: true,
    accelerates: false,
  },
  speedUp: {
    id: 'speedUp',
    label: 'Speed Up',
    subtitle: 'Speed Ramps Up Every Point + Dynamic Golden Coin Arcs',
    pipeSpeed: 212,
    pipeGap: 152,
    pipeSpacing: 264,
    coinsEnabled: true,
    accelerates: true,
  },
};

// ============================================================================
// 7-TIER RANK LADDER
// ============================================================================

export type RankCategory =
  | 'bronze'
  | 'silver'
  | 'gold'
  | 'platinum'
  | 'diamond'
  | 'heroic'
  | 'grandmaster';

export const RANK_CATEGORY_META: Record<
  RankCategory,
  {
    title: string;
    primaryColor: string;
    darkColor: string;
    highlightColor: string;
    badgeBgColor: string;
  }
> = {
  bronze: {
    title: 'Bronze',
    primaryColor: '#CD7F32',
    darkColor: '#78350F',
    highlightColor: '#FDE68A',
    badgeBgColor: '#FFFBEB',
  },
  silver: {
    title: 'Silver',
    primaryColor: '#94A3B8',
    darkColor: '#334155',
    highlightColor: '#F8FAFC',
    badgeBgColor: '#F8FAFC',
  },
  gold: {
    title: 'Gold',
    primaryColor: '#F59E0B',
    darkColor: '#92400E',
    highlightColor: '#FEF08A',
    badgeBgColor: '#FEF3C7',
  },
  platinum: {
    title: 'Platinum',
    primaryColor: '#CBD5E1',
    darkColor: '#334155',
    highlightColor: '#FFFFFF',
    badgeBgColor: '#F8FAFC',
  },
  diamond: {
    title: 'Diamond',
    primaryColor: '#38BDF8',
    darkColor: '#0369A1',
    highlightColor: '#E0F2FE',
    badgeBgColor: '#F0F9FF',
  },
  heroic: {
    title: 'Heroic',
    primaryColor: '#E11D48',
    darkColor: '#881337',
    highlightColor: '#FDE047',
    badgeBgColor: '#FFF1F2',
  },
  grandmaster: {
    title: 'Grandmaster',
    primaryColor: '#EA580C',
    darkColor: '#7F1D1D',
    highlightColor: '#FEF08A',
    badgeBgColor: '#FFF7ED',
  },
};

export interface RankBadge {
  index: number;
  id: RankCategory;
  category: RankCategory;
  label: string;
  shortLabel: string;
  requiredGoldenCoins: number;
  speedScale: number;
  gapDelta: number;
  motionScale: number;
  hazardChance: number;
  difficultySummary: string;
}

function makeRank(
  index: number,
  id: RankCategory,
  label: string,
  shortLabel: string,
  requiredGoldenCoins: number,
  speedScale: number,
  gapDelta: number,
  motionScale: number,
  hazardChance: number
): RankBadge {
  let difficultySummary = 'Base Speed · Standard Gap';
  if (index > 0) {
    const spd = `${speedScale.toFixed(2)}x Spd`;
    const gap = `${Math.round(gapDelta)}px Gap`;
    const hazPct = Math.round(hazardChance * 100);
    difficultySummary =
      hazPct > 0 ? `${spd} · ${gap} · +${hazPct}% Hazards` : `${spd} · ${gap}`;
  }
  return {
    index,
    id,
    category: id,
    label,
    shortLabel,
    requiredGoldenCoins,
    speedScale,
    gapDelta,
    motionScale,
    hazardChance,
    difficultySummary,
  };
}

export const RANK_BADGES: RankBadge[] = [
  makeRank(0, 'bronze', 'Bronze', 'BRZ', 0, 1.0, 0, 1.0, 0),
  makeRank(1, 'silver', 'Silver', 'SLV', 15, 1.04, -6, 1.08, 0.08),
  makeRank(2, 'gold', 'Gold', 'GLD', 45, 1.09, -12, 1.16, 0.18),
  makeRank(3, 'platinum', 'Platinum', 'PLT', 100, 1.15, -18, 1.24, 0.3),
  makeRank(4, 'diamond', 'Diamond', 'DIA', 185, 1.22, -25, 1.32, 0.42),
  makeRank(5, 'heroic', 'Heroic', 'HERO', 300, 1.3, -32, 1.42, 0.55),
  makeRank(6, 'grandmaster', 'Grandmaster', 'GM', 450, 1.38, -40, 1.52, 0.68),
];

export const RankHelper = {
  fromGoldenCoins(goldenCoins: number): RankBadge {
    const gc = Math.max(0, goldenCoins);
    for (let i = RANK_BADGES.length - 1; i >= 0; i--) {
      if (gc >= RANK_BADGES[i].requiredGoldenCoins) return RANK_BADGES[i];
    }
    return RANK_BADGES[0];
  },
  nextAfter(current: RankBadge): RankBadge | null {
    if (current.index + 1 >= RANK_BADGES.length) return null;
    return RANK_BADGES[current.index + 1];
  },
  progressInRank(goldenCoins: number): number {
    const cur = this.fromGoldenCoins(goldenCoins);
    const nxt = this.nextAfter(cur);
    if (!nxt) return 1.0;
    const span = Math.max(1, nxt.requiredGoldenCoins - cur.requiredGoldenCoins);
    return clamp((goldenCoins - cur.requiredGoldenCoins) / span, 0, 1);
  },
  promotedBetween(prevCoins: number, newCoins: number): RankBadge | null {
    const prev = this.fromGoldenCoins(prevCoins);
    const next = this.fromGoldenCoins(newCoins);
    return next.index > prev.index ? next : null;
  },
};

// ============================================================================
// BIRDS & SKINS
// ============================================================================

export type BirdHeadgear =
  | 'fedora'
  | 'goggles'
  | 'flameCrest'
  | 'beanie'
  | 'cyberVisor'
  | 'cosmicHalo'
  | 'royalCrown'
  | 'phantomCowl'
  | 'seraphHalo'
  | 'prismTiara';

export type BirdRarity = 'common' | 'rare' | 'epic' | 'legendary';

export const BIRD_RARITY_VALUES: BirdRarity[] = [
  'common',
  'rare',
  'epic',
  'legendary',
];

export const BIRD_RARITY_META: Record<
  BirdRarity,
  { label: string; color: string; bgColor: string; borderColor: string }
> = {
  common: {
    label: 'Common',
    color: '#475569',
    bgColor: '#F1F5F9',
    borderColor: '#94A3B8',
  },
  rare: {
    label: 'Rare',
    color: '#0369A1',
    bgColor: '#E0F2FE',
    borderColor: '#38BDF8',
  },
  epic: {
    label: 'Epic',
    color: '#7E22CE',
    bgColor: '#F3E8FF',
    borderColor: '#C084FC',
  },
  legendary: {
    label: 'Legendary',
    color: '#B45309',
    bgColor: '#FEF3C7',
    borderColor: '#F59E0B',
  },
};

export type BirdSkinId =
  | 'skyCap'
  | 'solarAce'
  | 'emeraldJet'
  | 'auroraOwl'
  | 'emberPhoenix'
  | 'frostGlider'
  | 'duneSwift'
  | 'coralDiver'
  | 'neonCyber'
  | 'cosmicVoid';

export const BIOME_NAMES: string[] = [
  'Sunny Skylands',
  'Sunset Canyons',
  'Emerald Canopy',
  'Aurora Night',
  'Ember Peaks',
  'Glacier Tundra',
  'Golden Dunes',
  'Coral Abyss',
  'Neon Skyline',
  'Cosmic Void',
];

export interface BirdSkinDef {
  id: BirdSkinId;
  index: number;
  label: string;
  role: string;
  rarity: BirdRarity;
  capabilitySummary: string;
  homeBiomeIndex: number;
  homeBiomeName: string;
  diamondPrice: number;
  gravityScale: number;
  flapScale: number;
  speedScale: number;
  hitRadiusScale: number;
  coinMagnetScale: number;
  pitchScale: number;
  headgear: BirdHeadgear;
  primaryLight: string;
  primaryMid: string;
  primaryDark: string;
  hatCrown: string;
  hatShade: string;
  accentGlow: string;
}

export const BIRD_SKINS: BirdSkinDef[] = [
  {
    id: 'skyCap',
    index: 0,
    label: 'Sky Cap',
    role: 'Balanced All-Rounder',
    rarity: 'common',
    capabilitySummary: 'Steady Lift & Crisp Control Across Calm Valley Winds',
    homeBiomeIndex: 0,
    homeBiomeName: BIOME_NAMES[0],
    diamondPrice: 0,
    gravityScale: 1.0,
    flapScale: 1.0,
    speedScale: 1.0,
    hitRadiusScale: 1.0,
    coinMagnetScale: 1.0,
    pitchScale: 1.0,
    headgear: 'fedora',
    primaryLight: '#A8ECFF',
    primaryMid: '#42C2FA',
    primaryDark: '#177BB8',
    hatCrown: '#A8703C',
    hatShade: '#6B411C',
    accentGlow: '#56C8FA',
  },
  {
    id: 'solarAce',
    index: 1,
    label: 'Solar Ace',
    role: 'Canyon Thermal Glider',
    rarity: 'common',
    capabilitySummary: 'Low-Gravity Glide & +8% Lift To Master Deep Canyons',
    homeBiomeIndex: 1,
    homeBiomeName: BIOME_NAMES[1],
    diamondPrice: 40,
    gravityScale: 0.88,
    flapScale: 1.08,
    speedScale: 1.0,
    hitRadiusScale: 0.96,
    coinMagnetScale: 1.1,
    pitchScale: 0.9,
    headgear: 'fedora',
    primaryLight: '#FFF099',
    primaryMid: '#F59E0B',
    primaryDark: '#B45309',
    hatCrown: '#334155',
    hatShade: '#1E293B',
    accentGlow: '#FBBF24',
  },
  {
    id: 'emeraldJet',
    index: 2,
    label: 'Emerald Jet',
    role: 'Canopy Turbo Dart',
    rarity: 'common',
    capabilitySummary: '+12% Cruise Speed & 10% Slimmer Frame For Tight Gates',
    homeBiomeIndex: 2,
    homeBiomeName: BIOME_NAMES[2],
    diamondPrice: 75,
    gravityScale: 1.05,
    flapScale: 1.04,
    speedScale: 1.12,
    hitRadiusScale: 0.9,
    coinMagnetScale: 1.05,
    pitchScale: 1.12,
    headgear: 'fedora',
    primaryLight: '#A7F3D0',
    primaryMid: '#10B981',
    primaryDark: '#047857',
    hatCrown: '#B91C1C',
    hatShade: '#7F1D1D',
    accentGlow: '#34D399',
  },
  {
    id: 'auroraOwl',
    index: 3,
    label: 'Aurora Owl',
    role: 'Polar Coin Seeker',
    rarity: 'rare',
    capabilitySummary: '1.55x Wide Coin Magnet & 0.92x Smooth Polar Glide',
    homeBiomeIndex: 3,
    homeBiomeName: BIOME_NAMES[3],
    diamondPrice: 140,
    gravityScale: 0.92,
    flapScale: 1.02,
    speedScale: 1.0,
    hitRadiusScale: 0.95,
    coinMagnetScale: 1.55,
    pitchScale: 0.95,
    headgear: 'goggles',
    primaryLight: '#C7D2FE',
    primaryMid: '#6366F1',
    primaryDark: '#312E81',
    hatCrown: '#14B8A6',
    hatShade: '#0F766E',
    accentGlow: '#2DD4BF',
  },
  {
    id: 'emberPhoenix',
    index: 4,
    label: 'Ember Phoenix',
    role: 'Solar Firebird',
    rarity: 'rare',
    capabilitySummary: '+6% Flap Lift, +4% Speed & 0.96x Agile Blaze Frame',
    homeBiomeIndex: 4,
    homeBiomeName: BIOME_NAMES[4],
    diamondPrice: 220,
    gravityScale: 1.02,
    flapScale: 1.06,
    speedScale: 1.04,
    hitRadiusScale: 0.96,
    coinMagnetScale: 1.15,
    pitchScale: 0.86,
    headgear: 'flameCrest',
    primaryLight: '#FED7AA',
    primaryMid: '#EF4444',
    primaryDark: '#991B1B',
    hatCrown: '#F59E0B',
    hatShade: '#B45309',
    accentGlow: '#FB923C',
  },
  {
    id: 'frostGlider',
    index: 5,
    label: 'Frost Penguin',
    role: 'Arctic Wind Stabilizer',
    rarity: 'rare',
    capabilitySummary: 'Heavy Wind-Cutting Stability, +8% Lift & 1.20x Magnet',
    homeBiomeIndex: 5,
    homeBiomeName: BIOME_NAMES[5],
    diamondPrice: 310,
    gravityScale: 1.06,
    flapScale: 1.08,
    speedScale: 0.98,
    hitRadiusScale: 0.94,
    coinMagnetScale: 1.2,
    pitchScale: 0.92,
    headgear: 'beanie',
    primaryLight: '#F0F9FF',
    primaryMid: '#38BDF8',
    primaryDark: '#0369A1',
    hatCrown: '#EC4899',
    hatShade: '#9D174D',
    accentGlow: '#BAE6FD',
  },
  {
    id: 'duneSwift',
    index: 6,
    label: 'Dune Swift',
    role: 'Desert Micro-Sprinter',
    rarity: 'epic',
    capabilitySummary: 'Smallest Hitbox (0.84x) & Crisp Micro-Tap Agility',
    homeBiomeIndex: 6,
    homeBiomeName: BIOME_NAMES[6],
    diamondPrice: 460,
    gravityScale: 0.94,
    flapScale: 0.95,
    speedScale: 1.08,
    hitRadiusScale: 0.84,
    coinMagnetScale: 1.2,
    pitchScale: 1.18,
    headgear: 'goggles',
    primaryLight: '#FEF3C7',
    primaryMid: '#D97706',
    primaryDark: '#78350F',
    hatCrown: '#06B6D4',
    hatShade: '#0E7490',
    accentGlow: '#FDE68A',
  },
  {
    id: 'coralDiver',
    index: 7,
    label: 'Coral Pelagic',
    role: 'Abyssal Buoyant Flyer',
    rarity: 'epic',
    capabilitySummary: '0.80x Ultra-Buoyant Float, 1.35x Magnet & 0.90x Hull',
    homeBiomeIndex: 7,
    homeBiomeName: BIOME_NAMES[7],
    diamondPrice: 620,
    gravityScale: 0.8,
    flapScale: 0.96,
    speedScale: 0.98,
    hitRadiusScale: 0.9,
    coinMagnetScale: 1.35,
    pitchScale: 1.04,
    headgear: 'goggles',
    primaryLight: '#CCFBF1',
    primaryMid: '#14B8A6',
    primaryDark: '#0F766E',
    hatCrown: '#F43F5E',
    hatShade: '#9F1239',
    accentGlow: '#5EEAD4',
  },
  {
    id: 'neonCyber',
    index: 8,
    label: 'Neon Cyber',
    role: 'Coin Overdrive Drone',
    rarity: 'legendary',
    capabilitySummary: '+10% Overdrive Speed, 1.35x Magnet & 0.88x Precision Hull',
    homeBiomeIndex: 8,
    homeBiomeName: BIOME_NAMES[8],
    diamondPrice: 980,
    gravityScale: 0.96,
    flapScale: 1.02,
    speedScale: 1.1,
    hitRadiusScale: 0.88,
    coinMagnetScale: 1.35,
    pitchScale: 1.22,
    headgear: 'cyberVisor',
    primaryLight: '#F5D0FE',
    primaryMid: '#D946EF',
    primaryDark: '#701A75',
    hatCrown: '#22D3EE',
    hatShade: '#0E7490',
    accentGlow: '#22D3EE',
  },
  {
    id: 'cosmicVoid',
    index: 9,
    label: 'Cosmic Void',
    role: 'Apex Starlight Champion',
    rarity: 'legendary',
    capabilitySummary: 'Apex Stats: 0.86x Glide, 0.86x Hitbox & 1.50x Coin Magnet',
    homeBiomeIndex: 9,
    homeBiomeName: BIOME_NAMES[9],
    diamondPrice: 1350,
    gravityScale: 0.86,
    flapScale: 1.04,
    speedScale: 1.08,
    hitRadiusScale: 0.86,
    coinMagnetScale: 1.5,
    pitchScale: 1.08,
    headgear: 'cosmicHalo',
    primaryLight: '#E9D5FF',
    primaryMid: '#8B5CF6',
    primaryDark: '#3B0764',
    hatCrown: '#FDE047',
    hatShade: '#CA8A04',
    accentGlow: '#C084FC',
  },
];

export function getBirdSkin(id: string | null | undefined): BirdSkinDef {
  return BIRD_SKINS.find((b) => b.id === id) ?? BIRD_SKINS[0];
}

export type PremiumBirdSkinId =
  | 'royalSovereign'
  | 'shadowPhantom'
  | 'heartSeraph'
  | 'prismaticApex';

export interface PremiumBirdSkinDef {
  id: PremiumBirdSkinId;
  index: number;
  label: string;
  role: string;
  capabilitySummary: string;
  modifierBadges: string[];
  rarity: BirdRarity;
  diamondPrice: number;
  gravityScale: number;
  flapScale: number;
  speedScale: number;
  hitRadiusScale: number;
  coinMagnetScale: number;
  pitchScale: number;
  headgear: BirdHeadgear;
  primaryLight: string;
  primaryMid: string;
  primaryDark: string;
  hatCrown: string;
  hatShade: string;
  accentGlow: string;
}

export const PREMIUM_BIRD_SKINS: PremiumBirdSkinDef[] = [
  {
    id: 'royalSovereign',
    index: 0,
    label: 'Royal Sovereign',
    role: 'Gilded Sky Guardian',
    capabilitySummary:
      '0.96x Smooth Glide, 1.25x Coin Magnet, -6% Hitbox & +4% Lift',
    modifierBadges: ['+4% Lift', '0.96x Glide', '1.25x Magnet', '-6% Hitbox'],
    rarity: 'epic',
    diamondPrice: 750,
    gravityScale: 0.96,
    flapScale: 1.04,
    speedScale: 1.0,
    hitRadiusScale: 0.94,
    coinMagnetScale: 1.25,
    pitchScale: 0.96,
    headgear: 'royalCrown',
    primaryLight: '#FEF08A',
    primaryMid: '#F59E0B',
    primaryDark: '#92400E',
    hatCrown: '#FDE047',
    hatShade: '#B45309',
    accentGlow: '#FBBF24',
  },
  {
    id: 'shadowPhantom',
    index: 1,
    label: 'Shadow Phantom',
    role: 'Stealth Precision Flyer',
    rarity: 'epic',
    capabilitySummary:
      '-14% Precision Hitbox (0.86x), +8% Speed & 1.25x Coin Magnet',
    modifierBadges: ['-14% Hitbox', '+8% Speed', '0.94x Glide', '1.25x Magnet'],
    diamondPrice: 880,
    gravityScale: 0.94,
    flapScale: 1.02,
    speedScale: 1.08,
    hitRadiusScale: 0.86,
    coinMagnetScale: 1.25,
    pitchScale: 1.14,
    headgear: 'phantomCowl',
    primaryLight: '#DDD6FE',
    primaryMid: '#6D28D9',
    primaryDark: '#1E1B4B',
    hatCrown: '#F43F5E',
    hatShade: '#0F172A',
    accentGlow: '#A855F7',
  },
  {
    id: 'heartSeraph',
    index: 2,
    label: 'Solar Seraph',
    role: 'Radiant Coin Harvester',
    capabilitySummary:
      '1.60x Coin Magnet, 0.90x Glide, +4% Lift & -10% Precision Hitbox',
    modifierBadges: ['1.60x Magnet', '0.90x Glide', '+4% Lift', '-10% Hitbox'],
    rarity: 'legendary',
    diamondPrice: 1550,
    gravityScale: 0.9,
    flapScale: 1.04,
    speedScale: 1.02,
    hitRadiusScale: 0.9,
    coinMagnetScale: 1.6,
    pitchScale: 1.06,
    headgear: 'seraphHalo',
    primaryLight: '#FFE4E6',
    primaryMid: '#FB7185',
    primaryDark: '#9F1239',
    hatCrown: '#FDE047',
    hatShade: '#E11D48',
    accentGlow: '#FDA4AF',
  },
  {
    id: 'prismaticApex',
    index: 3,
    label: 'Prismatic Apex',
    role: 'Diamond Prism Champion',
    capabilitySummary:
      '0.84x Feather Glide, -15% Hitbox, +6% Speed & 1.45x Coin Magnet',
    modifierBadges: ['0.84x Glide', '-15% Hitbox', '+6% Speed', '1.45x Magnet'],
    rarity: 'legendary',
    diamondPrice: 2100,
    gravityScale: 0.84,
    flapScale: 1.05,
    speedScale: 1.06,
    hitRadiusScale: 0.85,
    coinMagnetScale: 1.45,
    pitchScale: 1.1,
    headgear: 'prismTiara',
    primaryLight: '#CFFAFE',
    primaryMid: '#06B6D4',
    primaryDark: '#164E63',
    hatCrown: '#67E8F9',
    hatShade: '#0E7490',
    accentGlow: '#22D3EE',
  },
];

export function getPremiumBirdSkin(
  id: string | null | undefined
): PremiumBirdSkinDef | null {
  if (!id) return null;
  return PREMIUM_BIRD_SKINS.find((b) => b.id === id) ?? null;
}

export interface ActiveBirdProfile {
  label: string;
  role: string;
  capabilitySummary: string;
  gravityScale: number;
  flapScale: number;
  speedScale: number;
  hitRadiusScale: number;
  coinMagnetScale: number;
  pitchScale: number;
  headgear: BirdHeadgear;
  primaryLight: string;
  primaryMid: string;
  primaryDark: string;
  hatCrown: string;
  hatShade: string;
  accentGlow: string;
  upgradeLevel: number;
}

export function resolveActiveBirdProfile(
  baseBird: BirdSkinDef,
  premiumSkin: PremiumBirdSkinDef | null = null,
  upgradeLevel = 0
): ActiveBirdProfile {
  const base = premiumSkin ?? baseBird;
  const clampedUpgrade = clamp(Math.round(upgradeLevel), 0, 5);
  if (clampedUpgrade === 0) {
    return {
      label: base.label,
      role: base.role,
      capabilitySummary: base.capabilitySummary,
      gravityScale: base.gravityScale,
      flapScale: base.flapScale,
      speedScale: base.speedScale,
      hitRadiusScale: base.hitRadiusScale,
      coinMagnetScale: base.coinMagnetScale,
      pitchScale: base.pitchScale,
      headgear: base.headgear,
      primaryLight: base.primaryLight,
      primaryMid: base.primaryMid,
      primaryDark: base.primaryDark,
      hatCrown: base.hatCrown,
      hatShade: base.hatShade,
      accentGlow: base.accentGlow,
      upgradeLevel: 0,
    };
  }

  return {
    label: base.label,
    role: base.role,
    capabilitySummary: base.capabilitySummary,
    gravityScale: clamp(base.gravityScale - clampedUpgrade * 0.02, 0.7, 1.25),
    flapScale: clamp(base.flapScale + clampedUpgrade * 0.015, 0.85, 1.3),
    speedScale: clamp(base.speedScale + clampedUpgrade * 0.02, 0.85, 1.3),
    hitRadiusScale: clamp(
      base.hitRadiusScale - clampedUpgrade * 0.02,
      0.72,
      1.1
    ),
    coinMagnetScale: clamp(
      base.coinMagnetScale + clampedUpgrade * 0.1,
      1.0,
      2.35
    ),
    pitchScale: base.pitchScale,
    headgear: base.headgear,
    primaryLight: base.primaryLight,
    primaryMid: base.primaryMid,
    primaryDark: base.primaryDark,
    hatCrown: base.hatCrown,
    hatShade: base.hatShade,
    accentGlow: base.accentGlow,
    upgradeLevel: clampedUpgrade,
  };
}

// ============================================================================
// OBSTACLES, TERRAIN, ATMOSPHERE & 100 PROCEDURAL MAPS
// ============================================================================

export type ObstacleKind =
  | 'emeraldCylinder'
  | 'hoverPropellerGate'
  | 'beaconTower'
  | 'crystalSpire'
  | 'teslaCoil'
  | 'skyDrone';

export type CelestialTheme =
  | 'dayNightCycle'
  | 'goldenSunset'
  | 'mintDaylight'
  | 'auroraNight'
  | 'volcanicEclipse'
  | 'glacierSun'
  | 'desertMirage'
  | 'abyssGlow'
  | 'neonGridMoon'
  | 'cosmicNebula';

export const CELESTIAL_THEME_VALUES: CelestialTheme[] = [
  'dayNightCycle',
  'goldenSunset',
  'mintDaylight',
  'auroraNight',
  'volcanicEclipse',
  'glacierSun',
  'desertMirage',
  'abyssGlow',
  'neonGridMoon',
  'cosmicNebula',
];

export type TerrainStyle =
  | 'rollingHills'
  | 'alpinePeaks'
  | 'canyonMesas'
  | 'pineRidges'
  | 'sandDunes'
  | 'volcanicCaldera'
  | 'coralArches'
  | 'cyberSkyline'
  | 'floatingIslands'
  | 'pyramidMonoliths';

export const TERRAIN_STYLE_VALUES: TerrainStyle[] = [
  'rollingHills',
  'alpinePeaks',
  'canyonMesas',
  'pineRidges',
  'sandDunes',
  'volcanicCaldera',
  'coralArches',
  'cyberSkyline',
  'floatingIslands',
  'pyramidMonoliths',
];

export const TERRAIN_STYLE_LABEL: Record<TerrainStyle, string> = {
  rollingHills: 'Rolling Hills',
  alpinePeaks: 'Alpine Peaks',
  canyonMesas: 'Mesa Cliffs',
  pineRidges: 'Pine Ridges',
  sandDunes: 'Dune Waves',
  volcanicCaldera: 'Caldera Crags',
  coralArches: 'Coral Arches',
  cyberSkyline: 'Cyber Towers',
  floatingIslands: 'Sky Islands',
  pyramidMonoliths: 'Temple Ruins',
};

export type AtmosphereKind =
  | 'sunlitSparkles'
  | 'driftingPetals'
  | 'rainShowers'
  | 'snowfall'
  | 'volcanicEmbers'
  | 'fireflies'
  | 'abyssBubbles'
  | 'sandHaze'
  | 'neonDataRain'
  | 'meteorShower';

export const ATMOSPHERE_KIND_VALUES: AtmosphereKind[] = [
  'sunlitSparkles',
  'driftingPetals',
  'rainShowers',
  'snowfall',
  'volcanicEmbers',
  'fireflies',
  'abyssBubbles',
  'sandHaze',
  'neonDataRain',
  'meteorShower',
];

export const ATMOSPHERE_KIND_LABEL: Record<AtmosphereKind, string> = {
  sunlitSparkles: 'Sunlit Air',
  driftingPetals: 'Petal Breeze',
  rainShowers: 'Sky Rain',
  snowfall: 'Snowfall',
  volcanicEmbers: 'Ember Plumes',
  fireflies: 'Fireflies',
  abyssBubbles: 'Sea Bubbles',
  sandHaze: 'Sand Mist',
  neonDataRain: 'Neon Pulse',
  meteorShower: 'Meteors',
};

export type GroundPattern =
  | 'classicTurf'
  | 'canyonBricks'
  | 'mossCobble'
  | 'frostedIce'
  | 'duneRipples'
  | 'basaltPlates'
  | 'coralBed'
  | 'cyberCircuit';

export const GROUND_PATTERN_VALUES: GroundPattern[] = [
  'classicTurf',
  'canyonBricks',
  'mossCobble',
  'frostedIce',
  'duneRipples',
  'basaltPlates',
  'coralBed',
  'cyberCircuit',
];

export type MapTier = 'bronze' | 'silver' | 'gold' | 'diamond' | 'platinum';

export const MAP_TIER_VALUES: MapTier[] = [
  'bronze',
  'silver',
  'gold',
  'diamond',
  'platinum',
];

export const MAP_TIER_META: Record<
  MapTier,
  {
    label: string;
    shortLabel: string;
    stageRange: string;
    color: string;
    bgColor: string;
    borderColor: string;
  }
> = {
  bronze: {
    label: 'Stages 1 – 20',
    shortLabel: 'Stages 1–20',
    stageRange: '1 – 20',
    color: '#B45309',
    bgColor: '#FEF3C7',
    borderColor: '#D97706',
  },
  silver: {
    label: 'Stages 21 – 40',
    shortLabel: 'Stages 21–40',
    stageRange: '21 – 40',
    color: '#475569',
    bgColor: '#F1F5F9',
    borderColor: '#94A3B8',
  },
  gold: {
    label: 'Stages 41 – 60',
    shortLabel: 'Stages 41–60',
    stageRange: '41 – 60',
    color: '#D97706',
    bgColor: '#FEF9C3',
    borderColor: '#F59E0B',
  },
  diamond: {
    label: 'Stages 61 – 80',
    shortLabel: 'Stages 61–80',
    stageRange: '61 – 80',
    color: '#0284C7',
    bgColor: '#E0F2FE',
    borderColor: '#38BDF8',
  },
  platinum: {
    label: 'Stages 81 – 100',
    shortLabel: 'Stages 81–100',
    stageRange: '81 – 100',
    color: '#334155',
    bgColor: '#F8FAFC',
    borderColor: '#94A3B8',
  },
};

export interface GameMap {
  id: string;
  index: number;
  stageNumber: number;
  biomeIndex: number;
  biomeName: string;
  mapTier: MapTier;
  label: string;
  description: string;
  traitLabel: string;
  diamondPrice: number;
  recommendedBird: BirdSkinId;
  gravityScale: number;
  speedScale: number;
  gapDelta: number;
  swatchPrimary: string;
  swatchSecondary: string;
  celestialTheme: CelestialTheme;
  celestialX: number;
  celestialY: number;
  celestialScale: number;
  hasRainbow: boolean;
  hasAurora: boolean;
  hasRingedPlanet: boolean;
  terrainStyle: TerrainStyle;
  atmosphereKind: AtmosphereKind;
  groundPattern: GroundPattern;
  obstacleMix: ObstacleKind[];
  skyBaseColors: string[];
  hillBack: string;
  hillFront: string;
  cloudHalo: string;
  cloudFill: string;
  grassBright: string;
  grassShadow: string;
  soilTop: string;
  soilMid: string;
  soilBottom: string;
  soilPebble: string;
  primaryPillarGradient: string[];
  primaryPillarSideShadow: string;
  primaryPillarRim: string;
  primaryPillarBorder: string;
  baseStarIntensity: number;
}

export const GameColors = {
  skyTop: '#56C8FA',
  skyMid: '#9EE3FD',
  skyHorizon: '#E5F8FF',
  sunCore: '#FFF8BA',
  sunGlow: '#FFE761',
  cloudHalo: '#B8E6FA',
  cloudFill: '#FFFFFF',
  hillBack: '#FADDE6',
  hillFront: '#F5C3D3',
  pipeBorder: '#1A2D0C',
  pipeDarkEdge: '#2B4D12',
  pipeShadowLeft: '#47721E',
  pipeMid: '#7FB836',
  pipeSpecular: '#DCFA8E',
  pipeShadowRight: '#365915',
  gateBlueDark: '#1D4ED8',
  gateBlueMid: '#3B82F6',
  gateBlueLight: '#93C5FD',
  gateGold: '#FBBF24',
  gateGoldDark: '#B45309',
  towerCoralDark: '#9F1239',
  towerCoralMid: '#E11D48',
  towerCoralLight: '#FDA4AF',
  crystalDeep: '#4C1D95',
  crystalMid: '#8B5CF6',
  crystalBright: '#C4B5FD',
  crystalEdge: '#22D3EE',
  teslaDark: '#1E293B',
  teslaMid: '#475569',
  teslaLight: '#94A3B8',
  teslaArc: '#38BDF8',
  droneHullDark: '#312E81',
  droneHullMid: '#4338CA',
  droneHullLight: '#A5B4FC',
  droneCoreGlow: '#FB7185',
  groundDivider: '#1A140E',
  grassBright: '#18CA00',
  grassShadow: '#0A8F00',
  soilTop: '#8C5D32',
  soilMid: '#CFA774',
  soilBottom: '#6B421D',
  soilPebble: '#472A10',
  birdOutline: '#141820',
  birdBeakTop: '#FFB424',
  birdBeakBottom: '#E26800',
  hatBand: '#281B12',
  coinBright: '#FEF08A',
  coinGold: '#F59E0B',
  coinDeep: '#B45309',
  coinRim: '#FDE68A',
  scoreRed: '#E53E3E',
  panelSurface: '#FCFDFF',
  panelBorder: '#1E3A5F',
  accentCoral: '#E53E3E',
  accentCoralDark: '#B91C1C',
  accentSky: '#0EA5E9',
  accentSkyDark: '#0369A1',
  accentGold: '#F59E0B',
  brandNavy: '#15325B',
} as const;

export const GamePhysics = {
  gravity: 1480,
  flapVelocity: -455,
  maxFallSpeed: 620,
  groundHeight: 82,
  birdVisualWidth: 58,
  birdVisualHeight: 48,
  birdHitRadius: 15,
  pipeWidth: 72,
  pipeCapOverhang: 6,
  pipeCapHeight: 28,
  obstacle3dDepth: 12,
  goldenCoinSpawnInterval: 2,
  classicGoldenCoinPillars: 3,
  maxLifelineHearts: 3,
  obstacleHeartDamage(kind: ObstacleKind): number {
    if (kind === 'teslaCoil' || kind === 'skyDrone') return 2;
    return 1;
  },
} as const;

interface BiomeBlueprint {
  name: string;
  recommendedBird: BirdSkinId;
  celestialTheme: CelestialTheme;
  gravityScale: number;
  speedScale: number;
  gapDelta: number;
  baseStarIntensity: number;
  skyColors: string[];
  hillBack: string;
  hillFront: string;
  cloudHalo: string;
  cloudFill: string;
  grassBright: string;
  grassShadow: string;
  soilTop: string;
  soilMid: string;
  soilBottom: string;
  soilPebble: string;
  pillarGradient: string[];
  pillarSideShadow: string;
  pillarRim: string;
  pillarBorder: string;
  swatchPrimary: string;
  swatchSecondary: string;
  stageNames: string[];
  stageFlavor: string[];
}

export function mapTierForIndex(idx: number): MapTier {
  if (idx < 20) return 'bronze';
  if (idx < 40) return 'silver';
  if (idx < 60) return 'gold';
  if (idx < 80) return 'diamond';
  return 'platinum';
}

export function diamondPriceForIndex(idx: number): number {
  if (idx <= 0) return 0;
  if (idx < 20) return 25 + (idx - 1) * 10;
  if (idx < 40) return 300 + (idx - 20) * 25;
  if (idx < 60) return 950 + (idx - 40) * 55;
  if (idx < 80) return 2400 + (idx - 60) * 110;
  return 5200 + (idx - 80) * 200;
}

function buildAllMaps(): GameMap[] {
  const legacyIds: Record<number, string> = {
    0: 'skyPastel',
    10: 'sunsetCanyon',
    20: 'emeraldForest',
    30: 'midnightAurora',
    40: 'volcanicEmber',
  };

  const obstacleMixes: ObstacleKind[][] = [
    ['emeraldCylinder', 'crystalSpire', 'hoverPropellerGate', 'skyDrone', 'teslaCoil', 'beaconTower'],
    ['crystalSpire', 'crystalSpire', 'emeraldCylinder', 'skyDrone', 'crystalSpire', 'beaconTower'],
    ['hoverPropellerGate', 'emeraldCylinder', 'hoverPropellerGate', 'beaconTower', 'skyDrone', 'hoverPropellerGate'],
    ['teslaCoil', 'beaconTower', 'teslaCoil', 'skyDrone', 'crystalSpire', 'teslaCoil'],
    ['skyDrone', 'emeraldCylinder', 'skyDrone', 'hoverPropellerGate', 'skyDrone', 'teslaCoil'],
    ['beaconTower', 'beaconTower', 'hoverPropellerGate', 'emeraldCylinder', 'teslaCoil', 'beaconTower'],
    ['crystalSpire', 'teslaCoil', 'skyDrone', 'crystalSpire', 'teslaCoil', 'hoverPropellerGate'],
    ['skyDrone', 'teslaCoil', 'crystalSpire', 'hoverPropellerGate', 'beaconTower', 'skyDrone'],
  ];
  const terrainPerm = [0, 3, 1, 7, 4, 8, 2, 9, 5, 6];
  const atmosPerm = [0, 1, 5, 2, 9, 6, 3, 7, 4, 8];
  const celestialPerm = [0, 2, 6, 1, 5, 8, 3, 7, 4, 9];
  const skyHueShifts = [0, 26, -34, 52, -62, 84, -92, 118, -138, 164];
  const hillHueShifts = [0, -28, 38, -54, 68, -82, 102, -118, 144, -156];
  const pillarHueShifts = [0, 42, -48, 86, -96, 128, -134, 166, -172, 196];
  const skyLightShifts = [0, 0.03, -0.05, 0.04, -0.08, 0.02, -0.1, 0.01, -0.12, -0.15];

  const blueprints: BiomeBlueprint[] = [
    {
      name: 'Sunny Skylands',
      recommendedBird: 'skyCap',
      celestialTheme: 'dayNightCycle',
      gravityScale: 1.0,
      speedScale: 1.0,
      gapDelta: 0.0,
      baseStarIntensity: 0.22,
      skyColors: ['#56C8FA', '#86DAFC', '#BCEDFF', '#E5F8FF'],
      hillBack: GameColors.hillBack,
      hillFront: GameColors.hillFront,
      cloudHalo: GameColors.cloudHalo,
      cloudFill: GameColors.cloudFill,
      grassBright: GameColors.grassBright,
      grassShadow: GameColors.grassShadow,
      soilTop: GameColors.soilTop,
      soilMid: GameColors.soilMid,
      soilBottom: GameColors.soilBottom,
      soilPebble: GameColors.soilPebble,
      pillarGradient: [
        GameColors.pipeShadowLeft,
        GameColors.pipeMid,
        GameColors.pipeSpecular,
        GameColors.pipeMid,
        GameColors.pipeShadowRight,
      ],
      pillarSideShadow: GameColors.pipeDarkEdge,
      pillarRim: GameColors.pipeSpecular,
      pillarBorder: GameColors.pipeBorder,
      swatchPrimary: '#56C8FA',
      swatchSecondary: '#F5C3D3',
      stageNames: [
        'Sunny Sky',
        'Breeze Meadow',
        'Clover Valley',
        'Pastel Ridge',
        'Daisy Basin',
        'Cloudstep Hill',
        'Rainbow Terrace',
        'Zephyr Plains',
        'Dewdrop Crest',
        'Skyline Spire',
      ],
      stageFlavor: [
        'Pastel Daytime Valley With Smooth Breeze',
        'Rolling Meadow Thermals & Crisp Gates',
        'Sweet Clover Fields Beneath High Cumulus',
        'Soft Pink Ridges At Midday Glow',
        'Sunlit Flower Basin & Gentle Gusts',
        'Elevated Cloud Terraces Above The Hills',
        'Prismatic Horizon After Spring Rain',
        'Open Wind Plains Built For Clean Rhythm',
        'Cool Morning Mist Along Green Cliffs',
        'High Citadel Towers Of The Skylands',
      ],
    },
    {
      name: 'Sunset Canyons',
      recommendedBird: 'solarAce',
      celestialTheme: 'goldenSunset',
      gravityScale: 1.06,
      speedScale: 1.03,
      gapDelta: 0.0,
      baseStarIntensity: 0.45,
      skyColors: ['#7C3AED', '#E1646B', '#FB923C', '#FDE68A'],
      hillBack: '#E07A5F',
      hillFront: '#B5493A',
      cloudHalo: '#FDBA74',
      cloudFill: '#FFEDD5',
      grassBright: '#F59E0B',
      grassShadow: '#B45309',
      soilTop: '#9A3412',
      soilMid: '#D97706',
      soilBottom: '#7C2D12',
      soilPebble: '#431407',
      pillarGradient: ['#9A3412', '#EA580C', '#FED7AA', '#EA580C', '#7C2D12'],
      pillarSideShadow: '#431407',
      pillarRim: '#FDE68A',
      pillarBorder: '#2A0C04',
      swatchPrimary: '#FF7E5F',
      swatchSecondary: '#FFD166',
      stageNames: [
        'Sunset Canyon',
        'Copper Mesa',
        'Amber Gorge',
        'Saffron Cliffs',
        'Redrock Arch',
        'Dusk Ravine',
        'Crimson Butte',
        'Sunflare Pass',
        'Cinnabar Gap',
        'Horizon Overlook',
      ],
      stageFlavor: [
        'Warm Canyon Ridges At Golden Dusk',
        'Steep Copper Plateaus & Warm Downdrafts',
        'Glowing Amber Stone Towers Over The Gorge',
        'Saffron-Lit Cliffs Requiring Steady Lift',
        'Ancient Sandstone Arches In Low Sun',
        'Narrow Evening Ravine With Heavy Air',
        'Towering Crimson Spires In Twilight Haze',
        'Blazing Pass Right Below The Setting Sun',
        'Deep Red Canyon Bends & Pulsing Gates',
        'Summit Edge Overlooking The Dusk Sea',
      ],
    },
    {
      name: 'Emerald Canopy',
      recommendedBird: 'emeraldJet',
      celestialTheme: 'mintDaylight',
      gravityScale: 1.0,
      speedScale: 1.02,
      gapDelta: -6.0,
      baseStarIntensity: 0.14,
      skyColors: ['#0EA5E9', '#34D399', '#A7F3D0', '#ECFDF5'],
      hillBack: '#6EE7B7',
      hillFront: '#10B981',
      cloudHalo: '#A7F3D0',
      cloudFill: '#F0FDF4',
      grassBright: '#10B981',
      grassShadow: '#047857',
      soilTop: '#5C4033',
      soilMid: '#8B5E3C',
      soilBottom: '#3E2723',
      soilPebble: '#271812',
      pillarGradient: ['#065F46', '#059669', '#6EE7B7', '#059669', '#064E3B'],
      pillarSideShadow: '#022C22',
      pillarRim: '#A7F3D0',
      pillarBorder: '#052E16',
      swatchPrimary: '#10B981',
      swatchSecondary: '#A7F3D0',
      stageNames: [
        'Emerald Canopy',
        'Jade Fernwood',
        'Mossy Hollow',
        'Bamboo Corridor',
        'Rainforest Mist',
        'Verdant Falls',
        'Vinewood Trail',
        'Dewleaf Crown',
        'Malachite Deep',
        'Worldtree Summit',
      ],
      stageFlavor: [
        'Lush Canopy Skies & Misty Peaks',
        'Tight Fern Gaps Demanding Agile Flight',
        'Shaded Timber Arches & Hovering Gates',
        'Slender Bamboo Pillars In Quick Succession',
        'Humid Waterfall Haze & Brisk Currents',
        'Emerald Cascades Beside Ancient Ruins',
        'Tangled Canopy Lanes Built For Slim Flyers',
        'Sunbeams Piercing High Jungle Leaves',
        'Dense Green Heartland With Nimble Turns',
        'Crown Of The Ancient Forest Colossus',
      ],
    },
    {
      name: 'Aurora Night',
      recommendedBird: 'auroraOwl',
      celestialTheme: 'auroraNight',
      gravityScale: 0.96,
      speedScale: 1.02,
      gapDelta: -2.0,
      baseStarIntensity: 1.0,
      skyColors: ['#06081F', '#151946', '#271B5B', '#3B1F6E'],
      hillBack: '#312E81',
      hillFront: '#1E1B4B',
      cloudHalo: '#4338CA',
      cloudFill: '#C7D2FE',
      grassBright: '#2DD4BF',
      grassShadow: '#0F766E',
      soilTop: '#312E81',
      soilMid: '#4338CA',
      soilBottom: '#1E1B4B',
      soilPebble: '#6366F1',
      pillarGradient: ['#115E59', '#14B8A6', '#99F6E4', '#14B8A6', '#134E4A'],
      pillarSideShadow: '#042F2E',
      pillarRim: '#5EEAD4',
      pillarBorder: '#082F49',
      swatchPrimary: '#4F46E5',
      swatchSecondary: '#2DD4BF',
      stageNames: [
        'Aurora Night',
        'Polar Twilight',
        'Starlight Fjord',
        'Borealis Veil',
        'Moonlit Ridge',
        'Comet Drift',
        'Cobalt Horizon',
        'Nocturne Basin',
        'Prism Zenith',
        'Midnight Crown',
      ],
      stageFlavor: [
        'Starlit Polar Sky & Glowing Ribbons',
        'Faint Northern Lights Over Indigo Hills',
        'Mirror-Still Fjords Under Crescent Moon',
        'Rippling Teal Ribbons Across Dark Skies',
        'Silvery Peaks Where Drifting Coins Shine',
        'Streaking Meteor Trails In Calm Night Air',
        'Electric Indigo Clouds & Crystal Towers',
        'Deep Polar Valley Favoring Wide Magnets',
        'Radiant Violet Bands Overhead',
        'Highest Midnight Observatory Of The North',
      ],
    },
    {
      name: 'Ember Peaks',
      recommendedBird: 'emberPhoenix',
      celestialTheme: 'volcanicEclipse',
      gravityScale: 1.04,
      speedScale: 1.07,
      gapDelta: -4.0,
      baseStarIntensity: 0.65,
      skyColors: ['#1E0A14', '#6B1426', '#C2410C', '#FDBA74'],
      hillBack: '#581C2C',
      hillFront: '#320E19',
      cloudHalo: '#9A3412',
      cloudFill: '#FED7AA',
      grassBright: '#EA580C',
      grassShadow: '#9A3412',
      soilTop: '#3F1D2B',
      soilMid: '#572638',
      soilBottom: '#260E17',
      soilPebble: '#FB923C',
      pillarGradient: ['#3F1D2B', '#7F1D1D', '#FCA5A5', '#7F1D1D', '#270F1B'],
      pillarSideShadow: '#180810',
      pillarRim: '#FDBA74',
      pillarBorder: '#1F0910',
      swatchPrimary: '#DC2626',
      swatchSecondary: '#F97316',
      stageNames: [
        'Ember Peaks',
        'Basalt Caldera',
        'Magma Vent',
        'Ashfall Ridge',
        'Obsidian Spire',
        'Sulfur Basin',
        'Pyroclast Gorge',
        'Cinder Crown',
        'Eclipse Crater',
        'Inferno Citadel',
      ],
      stageFlavor: [
        'Blazing Caldera Horizon & Ash Winds',
        'Cracked Volcanic Rim Above Molten Pools',
        'Rising Heat Plumes & Heavy Armor Tests',
        'Smoldering Skies Thick With Glowing Embers',
        'Sharp Obsidian Monoliths In Red Eclipse',
        'Golden-Orange Vents Beneath Dark Ash',
        'Fast Thermal Streams Through Basalt Walls',
        'Fiery Ring Peak Demanding Shield Endurance',
        'Solar Eclipse Over The Volcano Heart',
        'Citadel Forged Inside The Final Crater',
      ],
    },
    {
      name: 'Glacier Tundra',
      recommendedBird: 'frostGlider',
      celestialTheme: 'glacierSun',
      gravityScale: 1.05,
      speedScale: 1.04,
      gapDelta: -4.0,
      baseStarIntensity: 0.35,
      skyColors: ['#0284C7', '#7DD3FC', '#E0F2FE', '#F8FAFC'],
      hillBack: '#BAE6FD',
      hillFront: '#7DD3FC',
      cloudHalo: '#E0F2FE',
      cloudFill: '#FFFFFF',
      grassBright: '#38BDF8',
      grassShadow: '#0284C7',
      soilTop: '#64748B',
      soilMid: '#94A3B8',
      soilBottom: '#334155',
      soilPebble: '#E2E8F0',
      pillarGradient: ['#075985', '#0EA5E9', '#E0F2FE', '#0EA5E9', '#0C4A6E'],
      pillarSideShadow: '#082F49',
      pillarRim: '#F0F9FF',
      pillarBorder: '#0F172A',
      swatchPrimary: '#38BDF8',
      swatchSecondary: '#E0F2FE',
      stageNames: [
        'Frostfang Pass',
        'Crystal Iceberg',
        'Snowdrift Shelf',
        'Permafrost Gorge',
        'Glacial Vault',
        'Whiteout Ridge',
        'Icicle Cavern',
        'Rimewind Plain',
        'Diamond Crevasse',
        'Absolute Zero',
      ],
      stageFlavor: [
        'Crisp Frozen Pass With Bracing Headwinds',
        'Translucent Ice Monoliths Gleaming Bright',
        'Deep Polar Snowfields & Icy Currents',
        'Carved Blue Ice Canyons At High Noon',
        'Sparkling Frost Chambers In Arctic Sun',
        'Sweeping Snow Squalls Over Tundra Hills',
        'Hanging Crystal Stalactites & Slick Gates',
        'Sub-Zero Gales Favoring Armored Stability',
        'Refracted Glacier Prisms In Clear Air',
        'Frozen Summit At The Pole Of The World',
      ],
    },
    {
      name: 'Golden Dunes',
      recommendedBird: 'duneSwift',
      celestialTheme: 'desertMirage',
      gravityScale: 1.0,
      speedScale: 1.06,
      gapDelta: -8.0,
      baseStarIntensity: 0.18,
      skyColors: ['#0369A1', '#38BDF8', '#FDE68A', '#FEF3C7'],
      hillBack: '#FCD34D',
      hillFront: '#D97706',
      cloudHalo: '#FDE68A',
      cloudFill: '#FFFBEB',
      grassBright: '#FBBF24',
      grassShadow: '#B45309',
      soilTop: '#B45309',
      soilMid: '#F59E0B',
      soilBottom: '#78350F',
      soilPebble: '#451A03',
      pillarGradient: ['#92400E', '#D97706', '#FEF3C7', '#D97706', '#78350F'],
      pillarSideShadow: '#451A03',
      pillarRim: '#FDE68A',
      pillarBorder: '#290E02',
      swatchPrimary: '#F59E0B',
      swatchSecondary: '#FEF3C7',
      stageNames: [
        'Golden Dunes',
        'Mirage Oasis',
        'Sandstone Gate',
        'Sirocco Trail',
        'Sunbeam Obelisk',
        'Dune Sea',
        'Pharaoh Vault',
        'Dustdevil Canyon',
        'Sphinx Horizon',
        'Solar Pyramid',
      ],
      stageFlavor: [
        'Endless Sculpted Dunes & Narrow Stone Gates',
        'Palm Mirage Shimmering Above Hot Sand',
        'Carved Desert Columns With Tight Precision',
        'Swift Desert Winds Rushing Over Golden Crests',
        'Tall Sun-Baked Obelisks Casting Sharp Shadows',
        'Rolling Waves Of Gold Beneath Clear Blue Sky',
        'Gilded Sandstone Pillars Guarding Treasure',
        'Swirling Sand Currents Through Tight Gaps',
        'Ancient Desert Monument At Noon Blaze',
        'Apex Temple Spire Rising Above The Sands',
      ],
    },
    {
      name: 'Coral Abyss',
      recommendedBird: 'coralDiver',
      celestialTheme: 'abyssGlow',
      gravityScale: 1.1,
      speedScale: 0.98,
      gapDelta: -4.0,
      baseStarIntensity: 0.72,
      skyColors: ['#042F2E', '#0F766E', '#14B8A6', '#5EEAD4'],
      hillBack: '#0D9488',
      hillFront: '#115E59',
      cloudHalo: '#2DD4BF',
      cloudFill: '#99F6E4',
      grassBright: '#FB7185',
      grassShadow: '#BE123C',
      soilTop: '#0F766E',
      soilMid: '#14B8A6',
      soilBottom: '#042F2E',
      soilPebble: '#FDE047',
      pillarGradient: ['#881337', '#E11D48', '#FECDD3', '#E11D48', '#4C0519'],
      pillarSideShadow: '#4C0519',
      pillarRim: '#FDA4AF',
      pillarBorder: '#2D0310',
      swatchPrimary: '#14B8A6',
      swatchSecondary: '#FB7185',
      stageNames: [
        'Coral Reef',
        'Lagoon Trench',
        'Pearl Grotto',
        'Kelp Cathedral',
        'Tidepool Arch',
        'Anemone Spire',
        'Sunken Temple',
        'Biolume Shelf',
        'Leviathan Deep',
        'Abyssal Crown',
      ],
      stageFlavor: [
        'Vibrant Coral Spires Beneath Teal Currents',
        'Heavy Ocean Pull Testing Buoyant Flyers',
        'Luminous Pearls & Rising Sea Bubbles',
        'Swaying Emerald Kelp & Glowing Reef Gates',
        'Sun-Dappled Ocean Shallows & Glowing Pearls',
        'Rose-Coral Pillars Pulsing With Sea Light',
        'Forgotten Marble Ruins Under Blue Depths',
        'Glowing Deep-Sea Plankton & Drifting Rays',
        'High-Pressure Trench Requiring Smooth Float',
        'Deepest Glowing Sanctum Of The Reef',
      ],
    },
    {
      name: 'Neon Skyline',
      recommendedBird: 'neonCyber',
      celestialTheme: 'neonGridMoon',
      gravityScale: 1.02,
      speedScale: 1.1,
      gapDelta: -4.0,
      baseStarIntensity: 0.9,
      skyColors: ['#0F0728', '#3B0764', '#A21CAF', '#EC4899'],
      hillBack: '#4C1D95',
      hillFront: '#1E1B4B',
      cloudHalo: '#E879F9',
      cloudFill: '#FAE8FF',
      grassBright: '#22D3EE',
      grassShadow: '#0891B2',
      soilTop: '#1E1B4B',
      soilMid: '#312E81',
      soilBottom: '#09090B',
      soilPebble: '#F472B6',
      pillarGradient: ['#164E63', '#06B6D4', '#A5F3FC', '#06B6D4', '#083344'],
      pillarSideShadow: '#042F2E',
      pillarRim: '#67E8F9',
      pillarBorder: '#020617',
      swatchPrimary: '#D946EF',
      swatchSecondary: '#22D3EE',
      stageNames: [
        'Neon Boulevard',
        'Synthwave Rooftops',
        'Cyber Monorail',
        'Laser Grid',
        'Holo Plaza',
        'Hyperloop Tower',
        'Chrome Overpass',
        'Circuit District',
        'Pulse Core',
        'Mainframe Spire',
      ],
      stageFlavor: [
        'Electric Magenta Sunset & High-Speed Lanes',
        'Synthwave Skyline Glowing In Laser Cyan',
        'Rapid Cyber Towers Built For Overdrive Flyers',
        'Precision Grid Pillars Humming With Voltage',
        'Holographic Billboards Over Violet Haze',
        'Superfast Skyway With Pulsing Tesla Arcs',
        'Mirrored Chrome Skyscrapers At Midnight',
        'Neon Circuit Boards Beneath Glowing Moon',
        'Charged Energy Sector For Fast Coin Farming',
        'Pinnacle Spire Of The Digital Metropolis',
      ],
    },
    {
      name: 'Cosmic Void',
      recommendedBird: 'cosmicVoid',
      celestialTheme: 'cosmicNebula',
      gravityScale: 0.95,
      speedScale: 1.12,
      gapDelta: -6.0,
      baseStarIntensity: 1.0,
      skyColors: ['#02010A', '#1E103C', '#4C1D95', '#7C3AED'],
      hillBack: '#2E1065',
      hillFront: '#170B3B',
      cloudHalo: '#A855F7',
      cloudFill: '#F3E8FF',
      grassBright: '#C084FC',
      grassShadow: '#7E22CE',
      soilTop: '#1E103C',
      soilMid: '#3B0764',
      soilBottom: '#090314',
      soilPebble: '#FDE047',
      pillarGradient: ['#3B0764', '#7C3AED', '#DDD6FE', '#7C3AED', '#1E103C'],
      pillarSideShadow: '#0F0524',
      pillarRim: '#E9D5FF',
      pillarBorder: '#050112',
      swatchPrimary: '#8B5CF6',
      swatchSecondary: '#FDE047',
      stageNames: [
        'Starlight Rift',
        'Nebula Drift',
        'Pulsar Belt',
        'Quasar Gate',
        'Astral Horizon',
        'Meteor Halo',
        'Supernova Rim',
        'Eclipse Crown',
        'Celestial Vault',
        'Omega Singularity',
      ],
      stageFlavor: [
        'Deep Cosmic Rift Lit By Distant Galaxies',
        'Violet Nebula Clouds & Swift Astral Gates',
        'Spinning Pulsar Beacons In Zero-Dust Void',
        'Radiant Energy Columns Across Starfields',
        'Event Horizon Edge Built For Apex Flyers',
        'Golden Asteroid Ribbons & Narrow Portals',
        'Exploding Starlight Casting Prism Hues',
        'Shadowed Crown Of Twin Eclipsing Moons',
        'Ancient Starforge At The Edge Of Space',
        'Stage 100 — Ultimate Test Of Mastery',
      ],
    },
  ];

  const result: GameMap[] = [];
  for (let b = 0; b < blueprints.length; b++) {
    const bp = blueprints[b];
    for (let s = 0; s < 10; s++) {
      const idx = b * 10 + s;
      const stageNumber = idx + 1;
      const id =
        legacyIds[idx] ?? `map_${String(stageNumber).padStart(3, '0')}`;

      const terrainStyle: TerrainStyle =
        idx === 0
          ? 'rollingHills'
          : TERRAIN_STYLE_VALUES[(b * 3 + terrainPerm[s]) % 10];
      const atmosphereKind: AtmosphereKind =
        idx === 0
          ? 'sunlitSparkles'
          : ATMOSPHERE_KIND_VALUES[(b * 7 + atmosPerm[s]) % 10];
      const groundPattern: GroundPattern =
        idx === 0
          ? 'classicTurf'
          : GROUND_PATTERN_VALUES[(b * 3 + s) % 8];
      const celestialTheme: CelestialTheme =
        idx === 0
          ? 'dayNightCycle'
          : CELESTIAL_THEME_VALUES[
              (b + celestialPerm[s] + (s >= 5 ? 1 : 0)) % 10
            ];
      const obstacleMix = obstacleMixes[(idx * 3 + s) % obstacleMixes.length];

      const skyHue =
        idx === 0 ? 0 : skyHueShifts[s] + ((idx * 11) % 24) - 12;
      const skyLight = idx === 0 ? 0 : skyLightShifts[s];
      const hillHue =
        idx === 0 ? 0 : hillHueShifts[s] + ((idx * 7) % 20) - 10;
      const pillarHue =
        idx === 0 ? 0 : pillarHueShifts[s] + ((idx * 13) % 22) - 11;
      const groundHue = idx === 0 ? 0 : hillHue * 0.6 + pillarHue * 0.4;

      const skyColors =
        idx === 0
          ? [...bp.skyColors]
          : [
              shiftHslColor(bp.skyColors[0], skyHue, 0.08, skyLight * 0.9, 0.22),
              shiftHslColor(bp.skyColors[1], skyHue + 8, 0.06, skyLight * 0.7, 0.22),
              shiftHslColor(bp.skyColors[2], skyHue - 6, 0.04, skyLight * 0.5, 0.18),
              shiftHslColor(bp.skyColors[3], skyHue + 14, 0.04, skyLight * 0.35, 0.16),
            ];

      const starIntensity =
        idx === 0
          ? bp.baseStarIntensity
          : clamp(
              bp.baseStarIntensity +
                (skyLight < -0.05 ? 0.35 : -0.1) +
                (atmosphereKind === 'meteorShower' ||
                celestialTheme === 'cosmicNebula'
                  ? 0.25
                  : 0),
              0.08,
              1.0
            );

      const celestialX =
        idx === 0 ? 0.14 : 0.14 + (((idx * 37 + s * 17) % 72) / 100);
      const celestialY =
        idx === 0 ? 0.18 : 0.14 + (((idx * 23 + b * 11) % 22) / 100);
      const celestialScale =
        idx === 0 ? 1.0 : 0.8 + (((idx * 19 + s * 7) % 42) / 100);

      const hasRainbow =
        idx > 0 &&
        (s === 6 || (atmosphereKind === 'rainShowers' && b < 4));
      const hasAurora =
        celestialTheme === 'auroraNight' ||
        (idx > 0 &&
          (s === 8 || atmosphereKind === 'meteorShower') &&
          starIntensity > 0.42);
      const hasRingedPlanet =
        celestialTheme === 'cosmicNebula' ||
        (idx > 0 && (s === 5 || s === 9));

      const speedScale =
        idx === 0
          ? 1.0
          : bp.speedScale +
            ((s % 5) - 1.5) * 0.025 +
            Math.floor(idx / 20) * 0.012;
      const gravityScale =
        idx === 0
          ? 1.0
          : bp.gravityScale + (((s * 3) % 5) - 2) * 0.022;
      const gapDelta =
        idx === 0 ? 0 : bp.gapDelta - Math.floor(s / 3) * 2.0;

      result.push({
        id,
        index: idx,
        stageNumber,
        biomeIndex: b,
        biomeName: bp.name,
        mapTier: mapTierForIndex(idx),
        label: bp.stageNames[s],
        description: bp.stageFlavor[s],
        traitLabel: `${TERRAIN_STYLE_LABEL[terrainStyle]} · ${ATMOSPHERE_KIND_LABEL[atmosphereKind]}`,
        diamondPrice: diamondPriceForIndex(idx),
        recommendedBird: bp.recommendedBird,
        gravityScale,
        speedScale,
        gapDelta,
        swatchPrimary: skyColors[0],
        swatchSecondary:
          idx === 0
            ? bp.swatchSecondary
            : shiftHslColor(bp.hillFront, hillHue, 0.14, 0.04, 0.25),
        celestialTheme,
        celestialX,
        celestialY,
        celestialScale,
        hasRainbow,
        hasAurora,
        hasRingedPlanet,
        terrainStyle,
        atmosphereKind,
        groundPattern,
        obstacleMix,
        skyBaseColors: skyColors,
        hillBack:
          idx === 0
            ? bp.hillBack
            : shiftHslColor(bp.hillBack, hillHue, 0.1, skyLight * 0.45, 0.2),
        hillFront:
          idx === 0
            ? bp.hillFront
            : shiftHslColor(
                bp.hillFront,
                hillHue + 10,
                0.12,
                skyLight * 0.45,
                0.22
              ),
        cloudHalo:
          idx === 0
            ? bp.cloudHalo
            : shiftHslColor(bp.cloudHalo, skyHue * 0.7, 0.06, skyLight * 0.3),
        cloudFill:
          idx === 0
            ? bp.cloudFill
            : shiftHslColor(bp.cloudFill, skyHue * 0.4, 0.04, skyLight * 0.2),
        grassBright:
          idx === 0
            ? bp.grassBright
            : shiftHslColor(bp.grassBright, groundHue, 0.1, 0.02, 0.25),
        grassShadow:
          idx === 0
            ? bp.grassShadow
            : shiftHslColor(bp.grassShadow, groundHue, 0.08, -0.02, 0.22),
        soilTop:
          idx === 0
            ? bp.soilTop
            : shiftHslColor(bp.soilTop, groundHue * 0.5, 0.05, skyLight * 0.2),
        soilMid:
          idx === 0
            ? bp.soilMid
            : shiftHslColor(bp.soilMid, groundHue * 0.5, 0.05, skyLight * 0.2),
        soilBottom:
          idx === 0
            ? bp.soilBottom
            : shiftHslColor(
                bp.soilBottom,
                groundHue * 0.5,
                0.04,
                skyLight * 0.15
              ),
        soilPebble:
          idx === 0
            ? bp.soilPebble
            : shiftHslColor(bp.soilPebble, groundHue * 0.5, 0.06, 0.03),
        primaryPillarGradient:
          idx === 0
            ? [...bp.pillarGradient]
            : [
                shiftHslColor(bp.pillarGradient[0], pillarHue, 0.08, -0.02, 0.24),
                shiftHslColor(bp.pillarGradient[1], pillarHue, 0.12, 0, 0.28),
                shiftHslColor(bp.pillarGradient[2], pillarHue, 0.08, 0.04, 0.2),
                shiftHslColor(bp.pillarGradient[3], pillarHue, 0.12, 0, 0.28),
                shiftHslColor(bp.pillarGradient[4], pillarHue, 0.08, -0.02, 0.24),
              ],
        primaryPillarSideShadow:
          idx === 0
            ? bp.pillarSideShadow
            : shiftHslColor(bp.pillarSideShadow, pillarHue, 0.06, 0, 0.2),
        primaryPillarRim:
          idx === 0
            ? bp.pillarRim
            : shiftHslColor(bp.pillarRim, pillarHue, 0.08, 0.02, 0.22),
        primaryPillarBorder:
          idx === 0
            ? bp.pillarBorder
            : shiftHslColor(bp.pillarBorder, pillarHue, 0.04, 0),
        baseStarIntensity: starIntensity,
      });
    }
  }
  return result;
}

export const GAME_MAPS: GameMap[] = buildAllMaps();

export function getMapById(id: string | null | undefined): GameMap {
  return GAME_MAPS.find((m) => m.id === id) ?? GAME_MAPS[0];
}
