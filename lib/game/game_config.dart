import 'dart:math' as math;
import 'dart:ui';

enum DifficultyLevel {
  easy,
  normal,
  hard,
}

extension DifficultyLevelConfig on DifficultyLevel {
  String get label => switch (this) {
        DifficultyLevel.easy => 'Easy',
        DifficultyLevel.normal => 'Normal',
        DifficultyLevel.hard => 'Hard',
      };

  double get speedDelta => switch (this) {
        DifficultyLevel.easy => -30.0,
        DifficultyLevel.normal => 0.0,
        DifficultyLevel.hard => 38.0,
      };

  double get gapDelta => switch (this) {
        DifficultyLevel.easy => 24.0,
        DifficultyLevel.normal => 0.0,
        DifficultyLevel.hard => -22.0,
      };

  Color get accentColor => switch (this) {
        DifficultyLevel.easy => const Color(0xFF10B981),
        DifficultyLevel.normal => const Color(0xFF0EA5E9),
        DifficultyLevel.hard => const Color(0xFFE53E3E),
      };
}

enum GraphicsQuality {
  low,
  medium,
  high,
}

extension GraphicsQualityConfig on GraphicsQuality {
  String get label => switch (this) {
        GraphicsQuality.low => 'Low',
        GraphicsQuality.medium => 'Medium',
        GraphicsQuality.high => 'High',
      };

  String get hint => switch (this) {
        GraphicsQuality.low => 'Battery Saver & Max FPS',
        GraphicsQuality.medium => 'Balanced Particles & Glow',
        GraphicsQuality.high => 'Full 3D Bloom & Rays',
      };

  double get particleScale => switch (this) {
        GraphicsQuality.low => 0.35,
        GraphicsQuality.medium => 0.68,
        GraphicsQuality.high => 1.0,
      };
}

enum RankCategory {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
  heroic,
  grandmaster,
}

extension RankCategoryConfig on RankCategory {
  String get title => switch (this) {
        RankCategory.bronze => 'Bronze',
        RankCategory.silver => 'Silver',
        RankCategory.gold => 'Gold',
        RankCategory.platinum => 'Platinum',
        RankCategory.diamond => 'Diamond',
        RankCategory.heroic => 'Heroic',
        RankCategory.grandmaster => 'Grandmaster',
      };

  Color get primaryColor => switch (this) {
        RankCategory.bronze => const Color(0xFFCD7F32),
        RankCategory.silver => const Color(0xFF94A3B8),
        RankCategory.gold => const Color(0xFFF59E0B),
        RankCategory.platinum => const Color(0xFFCBD5E1),
        RankCategory.diamond => const Color(0xFF38BDF8),
        RankCategory.heroic => const Color(0xFFE11D48),
        RankCategory.grandmaster => const Color(0xFFEA580C),
      };

  Color get darkColor => switch (this) {
        RankCategory.bronze => const Color(0xFF78350F),
        RankCategory.silver => const Color(0xFF334155),
        RankCategory.gold => const Color(0xFF92400E),
        RankCategory.platinum => const Color(0xFF334155),
        RankCategory.diamond => const Color(0xFF0369A1),
        RankCategory.heroic => const Color(0xFF881337),
        RankCategory.grandmaster => const Color(0xFF7F1D1D),
      };

  Color get highlightColor => switch (this) {
        RankCategory.bronze => const Color(0xFFFDE68A),
        RankCategory.silver => const Color(0xFFF8FAFC),
        RankCategory.gold => const Color(0xFFFEF08A),
        RankCategory.platinum => const Color(0xFFFFFFFF),
        RankCategory.diamond => const Color(0xFFE0F2FE),
        RankCategory.heroic => const Color(0xFFFDE047),
        RankCategory.grandmaster => const Color(0xFFFEF08A),
      };

  Color get badgeBgColor => switch (this) {
        RankCategory.bronze => const Color(0xFFFFFBEB),
        RankCategory.silver => const Color(0xFFF8FAFC),
        RankCategory.gold => const Color(0xFFFEF3C7),
        RankCategory.platinum => const Color(0xFFF8FAFC),
        RankCategory.diamond => const Color(0xFFF0F9FF),
        RankCategory.heroic => const Color(0xFFFFF1F2),
        RankCategory.grandmaster => const Color(0xFFFFF7ED),
      };
}

class RankBadge {
  const RankBadge._({
    required this.index,
    required this.id,
    required this.category,
    required this.label,
    required this.shortLabel,
    required this.requiredGoldenCoins,
    required this.speedScale,
    required this.gapDelta,
    required this.motionScale,
    required this.hazardChance,
  });

  final int index;
  final String id;
  final RankCategory category;
  final String label;
  final String shortLabel;
  final int requiredGoldenCoins;
  final double speedScale;
  final double gapDelta;
  final double motionScale;
  final double hazardChance;

  String get difficultySummary {
    if (index == 0) return 'Base Speed · Standard Gap';
    final String spd = '${speedScale.toStringAsFixed(2)}x Spd';
    final String gap = '${gapDelta.round()}px Gap';
    final int hazPct = (hazardChance * 100).round();
    return hazPct > 0 ? '$spd · $gap · +$hazPct% Hazards' : '$spd · $gap';
  }

  static const List<RankBadge> values = <RankBadge>[
    RankBadge._(
      index: 0,
      id: 'bronze',
      category: RankCategory.bronze,
      label: 'Bronze',
      shortLabel: 'BRZ',
      requiredGoldenCoins: 0,
      speedScale: 1.00,
      gapDelta: 0.0,
      motionScale: 1.00,
      hazardChance: 0.00,
    ),
    RankBadge._(
      index: 1,
      id: 'silver',
      category: RankCategory.silver,
      label: 'Silver',
      shortLabel: 'SLV',
      requiredGoldenCoins: 15,
      speedScale: 1.04,
      gapDelta: -6.0,
      motionScale: 1.08,
      hazardChance: 0.08,
    ),
    RankBadge._(
      index: 2,
      id: 'gold',
      category: RankCategory.gold,
      label: 'Gold',
      shortLabel: 'GLD',
      requiredGoldenCoins: 45,
      speedScale: 1.09,
      gapDelta: -12.0,
      motionScale: 1.16,
      hazardChance: 0.18,
    ),
    RankBadge._(
      index: 3,
      id: 'platinum',
      category: RankCategory.platinum,
      label: 'Platinum',
      shortLabel: 'PLT',
      requiredGoldenCoins: 100,
      speedScale: 1.15,
      gapDelta: -18.0,
      motionScale: 1.24,
      hazardChance: 0.30,
    ),
    RankBadge._(
      index: 4,
      id: 'diamond',
      category: RankCategory.diamond,
      label: 'Diamond',
      shortLabel: 'DIA',
      requiredGoldenCoins: 185,
      speedScale: 1.22,
      gapDelta: -25.0,
      motionScale: 1.32,
      hazardChance: 0.42,
    ),
    RankBadge._(
      index: 5,
      id: 'heroic',
      category: RankCategory.heroic,
      label: 'Heroic',
      shortLabel: 'HERO',
      requiredGoldenCoins: 300,
      speedScale: 1.30,
      gapDelta: -32.0,
      motionScale: 1.42,
      hazardChance: 0.55,
    ),
    RankBadge._(
      index: 6,
      id: 'grandmaster',
      category: RankCategory.grandmaster,
      label: 'Grandmaster',
      shortLabel: 'GM',
      requiredGoldenCoins: 450,
      speedScale: 1.38,
      gapDelta: -40.0,
      motionScale: 1.52,
      hazardChance: 0.68,
    ),
  ];

  static RankBadge fromGoldenCoins(int goldenCoins) {
    final int gc = math.max(0, goldenCoins);
    for (int i = values.length - 1; i >= 0; i--) {
      if (gc >= values[i].requiredGoldenCoins) {
        return values[i];
      }
    }
    return values.first;
  }

  static RankBadge? nextAfter(RankBadge current) {
    if (current.index + 1 >= values.length) return null;
    return values[current.index + 1];
  }

  static double progressInRank(int goldenCoins) {
    final RankBadge cur = fromGoldenCoins(goldenCoins);
    final RankBadge? nxt = nextAfter(cur);
    if (nxt == null) return 1.0;
    final int span =
        math.max(1, nxt.requiredGoldenCoins - cur.requiredGoldenCoins);
    return ((goldenCoins - cur.requiredGoldenCoins) / span).clamp(0.0, 1.0);
  }

  static RankBadge? promotedBetween(
    int prevGoldenCoins,
    int newGoldenCoins,
  ) {
    final RankBadge prev = fromGoldenCoins(prevGoldenCoins);
    final RankBadge next = fromGoldenCoins(newGoldenCoins);
    if (next.index > prev.index) return next;
    return null;
  }
}

enum GameMode {
  classic,
  speedUp,
}

extension GameModeConfig on GameMode {
  String get label => switch (this) {
        GameMode.classic => 'Classic',
        GameMode.speedUp => 'Speed Up',
      };

  String get subtitle => switch (this) {
        GameMode.classic =>
          'Balanced 3D Sky Pillars With Well-Spaced Golden Coins',
        GameMode.speedUp =>
          'Speed Ramps Up Every Point + Dynamic Golden Coin Arcs',
      };

  double get pipeSpeed => switch (this) {
        GameMode.classic => 220.0,
        GameMode.speedUp => 212.0,
      };

  double get pipeGap => switch (this) {
        GameMode.classic => 152.0,
        GameMode.speedUp => 152.0,
      };

  double pipeSpeedFor(DifficultyLevel difficulty) =>
      pipeSpeed + difficulty.speedDelta;

  double pipeGapFor(DifficultyLevel difficulty) =>
      pipeGap + difficulty.gapDelta;

  double get pipeSpacing => switch (this) {
        GameMode.classic => 260.0,
        GameMode.speedUp => 264.0,
      };

  bool get coinsEnabled => true;

  bool get accelerates => switch (this) {
        GameMode.classic => false,
        GameMode.speedUp => true,
      };
}

enum BirdHeadgear {
  fedora,
  goggles,
  flameCrest,
  beanie,
  cyberVisor,
  cosmicHalo,
  royalCrown,
  phantomCowl,
  seraphHalo,
  prismTiara,
}

enum BirdRarity {
  common,
  rare,
  epic,
  legendary,
}

extension BirdRarityConfig on BirdRarity {
  String get label => switch (this) {
        BirdRarity.common => 'Common',
        BirdRarity.rare => 'Rare',
        BirdRarity.epic => 'Epic',
        BirdRarity.legendary => 'Legendary',
      };

  Color get color => switch (this) {
        BirdRarity.common => const Color(0xFF475569),
        BirdRarity.rare => const Color(0xFF0369A1),
        BirdRarity.epic => const Color(0xFF7E22CE),
        BirdRarity.legendary => const Color(0xFFB45309),
      };

  Color get bgColor => switch (this) {
        BirdRarity.common => const Color(0xFFF1F5F9),
        BirdRarity.rare => const Color(0xFFE0F2FE),
        BirdRarity.epic => const Color(0xFFF3E8FF),
        BirdRarity.legendary => const Color(0xFFFEF3C7),
      };

  Color get borderColor => switch (this) {
        BirdRarity.common => const Color(0xFF94A3B8),
        BirdRarity.rare => const Color(0xFF38BDF8),
        BirdRarity.epic => const Color(0xFFC084FC),
        BirdRarity.legendary => const Color(0xFFF59E0B),
      };
}

enum BirdSkin {
  skyCap,
  solarAce,
  emeraldJet,
  auroraOwl,
  emberPhoenix,
  frostGlider,
  duneSwift,
  coralDiver,
  neonCyber,
  cosmicVoid,
}

extension BirdSkinConfig on BirdSkin {
  String get label => switch (this) {
        BirdSkin.skyCap => 'Sky Cap',
        BirdSkin.solarAce => 'Solar Ace',
        BirdSkin.emeraldJet => 'Emerald Jet',
        BirdSkin.auroraOwl => 'Aurora Owl',
        BirdSkin.emberPhoenix => 'Ember Phoenix',
        BirdSkin.frostGlider => 'Frost Penguin',
        BirdSkin.duneSwift => 'Dune Swift',
        BirdSkin.coralDiver => 'Coral Pelagic',
        BirdSkin.neonCyber => 'Neon Cyber',
        BirdSkin.cosmicVoid => 'Cosmic Void',
      };

  String get role => switch (this) {
        BirdSkin.skyCap => 'Balanced All-Rounder',
        BirdSkin.solarAce => 'Canyon Thermal Glider',
        BirdSkin.emeraldJet => 'Canopy Turbo Dart',
        BirdSkin.auroraOwl => 'Polar Coin Seeker',
        BirdSkin.emberPhoenix => 'Solar Firebird',
        BirdSkin.frostGlider => 'Arctic Wind Stabilizer',
        BirdSkin.duneSwift => 'Desert Micro-Sprinter',
        BirdSkin.coralDiver => 'Abyssal Buoyant Flyer',
        BirdSkin.neonCyber => 'Coin Overdrive Drone',
        BirdSkin.cosmicVoid => 'Apex Starlight Champion',
      };

  BirdRarity get rarity => switch (this) {
        BirdSkin.skyCap => BirdRarity.common,
        BirdSkin.solarAce => BirdRarity.common,
        BirdSkin.emeraldJet => BirdRarity.common,
        BirdSkin.auroraOwl => BirdRarity.rare,
        BirdSkin.emberPhoenix => BirdRarity.rare,
        BirdSkin.frostGlider => BirdRarity.rare,
        BirdSkin.duneSwift => BirdRarity.epic,
        BirdSkin.coralDiver => BirdRarity.epic,
        BirdSkin.neonCyber => BirdRarity.legendary,
        BirdSkin.cosmicVoid => BirdRarity.legendary,
      };

  String get capabilitySummary => switch (this) {
        BirdSkin.skyCap =>
          'Steady Lift & Crisp Control Across Calm Valley Winds',
        BirdSkin.solarAce =>
          'Low-Gravity Glide & +8% Lift To Master Deep Canyons',
        BirdSkin.emeraldJet =>
          '+12% Cruise Speed & 10% Slimmer Frame For Tight Gates',
        BirdSkin.auroraOwl =>
          '1.55x Wide Coin Magnet & 0.92x Smooth Polar Glide',
        BirdSkin.emberPhoenix =>
          '+6% Flap Lift, +4% Speed & 0.96x Agile Blaze Frame',
        BirdSkin.frostGlider =>
          'Heavy Wind-Cutting Stability, +8% Lift & 1.20x Magnet',
        BirdSkin.duneSwift =>
          'Smallest Hitbox (0.84x) & Crisp Micro-Tap Agility',
        BirdSkin.coralDiver =>
          '0.80x Ultra-Buoyant Float, 1.35x Magnet & 0.90x Hull',
        BirdSkin.neonCyber =>
          '+10% Overdrive Speed, 1.35x Magnet & 0.88x Precision Hull',
        BirdSkin.cosmicVoid =>
          'Apex Stats: 0.86x Glide, 0.86x Hitbox & 1.50x Coin Magnet',
      };

  int get homeBiomeIndex => index;

  String get homeBiomeName => GameMap.biomeNames[homeBiomeIndex];

  int get diamondPrice => switch (this) {
        BirdSkin.skyCap => 0,
        BirdSkin.solarAce => 40,
        BirdSkin.emeraldJet => 75,
        BirdSkin.auroraOwl => 140,
        BirdSkin.emberPhoenix => 220,
        BirdSkin.frostGlider => 310,
        BirdSkin.duneSwift => 460,
        BirdSkin.coralDiver => 620,
        BirdSkin.neonCyber => 980,
        BirdSkin.cosmicVoid => 1350,
      };

  double get gravityScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 0.88,
        BirdSkin.emeraldJet => 1.05,
        BirdSkin.auroraOwl => 0.92,
        BirdSkin.emberPhoenix => 1.02,
        BirdSkin.frostGlider => 1.06,
        BirdSkin.duneSwift => 0.94,
        BirdSkin.coralDiver => 0.80,
        BirdSkin.neonCyber => 0.96,
        BirdSkin.cosmicVoid => 0.86,
      };

  double get flapScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 1.08,
        BirdSkin.emeraldJet => 1.04,
        BirdSkin.auroraOwl => 1.02,
        BirdSkin.emberPhoenix => 1.06,
        BirdSkin.frostGlider => 1.08,
        BirdSkin.duneSwift => 0.95,
        BirdSkin.coralDiver => 0.96,
        BirdSkin.neonCyber => 1.02,
        BirdSkin.cosmicVoid => 1.04,
      };

  double get speedScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 1.0,
        BirdSkin.emeraldJet => 1.12,
        BirdSkin.auroraOwl => 1.0,
        BirdSkin.emberPhoenix => 1.04,
        BirdSkin.frostGlider => 0.98,
        BirdSkin.duneSwift => 1.08,
        BirdSkin.coralDiver => 0.98,
        BirdSkin.neonCyber => 1.10,
        BirdSkin.cosmicVoid => 1.08,
      };

  double get hitRadiusScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 0.96,
        BirdSkin.emeraldJet => 0.90,
        BirdSkin.auroraOwl => 0.95,
        BirdSkin.emberPhoenix => 0.96,
        BirdSkin.frostGlider => 0.94,
        BirdSkin.duneSwift => 0.84,
        BirdSkin.coralDiver => 0.90,
        BirdSkin.neonCyber => 0.88,
        BirdSkin.cosmicVoid => 0.86,
      };

  double get coinMagnetScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 1.10,
        BirdSkin.emeraldJet => 1.05,
        BirdSkin.auroraOwl => 1.55,
        BirdSkin.emberPhoenix => 1.15,
        BirdSkin.frostGlider => 1.20,
        BirdSkin.duneSwift => 1.20,
        BirdSkin.coralDiver => 1.35,
        BirdSkin.neonCyber => 1.35,
        BirdSkin.cosmicVoid => 1.50,
      };

  double get pitchScale => switch (this) {
        BirdSkin.skyCap => 1.0,
        BirdSkin.solarAce => 0.90,
        BirdSkin.emeraldJet => 1.12,
        BirdSkin.auroraOwl => 0.95,
        BirdSkin.emberPhoenix => 0.86,
        BirdSkin.frostGlider => 0.92,
        BirdSkin.duneSwift => 1.18,
        BirdSkin.coralDiver => 1.04,
        BirdSkin.neonCyber => 1.22,
        BirdSkin.cosmicVoid => 1.08,
      };

  BirdHeadgear get headgear => switch (this) {
        BirdSkin.skyCap => BirdHeadgear.fedora,
        BirdSkin.solarAce => BirdHeadgear.fedora,
        BirdSkin.emeraldJet => BirdHeadgear.fedora,
        BirdSkin.auroraOwl => BirdHeadgear.goggles,
        BirdSkin.emberPhoenix => BirdHeadgear.flameCrest,
        BirdSkin.frostGlider => BirdHeadgear.beanie,
        BirdSkin.duneSwift => BirdHeadgear.goggles,
        BirdSkin.coralDiver => BirdHeadgear.goggles,
        BirdSkin.neonCyber => BirdHeadgear.cyberVisor,
        BirdSkin.cosmicVoid => BirdHeadgear.cosmicHalo,
      };

  Color get primaryLight => switch (this) {
        BirdSkin.skyCap => const Color(0xFFA8ECFF),
        BirdSkin.solarAce => const Color(0xFFFFF099),
        BirdSkin.emeraldJet => const Color(0xFFA7F3D0),
        BirdSkin.auroraOwl => const Color(0xFFC7D2FE),
        BirdSkin.emberPhoenix => const Color(0xFFFED7AA),
        BirdSkin.frostGlider => const Color(0xFFF0F9FF),
        BirdSkin.duneSwift => const Color(0xFFFEF3C7),
        BirdSkin.coralDiver => const Color(0xFFCCFBF1),
        BirdSkin.neonCyber => const Color(0xFFF5D0FE),
        BirdSkin.cosmicVoid => const Color(0xFFE9D5FF),
      };

  Color get primaryMid => switch (this) {
        BirdSkin.skyCap => const Color(0xFF42C2FA),
        BirdSkin.solarAce => const Color(0xFFF59E0B),
        BirdSkin.emeraldJet => const Color(0xFF10B981),
        BirdSkin.auroraOwl => const Color(0xFF6366F1),
        BirdSkin.emberPhoenix => const Color(0xFFEF4444),
        BirdSkin.frostGlider => const Color(0xFF38BDF8),
        BirdSkin.duneSwift => const Color(0xFFD97706),
        BirdSkin.coralDiver => const Color(0xFF14B8A6),
        BirdSkin.neonCyber => const Color(0xFFD946EF),
        BirdSkin.cosmicVoid => const Color(0xFF8B5CF6),
      };

  Color get primaryDark => switch (this) {
        BirdSkin.skyCap => const Color(0xFF177BB8),
        BirdSkin.solarAce => const Color(0xFFB45309),
        BirdSkin.emeraldJet => const Color(0xFF047857),
        BirdSkin.auroraOwl => const Color(0xFF312E81),
        BirdSkin.emberPhoenix => const Color(0xFF991B1B),
        BirdSkin.frostGlider => const Color(0xFF0369A1),
        BirdSkin.duneSwift => const Color(0xFF78350F),
        BirdSkin.coralDiver => const Color(0xFF0F766E),
        BirdSkin.neonCyber => const Color(0xFF701A75),
        BirdSkin.cosmicVoid => const Color(0xFF3B0764),
      };

  Color get hatCrown => switch (this) {
        BirdSkin.skyCap => const Color(0xFFA8703C),
        BirdSkin.solarAce => const Color(0xFF334155),
        BirdSkin.emeraldJet => const Color(0xFFB91C1C),
        BirdSkin.auroraOwl => const Color(0xFF14B8A6),
        BirdSkin.emberPhoenix => const Color(0xFFF59E0B),
        BirdSkin.frostGlider => const Color(0xFFEC4899),
        BirdSkin.duneSwift => const Color(0xFF06B6D4),
        BirdSkin.coralDiver => const Color(0xFFF43F5E),
        BirdSkin.neonCyber => const Color(0xFF22D3EE),
        BirdSkin.cosmicVoid => const Color(0xFFFDE047),
      };

  Color get hatShade => switch (this) {
        BirdSkin.skyCap => const Color(0xFF6B411C),
        BirdSkin.solarAce => const Color(0xFF1E293B),
        BirdSkin.emeraldJet => const Color(0xFF7F1D1D),
        BirdSkin.auroraOwl => const Color(0xFF0F766E),
        BirdSkin.emberPhoenix => const Color(0xFFB45309),
        BirdSkin.frostGlider => const Color(0xFF9D174D),
        BirdSkin.duneSwift => const Color(0xFF0E7490),
        BirdSkin.coralDiver => const Color(0xFF9F1239),
        BirdSkin.neonCyber => const Color(0xFF0E7490),
        BirdSkin.cosmicVoid => const Color(0xFFCA8A04),
      };

  Color get accentGlow => switch (this) {
        BirdSkin.skyCap => const Color(0xFF56C8FA),
        BirdSkin.solarAce => const Color(0xFFFBBF24),
        BirdSkin.emeraldJet => const Color(0xFF34D399),
        BirdSkin.auroraOwl => const Color(0xFF2DD4BF),
        BirdSkin.emberPhoenix => const Color(0xFFFB923C),
        BirdSkin.frostGlider => const Color(0xFFBAE6FD),
        BirdSkin.duneSwift => const Color(0xFFFDE68A),
        BirdSkin.coralDiver => const Color(0xFF5EEAD4),
        BirdSkin.neonCyber => const Color(0xFF22D3EE),
        BirdSkin.cosmicVoid => const Color(0xFFC084FC),
      };
}

enum PremiumBirdSkin {
  royalSovereign,
  shadowPhantom,
  heartSeraph,
  prismaticApex,
}

extension PremiumBirdSkinConfig on PremiumBirdSkin {
  String get label => switch (this) {
        PremiumBirdSkin.royalSovereign => 'Royal Sovereign',
        PremiumBirdSkin.shadowPhantom => 'Shadow Phantom',
        PremiumBirdSkin.heartSeraph => 'Solar Seraph',
        PremiumBirdSkin.prismaticApex => 'Prismatic Apex',
      };

  String get role => switch (this) {
        PremiumBirdSkin.royalSovereign => 'Gilded Sky Guardian',
        PremiumBirdSkin.shadowPhantom => 'Stealth Precision Flyer',
        PremiumBirdSkin.heartSeraph => 'Radiant Coin Harvester',
        PremiumBirdSkin.prismaticApex => 'Diamond Prism Champion',
      };

  String get capabilitySummary => switch (this) {
        PremiumBirdSkin.royalSovereign =>
          '0.96x Smooth Glide, 1.25x Coin Magnet, -6% Hitbox & +4% Lift',
        PremiumBirdSkin.shadowPhantom =>
          '-14% Precision Hitbox (0.86x), +8% Speed & 1.25x Coin Magnet',
        PremiumBirdSkin.heartSeraph =>
          '1.60x Coin Magnet, 0.90x Glide, +4% Lift & -10% Precision Hitbox',
        PremiumBirdSkin.prismaticApex =>
          '0.84x Feather Glide, -15% Hitbox, +6% Speed & 1.45x Coin Magnet',
      };

  List<String> get modifierBadges => switch (this) {
        PremiumBirdSkin.royalSovereign => const <String>[
            '+4% Lift',
            '0.96x Glide',
            '1.25x Magnet',
            '-6% Hitbox',
          ],
        PremiumBirdSkin.shadowPhantom => const <String>[
            '-14% Hitbox',
            '+8% Speed',
            '0.94x Glide',
            '1.25x Magnet',
          ],
        PremiumBirdSkin.heartSeraph => const <String>[
            '1.60x Magnet',
            '0.90x Glide',
            '+4% Lift',
            '-10% Hitbox',
          ],
        PremiumBirdSkin.prismaticApex => const <String>[
            '0.84x Glide',
            '-15% Hitbox',
            '+6% Speed',
            '1.45x Magnet',
          ],
      };

  BirdRarity get rarity => switch (this) {
        PremiumBirdSkin.royalSovereign => BirdRarity.epic,
        PremiumBirdSkin.shadowPhantom => BirdRarity.epic,
        PremiumBirdSkin.heartSeraph => BirdRarity.legendary,
        PremiumBirdSkin.prismaticApex => BirdRarity.legendary,
      };

  int get diamondPrice => switch (this) {
        PremiumBirdSkin.royalSovereign => 750,
        PremiumBirdSkin.shadowPhantom => 880,
        PremiumBirdSkin.heartSeraph => 1550,
        PremiumBirdSkin.prismaticApex => 2100,
      };

  double get gravityScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 0.96,
        PremiumBirdSkin.shadowPhantom => 0.94,
        PremiumBirdSkin.heartSeraph => 0.90,
        PremiumBirdSkin.prismaticApex => 0.84,
      };

  double get flapScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 1.04,
        PremiumBirdSkin.shadowPhantom => 1.02,
        PremiumBirdSkin.heartSeraph => 1.04,
        PremiumBirdSkin.prismaticApex => 1.05,
      };

  double get speedScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 1.0,
        PremiumBirdSkin.shadowPhantom => 1.08,
        PremiumBirdSkin.heartSeraph => 1.02,
        PremiumBirdSkin.prismaticApex => 1.06,
      };

  double get hitRadiusScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 0.94,
        PremiumBirdSkin.shadowPhantom => 0.86,
        PremiumBirdSkin.heartSeraph => 0.90,
        PremiumBirdSkin.prismaticApex => 0.85,
      };

  double get coinMagnetScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 1.25,
        PremiumBirdSkin.shadowPhantom => 1.25,
        PremiumBirdSkin.heartSeraph => 1.60,
        PremiumBirdSkin.prismaticApex => 1.45,
      };

  double get pitchScale => switch (this) {
        PremiumBirdSkin.royalSovereign => 0.96,
        PremiumBirdSkin.shadowPhantom => 1.14,
        PremiumBirdSkin.heartSeraph => 1.06,
        PremiumBirdSkin.prismaticApex => 1.10,
      };

  BirdHeadgear get headgear => switch (this) {
        PremiumBirdSkin.royalSovereign => BirdHeadgear.royalCrown,
        PremiumBirdSkin.shadowPhantom => BirdHeadgear.phantomCowl,
        PremiumBirdSkin.heartSeraph => BirdHeadgear.seraphHalo,
        PremiumBirdSkin.prismaticApex => BirdHeadgear.prismTiara,
      };

  Color get primaryLight => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFFFEF08A),
        PremiumBirdSkin.shadowPhantom => const Color(0xFFDDD6FE),
        PremiumBirdSkin.heartSeraph => const Color(0xFFFFE4E6),
        PremiumBirdSkin.prismaticApex => const Color(0xFFCFFAFE),
      };

  Color get primaryMid => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFFF59E0B),
        PremiumBirdSkin.shadowPhantom => const Color(0xFF6D28D9),
        PremiumBirdSkin.heartSeraph => const Color(0xFFFB7185),
        PremiumBirdSkin.prismaticApex => const Color(0xFF06B6D4),
      };

  Color get primaryDark => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFF92400E),
        PremiumBirdSkin.shadowPhantom => const Color(0xFF1E1B4B),
        PremiumBirdSkin.heartSeraph => const Color(0xFF9F1239),
        PremiumBirdSkin.prismaticApex => const Color(0xFF164E63),
      };

  Color get hatCrown => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFFFDE047),
        PremiumBirdSkin.shadowPhantom => const Color(0xFFF43F5E),
        PremiumBirdSkin.heartSeraph => const Color(0xFFFDE047),
        PremiumBirdSkin.prismaticApex => const Color(0xFF67E8F9),
      };

  Color get hatShade => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFFB45309),
        PremiumBirdSkin.shadowPhantom => const Color(0xFF0F172A),
        PremiumBirdSkin.heartSeraph => const Color(0xFFE11D48),
        PremiumBirdSkin.prismaticApex => const Color(0xFF0E7490),
      };

  Color get accentGlow => switch (this) {
        PremiumBirdSkin.royalSovereign => const Color(0xFFFBBF24),
        PremiumBirdSkin.shadowPhantom => const Color(0xFFA855F7),
        PremiumBirdSkin.heartSeraph => const Color(0xFFFDA4AF),
        PremiumBirdSkin.prismaticApex => const Color(0xFF22D3EE),
      };
}

class ActiveBirdProfile {
  const ActiveBirdProfile({
    required this.label,
    required this.role,
    required this.capabilitySummary,
    required this.gravityScale,
    required this.flapScale,
    required this.speedScale,
    required this.hitRadiusScale,
    required this.coinMagnetScale,
    required this.pitchScale,
    required this.headgear,
    required this.primaryLight,
    required this.primaryMid,
    required this.primaryDark,
    required this.hatCrown,
    required this.hatShade,
    required this.accentGlow,
    this.upgradeLevel = 0,
  });

  factory ActiveBirdProfile.fromBird(BirdSkin bird) => ActiveBirdProfile(
        label: bird.label,
        role: bird.role,
        capabilitySummary: bird.capabilitySummary,
        gravityScale: bird.gravityScale,
        flapScale: bird.flapScale,
        speedScale: bird.speedScale,
        hitRadiusScale: bird.hitRadiusScale,
        coinMagnetScale: bird.coinMagnetScale,
        pitchScale: bird.pitchScale,
        headgear: bird.headgear,
        primaryLight: bird.primaryLight,
        primaryMid: bird.primaryMid,
        primaryDark: bird.primaryDark,
        hatCrown: bird.hatCrown,
        hatShade: bird.hatShade,
        accentGlow: bird.accentGlow,
      );

  factory ActiveBirdProfile.fromPremium(PremiumBirdSkin skin) =>
      ActiveBirdProfile(
        label: skin.label,
        role: skin.role,
        capabilitySummary: skin.capabilitySummary,
        gravityScale: skin.gravityScale,
        flapScale: skin.flapScale,
        speedScale: skin.speedScale,
        hitRadiusScale: skin.hitRadiusScale,
        coinMagnetScale: skin.coinMagnetScale,
        pitchScale: skin.pitchScale,
        headgear: skin.headgear,
        primaryLight: skin.primaryLight,
        primaryMid: skin.primaryMid,
        primaryDark: skin.primaryDark,
        hatCrown: skin.hatCrown,
        hatShade: skin.hatShade,
        accentGlow: skin.accentGlow,
      );

  factory ActiveBirdProfile.resolve(
    BirdSkin baseBird, [
    PremiumBirdSkin? premiumSkin,
    int upgradeLevel = 0,
  ]) {
    final ActiveBirdProfile base = premiumSkin != null
        ? ActiveBirdProfile.fromPremium(premiumSkin)
        : ActiveBirdProfile.fromBird(baseBird);
    final int clampedUpgrade = upgradeLevel.clamp(0, 5);
    if (clampedUpgrade == 0) {
      return base;
    }

    final double nextGravityScale =
        (base.gravityScale - clampedUpgrade * 0.02).clamp(0.70, 1.25);
    final double nextFlapScale =
        (base.flapScale + clampedUpgrade * 0.015).clamp(0.85, 1.30);
    final double nextSpeedScale =
        (base.speedScale + clampedUpgrade * 0.02).clamp(0.85, 1.30);
    final double nextHitRadiusScale =
        (base.hitRadiusScale - clampedUpgrade * 0.02).clamp(0.72, 1.10);
    final double nextMagnetScale =
        (base.coinMagnetScale + clampedUpgrade * 0.10).clamp(1.0, 2.35);

    return ActiveBirdProfile(
      label: base.label,
      role: base.role,
      capabilitySummary: base.capabilitySummary,
      gravityScale: nextGravityScale,
      flapScale: nextFlapScale,
      speedScale: nextSpeedScale,
      hitRadiusScale: nextHitRadiusScale,
      coinMagnetScale: nextMagnetScale,
      pitchScale: base.pitchScale,
      headgear: base.headgear,
      primaryLight: base.primaryLight,
      primaryMid: base.primaryMid,
      primaryDark: base.primaryDark,
      hatCrown: base.hatCrown,
      hatShade: base.hatShade,
      accentGlow: base.accentGlow,
      upgradeLevel: clampedUpgrade,
    );
  }

  final String label;
  final String role;
  final String capabilitySummary;
  final double gravityScale;
  final double flapScale;
  final double speedScale;
  final double hitRadiusScale;
  final double coinMagnetScale;
  final double pitchScale;
  final BirdHeadgear headgear;
  final Color primaryLight;
  final Color primaryMid;
  final Color primaryDark;
  final Color hatCrown;
  final Color hatShade;
  final Color accentGlow;
  final int upgradeLevel;
}

enum ObstacleKind {
  emeraldCylinder,
  hoverPropellerGate,
  beaconTower,
  crystalSpire,
  teslaCoil,
  skyDrone,
}

enum CelestialTheme {
  dayNightCycle,
  goldenSunset,
  mintDaylight,
  auroraNight,
  volcanicEclipse,
  glacierSun,
  desertMirage,
  abyssGlow,
  neonGridMoon,
  cosmicNebula,
}

enum TerrainStyle {
  rollingHills,
  alpinePeaks,
  canyonMesas,
  pineRidges,
  sandDunes,
  volcanicCaldera,
  coralArches,
  cyberSkyline,
  floatingIslands,
  pyramidMonoliths,
}

extension TerrainStyleMeta on TerrainStyle {
  String get label => switch (this) {
        TerrainStyle.rollingHills => 'Rolling Hills',
        TerrainStyle.alpinePeaks => 'Alpine Peaks',
        TerrainStyle.canyonMesas => 'Mesa Cliffs',
        TerrainStyle.pineRidges => 'Pine Ridges',
        TerrainStyle.sandDunes => 'Dune Waves',
        TerrainStyle.volcanicCaldera => 'Caldera Crags',
        TerrainStyle.coralArches => 'Coral Arches',
        TerrainStyle.cyberSkyline => 'Cyber Towers',
        TerrainStyle.floatingIslands => 'Sky Islands',
        TerrainStyle.pyramidMonoliths => 'Temple Ruins',
      };
}

enum AtmosphereKind {
  sunlitSparkles,
  driftingPetals,
  rainShowers,
  snowfall,
  volcanicEmbers,
  fireflies,
  abyssBubbles,
  sandHaze,
  neonDataRain,
  meteorShower,
}

extension AtmosphereKindMeta on AtmosphereKind {
  String get label => switch (this) {
        AtmosphereKind.sunlitSparkles => 'Sunlit Air',
        AtmosphereKind.driftingPetals => 'Petal Breeze',
        AtmosphereKind.rainShowers => 'Sky Rain',
        AtmosphereKind.snowfall => 'Snowfall',
        AtmosphereKind.volcanicEmbers => 'Ember Plumes',
        AtmosphereKind.fireflies => 'Fireflies',
        AtmosphereKind.abyssBubbles => 'Sea Bubbles',
        AtmosphereKind.sandHaze => 'Sand Mist',
        AtmosphereKind.neonDataRain => 'Neon Pulse',
        AtmosphereKind.meteorShower => 'Meteors',
      };
}

enum GroundPattern {
  classicTurf,
  canyonBricks,
  mossCobble,
  frostedIce,
  duneRipples,
  basaltPlates,
  coralBed,
  cyberCircuit,
}

class _BiomeBlueprint {
  const _BiomeBlueprint({
    required this.name,
    required this.recommendedBird,
    required this.celestialTheme,
    required this.gravityScale,
    required this.speedScale,
    required this.gapDelta,
    required this.baseStarIntensity,
    required this.skyColors,
    required this.hillBack,
    required this.hillFront,
    required this.cloudHalo,
    required this.cloudFill,
    required this.grassBright,
    required this.grassShadow,
    required this.soilTop,
    required this.soilMid,
    required this.soilBottom,
    required this.soilPebble,
    required this.pillarGradient,
    required this.pillarSideShadow,
    required this.pillarRim,
    required this.pillarBorder,
    required this.swatchPrimary,
    required this.swatchSecondary,
    required this.stageNames,
    required this.stageFlavor,
  });

  final String name;
  final BirdSkin recommendedBird;
  final CelestialTheme celestialTheme;
  final double gravityScale;
  final double speedScale;
  final double gapDelta;
  final double baseStarIntensity;
  final List<Color> skyColors;
  final Color hillBack;
  final Color hillFront;
  final Color cloudHalo;
  final Color cloudFill;
  final Color grassBright;
  final Color grassShadow;
  final Color soilTop;
  final Color soilMid;
  final Color soilBottom;
  final Color soilPebble;
  final List<Color> pillarGradient;
  final Color pillarSideShadow;
  final Color pillarRim;
  final Color pillarBorder;
  final Color swatchPrimary;
  final Color swatchSecondary;
  final List<String> stageNames;
  final List<String> stageFlavor;
}

enum MapTier {
  bronze,
  silver,
  gold,
  diamond,
  platinum,
}

extension MapTierConfig on MapTier {
  String get label => switch (this) {
        MapTier.bronze => 'Stages 1 – 20',
        MapTier.silver => 'Stages 21 – 40',
        MapTier.gold => 'Stages 41 – 60',
        MapTier.diamond => 'Stages 61 – 80',
        MapTier.platinum => 'Stages 81 – 100',
      };

  String get shortLabel => switch (this) {
        MapTier.bronze => 'Stages 1–20',
        MapTier.silver => 'Stages 21–40',
        MapTier.gold => 'Stages 41–60',
        MapTier.diamond => 'Stages 61–80',
        MapTier.platinum => 'Stages 81–100',
      };

  String get stageRange => switch (this) {
        MapTier.bronze => '1 – 20',
        MapTier.silver => '21 – 40',
        MapTier.gold => '41 – 60',
        MapTier.diamond => '61 – 80',
        MapTier.platinum => '81 – 100',
      };

  Color get color => switch (this) {
        MapTier.bronze => const Color(0xFFB45309),
        MapTier.silver => const Color(0xFF475569),
        MapTier.gold => const Color(0xFFD97706),
        MapTier.diamond => const Color(0xFF0284C7),
        MapTier.platinum => const Color(0xFF334155),
      };

  Color get bgColor => switch (this) {
        MapTier.bronze => const Color(0xFFFEF3C7),
        MapTier.silver => const Color(0xFFF1F5F9),
        MapTier.gold => const Color(0xFFFEF9C3),
        MapTier.diamond => const Color(0xFFE0F2FE),
        MapTier.platinum => const Color(0xFFF8FAFC),
      };

  Color get borderColor => switch (this) {
        MapTier.bronze => const Color(0xFFD97706),
        MapTier.silver => const Color(0xFF94A3B8),
        MapTier.gold => const Color(0xFFF59E0B),
        MapTier.diamond => const Color(0xFF38BDF8),
        MapTier.platinum => const Color(0xFF94A3B8),
      };
}

class GameMap {
  const GameMap._({
    required this.id,
    required this.index,
    required this.stageNumber,
    required this.biomeIndex,
    required this.biomeName,
    required this.mapTier,
    required this.label,
    required this.description,
    required this.traitLabel,
    required this.diamondPrice,
    required this.recommendedBird,
    required this.gravityScale,
    required this.speedScale,
    required this.gapDelta,
    required this.swatchPrimary,
    required this.swatchSecondary,
    required this.celestialTheme,
    required this.celestialX,
    required this.celestialY,
    required this.celestialScale,
    required this.hasRainbow,
    required this.hasAurora,
    required this.hasRingedPlanet,
    required this.terrainStyle,
    required this.atmosphereKind,
    required this.groundPattern,
    required this.obstacleMix,
    required this.skyBaseColors,
    required this.hillBack,
    required this.hillFront,
    required this.cloudHalo,
    required this.cloudFill,
    required this.grassBright,
    required this.grassShadow,
    required this.soilTop,
    required this.soilMid,
    required this.soilBottom,
    required this.soilPebble,
    required this.primaryPillarGradient,
    required this.primaryPillarSideShadow,
    required this.primaryPillarRim,
    required this.primaryPillarBorder,
    required this.baseStarIntensity,
  });

  final String id;
  final int index;
  final int stageNumber;
  final int biomeIndex;
  final String biomeName;
  final MapTier mapTier;
  final String label;
  final String description;
  final String traitLabel;
  final int diamondPrice;
  final BirdSkin recommendedBird;
  final double gravityScale;
  final double speedScale;
  final double gapDelta;
  final Color swatchPrimary;
  final Color swatchSecondary;
  final CelestialTheme celestialTheme;
  final double celestialX;
  final double celestialY;
  final double celestialScale;
  final bool hasRainbow;
  final bool hasAurora;
  final bool hasRingedPlanet;
  final TerrainStyle terrainStyle;
  final AtmosphereKind atmosphereKind;
  final GroundPattern groundPattern;
  final List<ObstacleKind> obstacleMix;
  final List<Color> skyBaseColors;
  final Color hillBack;
  final Color hillFront;
  final Color cloudHalo;
  final Color cloudFill;
  final Color grassBright;
  final Color grassShadow;
  final Color soilTop;
  final Color soilMid;
  final Color soilBottom;
  final Color soilPebble;
  final List<Color> primaryPillarGradient;
  final Color primaryPillarSideShadow;
  final Color primaryPillarRim;
  final Color primaryPillarBorder;
  final double baseStarIntensity;

  String get name => id;

  static const List<String> biomeNames = <String>[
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

  static final List<GameMap> values = _buildAllMaps();

  static GameMap get skyPastel => values[0];
  static GameMap get sunsetCanyon => values[10];
  static GameMap get emeraldForest => values[20];
  static GameMap get midnightAurora => values[30];
  static GameMap get volcanicEmber => values[40];

  static GameMap? byId(String id) {
    for (final GameMap m in values) {
      if (m.id == id) return m;
    }
    return null;
  }

  static MapTier mapTierForIndex(int idx) {
    if (idx < 20) return MapTier.bronze;
    if (idx < 40) return MapTier.silver;
    if (idx < 60) return MapTier.gold;
    if (idx < 80) return MapTier.diamond;
    return MapTier.platinum;
  }

  static int diamondPriceForIndex(int idx) {
    if (idx <= 0) return 0;
    if (idx < 20) return 25 + (idx - 1) * 10;
    if (idx < 40) return 300 + (idx - 20) * 25;
    if (idx < 60) return 950 + (idx - 40) * 55;
    if (idx < 80) return 2400 + (idx - 60) * 110;
    return 5200 + (idx - 80) * 200;
  }

  static Color _shiftHslColor(
    Color c,
    double hueDelta, [
    double satDelta = 0.0,
    double lightDelta = 0.0,
    double minSat = 0.0,
  ]) {
    final double rn = c.r;
    final double gn = c.g;
    final double bn = c.b;
    final double maxC = math.max(rn, math.max(gn, bn));
    final double minC = math.min(rn, math.min(gn, bn));
    final double l = (maxC + minC) * 0.5;
    double h = 0.0;
    double s = 0.0;
    if (maxC != minC) {
      final double d = maxC - minC;
      s = l > 0.5 ? d / (2.0 - maxC - minC) : d / (maxC + minC);
      if (maxC == rn) {
        h = (gn - bn) / d + (gn < bn ? 6.0 : 0.0);
      } else if (maxC == gn) {
        h = (bn - rn) / d + 2.0;
      } else {
        h = (rn - gn) / d + 4.0;
      }
      h *= 60.0;
    }

    final double nh = ((h + hueDelta) % 360.0 + 360.0) % 360.0;
    final double ns = (s + satDelta).clamp(minSat, 0.96);
    final double nl = (l + lightDelta).clamp(0.05, 0.95);

    if (ns <= 0.0001) {
      final int v = (nl * 255).round().clamp(0, 255);
      return Color.fromARGB(255, v, v, v);
    }
    final double hn = nh / 360.0;
    final double q = nl < 0.5 ? nl * (1.0 + ns) : nl + ns - nl * ns;
    final double p = 2.0 * nl - q;
    double hue2rgb(double t) {
      double tn = t;
      if (tn < 0.0) tn += 1.0;
      if (tn > 1.0) tn -= 1.0;
      if (tn < 1.0 / 6.0) return p + (q - p) * 6.0 * tn;
      if (tn < 1.0 / 2.0) return q;
      if (tn < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - tn) * 6.0;
      return p;
    }

    return Color.fromARGB(
      255,
      (hue2rgb(hn + 1.0 / 3.0) * 255).round().clamp(0, 255),
      (hue2rgb(hn) * 255).round().clamp(0, 255),
      (hue2rgb(hn - 1.0 / 3.0) * 255).round().clamp(0, 255),
    );
  }

  static List<GameMap> _buildAllMaps() {
    const Map<int, String> legacyIds = <int, String>{
      0: 'skyPastel',
      10: 'sunsetCanyon',
      20: 'emeraldForest',
      30: 'midnightAurora',
      40: 'volcanicEmber',
    };

    const List<List<ObstacleKind>> obstacleMixes = <List<ObstacleKind>>[
      [ObstacleKind.emeraldCylinder, ObstacleKind.crystalSpire, ObstacleKind.hoverPropellerGate, ObstacleKind.skyDrone, ObstacleKind.teslaCoil, ObstacleKind.beaconTower],
      [ObstacleKind.crystalSpire, ObstacleKind.crystalSpire, ObstacleKind.emeraldCylinder, ObstacleKind.skyDrone, ObstacleKind.crystalSpire, ObstacleKind.beaconTower],
      [ObstacleKind.hoverPropellerGate, ObstacleKind.emeraldCylinder, ObstacleKind.hoverPropellerGate, ObstacleKind.beaconTower, ObstacleKind.skyDrone, ObstacleKind.hoverPropellerGate],
      [ObstacleKind.teslaCoil, ObstacleKind.beaconTower, ObstacleKind.teslaCoil, ObstacleKind.skyDrone, ObstacleKind.crystalSpire, ObstacleKind.teslaCoil],
      [ObstacleKind.skyDrone, ObstacleKind.emeraldCylinder, ObstacleKind.skyDrone, ObstacleKind.hoverPropellerGate, ObstacleKind.skyDrone, ObstacleKind.teslaCoil],
      [ObstacleKind.beaconTower, ObstacleKind.beaconTower, ObstacleKind.hoverPropellerGate, ObstacleKind.emeraldCylinder, ObstacleKind.teslaCoil, ObstacleKind.beaconTower],
      [ObstacleKind.crystalSpire, ObstacleKind.teslaCoil, ObstacleKind.skyDrone, ObstacleKind.crystalSpire, ObstacleKind.teslaCoil, ObstacleKind.hoverPropellerGate],
      [ObstacleKind.skyDrone, ObstacleKind.teslaCoil, ObstacleKind.crystalSpire, ObstacleKind.hoverPropellerGate, ObstacleKind.beaconTower, ObstacleKind.skyDrone],
    ];
    const List<int> terrainPerm = <int>[0, 3, 1, 7, 4, 8, 2, 9, 5, 6];
    const List<int> atmosPerm = <int>[0, 1, 5, 2, 9, 6, 3, 7, 4, 8];
    const List<int> celestialPerm = <int>[0, 2, 6, 1, 5, 8, 3, 7, 4, 9];
    const List<double> skyHueShifts = <double>[0, 26, -34, 52, -62, 84, -92, 118, -138, 164];
    const List<double> hillHueShifts = <double>[0, -28, 38, -54, 68, -82, 102, -118, 144, -156];
    const List<double> pillarHueShifts = <double>[0, 42, -48, 86, -96, 128, -134, 166, -172, 196];
    const List<double> skyLightShifts = <double>[0, 0.03, -0.05, 0.04, -0.08, 0.02, -0.10, 0.01, -0.12, -0.15];

    const List<_BiomeBlueprint> blueprints = <_BiomeBlueprint>[
      _BiomeBlueprint(
        name: 'Sunny Skylands',
        recommendedBird: BirdSkin.skyCap,
        celestialTheme: CelestialTheme.dayNightCycle,
        gravityScale: 1.0,
        speedScale: 1.0,
        gapDelta: 0.0,
        baseStarIntensity: 0.22,
        skyColors: [
          Color(0xFF56C8FA),
          Color(0xFF86DAFC),
          Color(0xFFBCEDFF),
          Color(0xFFE5F8FF),
        ],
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
        swatchPrimary: Color(0xFF56C8FA),
        swatchSecondary: Color(0xFFF5C3D3),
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
      ),
      _BiomeBlueprint(
        name: 'Sunset Canyons',
        recommendedBird: BirdSkin.solarAce,
        celestialTheme: CelestialTheme.goldenSunset,
        gravityScale: 1.06,
        speedScale: 1.03,
        gapDelta: 0.0,
        baseStarIntensity: 0.45,
        skyColors: [
          Color(0xFF7C3AED),
          Color(0xFFE1646B),
          Color(0xFFFB923C),
          Color(0xFFFDE68A),
        ],
        hillBack: Color(0xFFE07A5F),
        hillFront: Color(0xFFB5493A),
        cloudHalo: Color(0xFFFDBA74),
        cloudFill: Color(0xFFFFEDD5),
        grassBright: Color(0xFFF59E0B),
        grassShadow: Color(0xFFB45309),
        soilTop: Color(0xFF9A3412),
        soilMid: Color(0xFFD97706),
        soilBottom: Color(0xFF7C2D12),
        soilPebble: Color(0xFF431407),
        pillarGradient: [
          Color(0xFF9A3412),
          Color(0xFFEA580C),
          Color(0xFFFED7AA),
          Color(0xFFEA580C),
          Color(0xFF7C2D12),
        ],
        pillarSideShadow: Color(0xFF431407),
        pillarRim: Color(0xFFFDE68A),
        pillarBorder: Color(0xFF2A0C04),
        swatchPrimary: Color(0xFFFF7E5F),
        swatchSecondary: Color(0xFFFFD166),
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
      ),
      _BiomeBlueprint(
        name: 'Emerald Canopy',
        recommendedBird: BirdSkin.emeraldJet,
        celestialTheme: CelestialTheme.mintDaylight,
        gravityScale: 1.0,
        speedScale: 1.02,
        gapDelta: -6.0,
        baseStarIntensity: 0.14,
        skyColors: [
          Color(0xFF0EA5E9),
          Color(0xFF34D399),
          Color(0xFFA7F3D0),
          Color(0xFFECFDF5),
        ],
        hillBack: Color(0xFF6EE7B7),
        hillFront: Color(0xFF10B981),
        cloudHalo: Color(0xFFA7F3D0),
        cloudFill: Color(0xFFF0FDF4),
        grassBright: Color(0xFF10B981),
        grassShadow: Color(0xFF047857),
        soilTop: Color(0xFF5C4033),
        soilMid: Color(0xFF8B5E3C),
        soilBottom: Color(0xFF3E2723),
        soilPebble: Color(0xFF271812),
        pillarGradient: [
          Color(0xFF065F46),
          Color(0xFF059669),
          Color(0xFF6EE7B7),
          Color(0xFF059669),
          Color(0xFF064E3B),
        ],
        pillarSideShadow: Color(0xFF022C22),
        pillarRim: Color(0xFFA7F3D0),
        pillarBorder: Color(0xFF052E16),
        swatchPrimary: Color(0xFF10B981),
        swatchSecondary: Color(0xFFA7F3D0),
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
      ),
      _BiomeBlueprint(
        name: 'Aurora Night',
        recommendedBird: BirdSkin.auroraOwl,
        celestialTheme: CelestialTheme.auroraNight,
        gravityScale: 0.96,
        speedScale: 1.02,
        gapDelta: -2.0,
        baseStarIntensity: 1.0,
        skyColors: [
          Color(0xFF06081F),
          Color(0xFF151946),
          Color(0xFF271B5B),
          Color(0xFF3B1F6E),
        ],
        hillBack: Color(0xFF312E81),
        hillFront: Color(0xFF1E1B4B),
        cloudHalo: Color(0xFF4338CA),
        cloudFill: Color(0xFFC7D2FE),
        grassBright: Color(0xFF2DD4BF),
        grassShadow: Color(0xFF0F766E),
        soilTop: Color(0xFF312E81),
        soilMid: Color(0xFF4338CA),
        soilBottom: Color(0xFF1E1B4B),
        soilPebble: Color(0xFF6366F1),
        pillarGradient: [
          Color(0xFF115E59),
          Color(0xFF14B8A6),
          Color(0xFF99F6E4),
          Color(0xFF14B8A6),
          Color(0xFF134E4A),
        ],
        pillarSideShadow: Color(0xFF042F2E),
        pillarRim: Color(0xFF5EEAD4),
        pillarBorder: Color(0xFF082F49),
        swatchPrimary: Color(0xFF4F46E5),
        swatchSecondary: Color(0xFF2DD4BF),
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
      ),
      _BiomeBlueprint(
        name: 'Ember Peaks',
        recommendedBird: BirdSkin.emberPhoenix,
        celestialTheme: CelestialTheme.volcanicEclipse,
        gravityScale: 1.04,
        speedScale: 1.07,
        gapDelta: -4.0,
        baseStarIntensity: 0.65,
        skyColors: [
          Color(0xFF1E0A14),
          Color(0xFF6B1426),
          Color(0xFFC2410C),
          Color(0xFFFDBA74),
        ],
        hillBack: Color(0xFF581C2C),
        hillFront: Color(0xFF320E19),
        cloudHalo: Color(0xFF9A3412),
        cloudFill: Color(0xFFFED7AA),
        grassBright: Color(0xFFEA580C),
        grassShadow: Color(0xFF9A3412),
        soilTop: Color(0xFF3F1D2B),
        soilMid: Color(0xFF572638),
        soilBottom: Color(0xFF260E17),
        soilPebble: Color(0xFFFB923C),
        pillarGradient: [
          Color(0xFF3F1D2B),
          Color(0xFF7F1D1D),
          Color(0xFFFCA5A5),
          Color(0xFF7F1D1D),
          Color(0xFF270F1B),
        ],
        pillarSideShadow: Color(0xFF180810),
        pillarRim: Color(0xFFFDBA74),
        pillarBorder: Color(0xFF1F0910),
        swatchPrimary: Color(0xFFDC2626),
        swatchSecondary: Color(0xFFF97316),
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
      ),
      _BiomeBlueprint(
        name: 'Glacier Tundra',
        recommendedBird: BirdSkin.frostGlider,
        celestialTheme: CelestialTheme.glacierSun,
        gravityScale: 1.05,
        speedScale: 1.04,
        gapDelta: -4.0,
        baseStarIntensity: 0.35,
        skyColors: [
          Color(0xFF0284C7),
          Color(0xFF7DD3FC),
          Color(0xFFE0F2FE),
          Color(0xFFF8FAFC),
        ],
        hillBack: Color(0xFFBAE6FD),
        hillFront: Color(0xFF7DD3FC),
        cloudHalo: Color(0xFFE0F2FE),
        cloudFill: Color(0xFFFFFFFF),
        grassBright: Color(0xFF38BDF8),
        grassShadow: Color(0xFF0284C7),
        soilTop: Color(0xFF64748B),
        soilMid: Color(0xFF94A3B8),
        soilBottom: Color(0xFF334155),
        soilPebble: Color(0xFFE2E8F0),
        pillarGradient: [
          Color(0xFF075985),
          Color(0xFF0EA5E9),
          Color(0xFFE0F2FE),
          Color(0xFF0EA5E9),
          Color(0xFF0C4A6E),
        ],
        pillarSideShadow: Color(0xFF082F49),
        pillarRim: Color(0xFFF0F9FF),
        pillarBorder: Color(0xFF0F172A),
        swatchPrimary: Color(0xFF38BDF8),
        swatchSecondary: Color(0xFFE0F2FE),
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
      ),
      _BiomeBlueprint(
        name: 'Golden Dunes',
        recommendedBird: BirdSkin.duneSwift,
        celestialTheme: CelestialTheme.desertMirage,
        gravityScale: 1.0,
        speedScale: 1.06,
        gapDelta: -8.0,
        baseStarIntensity: 0.18,
        skyColors: [
          Color(0xFF0369A1),
          Color(0xFF38BDF8),
          Color(0xFFFDE68A),
          Color(0xFFFEF3C7),
        ],
        hillBack: Color(0xFFFCD34D),
        hillFront: Color(0xFFD97706),
        cloudHalo: Color(0xFFFDE68A),
        cloudFill: Color(0xFFFFFBEB),
        grassBright: Color(0xFFFBBF24),
        grassShadow: Color(0xFFB45309),
        soilTop: Color(0xFFB45309),
        soilMid: Color(0xFFF59E0B),
        soilBottom: Color(0xFF78350F),
        soilPebble: Color(0xFF451A03),
        pillarGradient: [
          Color(0xFF92400E),
          Color(0xFFD97706),
          Color(0xFFFEF3C7),
          Color(0xFFD97706),
          Color(0xFF78350F),
        ],
        pillarSideShadow: Color(0xFF451A03),
        pillarRim: Color(0xFFFDE68A),
        pillarBorder: Color(0xFF290E02),
        swatchPrimary: Color(0xFFF59E0B),
        swatchSecondary: Color(0xFFFEF3C7),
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
      ),
      _BiomeBlueprint(
        name: 'Coral Abyss',
        recommendedBird: BirdSkin.coralDiver,
        celestialTheme: CelestialTheme.abyssGlow,
        gravityScale: 1.10,
        speedScale: 0.98,
        gapDelta: -4.0,
        baseStarIntensity: 0.72,
        skyColors: [
          Color(0xFF042F2E),
          Color(0xFF0F766E),
          Color(0xFF14B8A6),
          Color(0xFF5EEAD4),
        ],
        hillBack: Color(0xFF0D9488),
        hillFront: Color(0xFF115E59),
        cloudHalo: Color(0xFF2DD4BF),
        cloudFill: Color(0xFF99F6E4),
        grassBright: Color(0xFFFB7185),
        grassShadow: Color(0xFFBE123C),
        soilTop: Color(0xFF0F766E),
        soilMid: Color(0xFF14B8A6),
        soilBottom: Color(0xFF042F2E),
        soilPebble: Color(0xFFFDE047),
        pillarGradient: [
          Color(0xFF881337),
          Color(0xFFE11D48),
          Color(0xFFFECDD3),
          Color(0xFFE11D48),
          Color(0xFF4C0519),
        ],
        pillarSideShadow: Color(0xFF4C0519),
        pillarRim: Color(0xFFFDA4AF),
        pillarBorder: Color(0xFF2D0310),
        swatchPrimary: Color(0xFF14B8A6),
        swatchSecondary: Color(0xFFFB7185),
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
      ),
      _BiomeBlueprint(
        name: 'Neon Skyline',
        recommendedBird: BirdSkin.neonCyber,
        celestialTheme: CelestialTheme.neonGridMoon,
        gravityScale: 1.02,
        speedScale: 1.10,
        gapDelta: -4.0,
        baseStarIntensity: 0.90,
        skyColors: [
          Color(0xFF0F0728),
          Color(0xFF3B0764),
          Color(0xFFA21CAF),
          Color(0xFFEC4899),
        ],
        hillBack: Color(0xFF4C1D95),
        hillFront: Color(0xFF1E1B4B),
        cloudHalo: Color(0xFFE879F9),
        cloudFill: Color(0xFFFAE8FF),
        grassBright: Color(0xFF22D3EE),
        grassShadow: Color(0xFF0891B2),
        soilTop: Color(0xFF1E1B4B),
        soilMid: Color(0xFF312E81),
        soilBottom: Color(0xFF09090B),
        soilPebble: Color(0xFFF472B6),
        pillarGradient: [
          Color(0xFF164E63),
          Color(0xFF06B6D4),
          Color(0xFFA5F3FC),
          Color(0xFF06B6D4),
          Color(0xFF083344),
        ],
        pillarSideShadow: Color(0xFF042F2E),
        pillarRim: Color(0xFF67E8F9),
        pillarBorder: Color(0xFF020617),
        swatchPrimary: Color(0xFFD946EF),
        swatchSecondary: Color(0xFF22D3EE),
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
      ),
      _BiomeBlueprint(
        name: 'Cosmic Void',
        recommendedBird: BirdSkin.cosmicVoid,
        celestialTheme: CelestialTheme.cosmicNebula,
        gravityScale: 0.95,
        speedScale: 1.12,
        gapDelta: -6.0,
        baseStarIntensity: 1.0,
        skyColors: [
          Color(0xFF02010A),
          Color(0xFF1E103C),
          Color(0xFF4C1D95),
          Color(0xFF7C3AED),
        ],
        hillBack: Color(0xFF2E1065),
        hillFront: Color(0xFF170B3B),
        cloudHalo: Color(0xFFA855F7),
        cloudFill: Color(0xFFF3E8FF),
        grassBright: Color(0xFFC084FC),
        grassShadow: Color(0xFF7E22CE),
        soilTop: Color(0xFF1E103C),
        soilMid: Color(0xFF3B0764),
        soilBottom: Color(0xFF090314),
        soilPebble: Color(0xFFFDE047),
        pillarGradient: [
          Color(0xFF3B0764),
          Color(0xFF7C3AED),
          Color(0xFFDDD6FE),
          Color(0xFF7C3AED),
          Color(0xFF1E103C),
        ],
        pillarSideShadow: Color(0xFF0F0524),
        pillarRim: Color(0xFFE9D5FF),
        pillarBorder: Color(0xFF050112),
        swatchPrimary: Color(0xFF8B5CF6),
        swatchSecondary: Color(0xFFFDE047),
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
      ),
    ];

    final List<GameMap> result = <GameMap>[];
    for (int b = 0; b < blueprints.length; b++) {
      final _BiomeBlueprint bp = blueprints[b];
      for (int s = 0; s < 10; s++) {
        final int idx = b * 10 + s;
        final int stageNumber = idx + 1;
        final String id = legacyIds[idx] ??
            'map_${stageNumber.toString().padLeft(3, '0')}';

        final TerrainStyle terrainStyle = idx == 0
            ? TerrainStyle.rollingHills
            : TerrainStyle.values[(b * 3 + terrainPerm[s]) % 10];
        final AtmosphereKind atmosphereKind = idx == 0
            ? AtmosphereKind.sunlitSparkles
            : AtmosphereKind.values[(b * 7 + atmosPerm[s]) % 10];
        final GroundPattern groundPattern = idx == 0
            ? GroundPattern.classicTurf
            : GroundPattern.values[(b * 3 + s) % 8];
        final CelestialTheme celestialTheme = idx == 0
            ? CelestialTheme.dayNightCycle
            : CelestialTheme.values[(b + celestialPerm[s] + (s >= 5 ? 1 : 0)) % 10];
        final List<ObstacleKind> obstacleMix =
            obstacleMixes[(idx * 3 + s) % obstacleMixes.length];

        final double skyHue =
            idx == 0 ? 0.0 : skyHueShifts[s] + ((idx * 11) % 24) - 12.0;
        final double skyLight = idx == 0 ? 0.0 : skyLightShifts[s];
        final double hillHue =
            idx == 0 ? 0.0 : hillHueShifts[s] + ((idx * 7) % 20) - 10.0;
        final double pillarHue =
            idx == 0 ? 0.0 : pillarHueShifts[s] + ((idx * 13) % 22) - 11.0;
        final double groundHue =
            idx == 0 ? 0.0 : (hillHue * 0.6 + pillarHue * 0.4);

        final List<Color> skyColors = idx == 0
            ? List<Color>.from(bp.skyColors)
            : <Color>[
                _shiftHslColor(bp.skyColors[0], skyHue, 0.08, skyLight * 0.9, 0.22),
                _shiftHslColor(bp.skyColors[1], skyHue + 8, 0.06, skyLight * 0.7, 0.22),
                _shiftHslColor(bp.skyColors[2], skyHue - 6, 0.04, skyLight * 0.5, 0.18),
                _shiftHslColor(bp.skyColors[3], skyHue + 14, 0.04, skyLight * 0.35, 0.16),
              ];

        final double starIntensity = idx == 0
            ? bp.baseStarIntensity
            : (bp.baseStarIntensity +
                    (skyLight < -0.05 ? 0.35 : -0.1) +
                    (atmosphereKind == AtmosphereKind.meteorShower ||
                            celestialTheme == CelestialTheme.cosmicNebula
                        ? 0.25
                        : 0.0))
                .clamp(0.08, 1.0);

        final double celestialX = idx == 0
            ? 0.14
            : 0.14 + (((idx * 37 + s * 17) % 72) / 100.0);
        final double celestialY = idx == 0
            ? 0.18
            : 0.14 + (((idx * 23 + b * 11) % 22) / 100.0);
        final double celestialScale = idx == 0
            ? 1.0
            : 0.8 + (((idx * 19 + s * 7) % 42) / 100.0);

        final bool hasRainbow = idx > 0 &&
            (s == 6 || (atmosphereKind == AtmosphereKind.rainShowers && b < 4));
        final bool hasAurora =
            celestialTheme == CelestialTheme.auroraNight ||
                (idx > 0 &&
                    (s == 8 || atmosphereKind == AtmosphereKind.meteorShower) &&
                    starIntensity > 0.42);
        final bool hasRingedPlanet =
            celestialTheme == CelestialTheme.cosmicNebula ||
                (idx > 0 && (s == 5 || s == 9));

        final double speedScale = idx == 0
            ? 1.0
            : bp.speedScale + ((s % 5) - 1.5) * 0.025 + (idx ~/ 20) * 0.012;
        final double gravityScale = idx == 0
            ? 1.0
            : bp.gravityScale + (((s * 3) % 5) - 2) * 0.022;
        final double gapDelta =
            idx == 0 ? 0.0 : bp.gapDelta - (s ~/ 3) * 2.0;

        result.add(
          GameMap._(
            id: id,
            index: idx,
            stageNumber: stageNumber,
            biomeIndex: b,
            biomeName: bp.name,
            mapTier: mapTierForIndex(idx),
            label: bp.stageNames[s],
            description: bp.stageFlavor[s],
            traitLabel: '${terrainStyle.label} · ${atmosphereKind.label}',
            diamondPrice: diamondPriceForIndex(idx),
            recommendedBird: bp.recommendedBird,
            gravityScale: gravityScale,
            speedScale: speedScale,
            gapDelta: gapDelta,
            swatchPrimary: skyColors[0],
            swatchSecondary: idx == 0
                ? bp.swatchSecondary
                : _shiftHslColor(bp.hillFront, hillHue, 0.14, 0.04, 0.25),
            celestialTheme: celestialTheme,
            celestialX: celestialX,
            celestialY: celestialY,
            celestialScale: celestialScale,
            hasRainbow: hasRainbow,
            hasAurora: hasAurora,
            hasRingedPlanet: hasRingedPlanet,
            terrainStyle: terrainStyle,
            atmosphereKind: atmosphereKind,
            groundPattern: groundPattern,
            obstacleMix: obstacleMix,
            skyBaseColors: skyColors,
            hillBack: idx == 0
                ? bp.hillBack
                : _shiftHslColor(bp.hillBack, hillHue, 0.1, skyLight * 0.45, 0.2),
            hillFront: idx == 0
                ? bp.hillFront
                : _shiftHslColor(bp.hillFront, hillHue + 10, 0.12, skyLight * 0.45, 0.22),
            cloudHalo: idx == 0
                ? bp.cloudHalo
                : _shiftHslColor(bp.cloudHalo, skyHue * 0.7, 0.06, skyLight * 0.3),
            cloudFill: idx == 0
                ? bp.cloudFill
                : _shiftHslColor(bp.cloudFill, skyHue * 0.4, 0.04, skyLight * 0.2),
            grassBright: idx == 0
                ? bp.grassBright
                : _shiftHslColor(bp.grassBright, groundHue, 0.1, 0.02, 0.25),
            grassShadow: idx == 0
                ? bp.grassShadow
                : _shiftHslColor(bp.grassShadow, groundHue, 0.08, -0.02, 0.22),
            soilTop: idx == 0
                ? bp.soilTop
                : _shiftHslColor(bp.soilTop, groundHue * 0.5, 0.05, skyLight * 0.2),
            soilMid: idx == 0
                ? bp.soilMid
                : _shiftHslColor(bp.soilMid, groundHue * 0.5, 0.05, skyLight * 0.2),
            soilBottom: idx == 0
                ? bp.soilBottom
                : _shiftHslColor(bp.soilBottom, groundHue * 0.5, 0.04, skyLight * 0.15),
            soilPebble: idx == 0
                ? bp.soilPebble
                : _shiftHslColor(bp.soilPebble, groundHue * 0.5, 0.06, 0.03),
            primaryPillarGradient: idx == 0
                ? List<Color>.from(bp.pillarGradient)
                : <Color>[
                    _shiftHslColor(bp.pillarGradient[0], pillarHue, 0.08, -0.02, 0.24),
                    _shiftHslColor(bp.pillarGradient[1], pillarHue, 0.12, 0, 0.28),
                    _shiftHslColor(bp.pillarGradient[2], pillarHue, 0.08, 0.04, 0.2),
                    _shiftHslColor(bp.pillarGradient[3], pillarHue, 0.12, 0, 0.28),
                    _shiftHslColor(bp.pillarGradient[4], pillarHue, 0.08, -0.02, 0.24),
                  ],
            primaryPillarSideShadow: idx == 0
                ? bp.pillarSideShadow
                : _shiftHslColor(bp.pillarSideShadow, pillarHue, 0.06, 0, 0.2),
            primaryPillarRim: idx == 0
                ? bp.pillarRim
                : _shiftHslColor(bp.pillarRim, pillarHue, 0.08, 0.02, 0.22),
            primaryPillarBorder: idx == 0
                ? bp.pillarBorder
                : _shiftHslColor(bp.pillarBorder, pillarHue, 0.04, 0),
            baseStarIntensity: starIntensity,
          ),
        );
      }
    }
    return List<GameMap>.unmodifiable(result);
  }
}

class GameColors {
  // Daytime Pastel Sky & Hills
  static const Color skyTop = Color(0xFF56C8FA);
  static const Color skyMid = Color(0xFF9EE3FD);
  static const Color skyHorizon = Color(0xFFE5F8FF);

  static const Color sunCore = Color(0xFFFFF8BA);
  static const Color sunGlow = Color(0xFFFFE761);

  static const Color cloudHalo = Color(0xFFB8E6FA);
  static const Color cloudFill = Color(0xFFFFFFFF);

  static const Color hillBack = Color(0xFFFADDE6);
  static const Color hillFront = Color(0xFFF5C3D3);

  // 3D Obstacle Palettes
  static const Color pipeBorder = Color(0xFF1A2D0C);
  static const Color pipeDarkEdge = Color(0xFF2B4D12);
  static const Color pipeShadowLeft = Color(0xFF47721E);
  static const Color pipeMid = Color(0xFF7FB836);
  static const Color pipeSpecular = Color(0xFFDCFA8E);
  static const Color pipeShadowRight = Color(0xFF365915);

  static const Color gateBlueDark = Color(0xFF1D4ED8);
  static const Color gateBlueMid = Color(0xFF3B82F6);
  static const Color gateBlueLight = Color(0xFF93C5FD);
  static const Color gateGold = Color(0xFFFBBF24);
  static const Color gateGoldDark = Color(0xFFB45309);

  static const Color towerCoralDark = Color(0xFF9F1239);
  static const Color towerCoralMid = Color(0xFFE11D48);
  static const Color towerCoralLight = Color(0xFFFDA4AF);

  static const Color crystalDeep = Color(0xFF4C1D95);
  static const Color crystalMid = Color(0xFF8B5CF6);
  static const Color crystalBright = Color(0xFFC4B5FD);
  static const Color crystalEdge = Color(0xFF22D3EE);

  static const Color teslaDark = Color(0xFF1E293B);
  static const Color teslaMid = Color(0xFF475569);
  static const Color teslaLight = Color(0xFF94A3B8);
  static const Color teslaArc = Color(0xFF38BDF8);

  static const Color droneHullDark = Color(0xFF312E81);
  static const Color droneHullMid = Color(0xFF4338CA);
  static const Color droneHullLight = Color(0xFFA5B4FC);
  static const Color droneCoreGlow = Color(0xFFFB7185);

  // Segmented Grass & Soil Tile Ground
  static const Color groundDivider = Color(0xFF1A140E);
  static const Color grassBright = Color(0xFF18CA00);
  static const Color grassShadow = Color(0xFF0A8F00);
  static const Color soilTop = Color(0xFF8C5D32);
  static const Color soilMid = Color(0xFFCFA774);
  static const Color soilBottom = Color(0xFF6B421D);
  static const Color soilPebble = Color(0xFF472A10);

  // Bird Common Accents
  static const Color birdOutline = Color(0xFF141820);
  static const Color birdBeakTop = Color(0xFFFFB424);
  static const Color birdBeakBottom = Color(0xFFE26800);
  static const Color hatBand = Color(0xFF281B12);

  // Collectible Golden Coin
  static const Color coinBright = Color(0xFFFEF08A);
  static const Color coinGold = Color(0xFFF59E0B);
  static const Color coinDeep = Color(0xFFB45309);
  static const Color coinRim = Color(0xFFFDE68A);

  // UI & Score Palette
  static const Color scoreRed = Color(0xFFE53E3E);
  static const Color panelSurface = Color(0xFFFCFDFF);
  static const Color panelBorder = Color(0xFF1E3A5F);
  static const Color accentCoral = Color(0xFFE53E3E);
  static const Color accentCoralDark = Color(0xFFB91C1C);
  static const Color accentSky = Color(0xFF0EA5E9);
  static const Color accentSkyDark = Color(0xFF0369A1);
  static const Color accentGold = Color(0xFFF59E0B);
  static const Color brandNavy = Color(0xFF15325B);
}

class GamePhysics {
  static const double gravity = 1480.0;
  static const double flapVelocity = -455.0;
  static const double maxFallSpeed = 620.0;
  static const double groundHeight = 82.0;
  static const double birdVisualWidth = 58.0;
  static const double birdVisualHeight = 48.0;
  static const double birdHitRadius = 15.0;
  static const double pipeWidth = 72.0;
  static const double pipeCapOverhang = 6.0;
  static const double pipeCapHeight = 28.0;
  static const double obstacle3dDepth = 12.0;
  static const int goldenCoinSpawnInterval = 2;
  static const int classicGoldenCoinPillars = 3;
  static const int maxLifelineHearts = 3;

  static int obstacleHeartDamage(ObstacleKind kind) {
    if (kind == ObstacleKind.teslaCoil || kind == ObstacleKind.skyDrone) {
      return 2;
    }
    return 1;
  }
}
