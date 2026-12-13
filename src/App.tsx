import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { soundEngine } from './game/audio';
import { HomeDashboard } from './game/components/HomeDashboard';
import {
  CoinIcon,
  DiamondIcon,
  HeartIcon,
  RankBadgeIcon,
} from './game/components/Icons';
import {
  AchievementsModal,
  CoinsRewardsModal,
  LevelProgressModal,
  MilestoneBanner,
  RankLadderModal,
  SettingsModal,
} from './game/components/Modals';
import { StoreModal, type StoreTab } from './game/components/StoreModal';
import {
  BIRD_SKINS,
  DIFFICULTY_CONFIG,
  GAME_MAPS,
  GAME_MODE_CONFIG,
  GAME_MODE_VALUES,
  GamePhysics,
  GRAPHICS_QUALITY_CONFIG,
  PREMIUM_BIRD_SKINS,
  RANK_CATEGORY_META,
  RankHelper,
  clamp,
  getBirdSkin,
  getMapById,
  getPremiumBirdSkin,
  resolveActiveBirdProfile,
  type BirdSkinId,
  type DifficultyLevel,
  type GameMode,
  type GraphicsQuality,
  type ObstacleKind,
  type PremiumBirdSkinId,
} from './game/config';
import {
  CoinProgression,
  SKY_DRONE_HIT_RADIUS,
  circleIntersectsRect,
  clampSafeCoinY,
  computeCurrentGapHeight,
  computePipeGapCenter,
  evaluateNewAchievements,
  getCoinMinHorizGap,
  getUnlockedBirdsCount,
  hasSafeCollectibleClearance,
  pipeVerticalBounds,
} from './game/progression';
import { renderFlappyScene } from './game/renderer';
import { loadProgressSnapshot, saveProgressSnapshot } from './game/storage';
import type {
  AchievementDef,
  CoinExchangeResult,
  CoinPickup,
  DiamondPickup,
  FlapParticle,
  FloatingFeedback,
  GamePhase,
  MilestoneBannerEvent,
  PipePair,
  PlayerProgressSnapshot,
  SkyCloud,
} from './game/types';

function makeInitialClouds(width: number, groundTop: number): SkyCloud[] {
  const count = 6;
  const list: SkyCloud[] = [];
  for (let i = 0; i < count; i++) {
    list.push({
      x: ((i + 0.3) / count) * Math.max(420, width + 160),
      y: 44 + ((i * 53) % Math.max(90, groundTop * 0.45)),
      scale: 0.72 + (i % 3) * 0.24,
      speedFactor: 0.14 + (i % 3) * 0.05,
    });
  }
  return list;
}

export function App() {
  const [snapshot, setSnapshot] = useState<PlayerProgressSnapshot>(() =>
    loadProgressSnapshot()
  );
  const snapRef = useRef<PlayerProgressSnapshot>(snapshot);
  snapRef.current = snapshot;

  const [phase, setPhase] = useState<GamePhase>('ready');
  const phaseRef = useRef<GamePhase>('ready');

  const [score, setScore] = useState(0);
  const [hearts, setHearts] = useState<number>(GamePhysics.maxLifelineHearts);
  const [runDistanceMeters, setRunDistanceMeters] = useState(0);
  const [coinsEarnedRun, setCoinsEarnedRun] = useState(0);
  const [diamondsEarnedRun, setDiamondsEarnedRun] = useState(0);
  const [isNewBest, setIsNewBest] = useState(false);
  const [runPromotedRankLabel, setRunPromotedRankLabel] = useState<string | null>(
    null
  );
  const [runAchievements, setRunAchievements] = useState<AchievementDef[]>([]);
  const [toastAchievement, setToastAchievement] =
    useState<AchievementDef | null>(null);
  const [activeBanner, setActiveBanner] = useState<MilestoneBannerEvent | null>(
    null
  );
  const [logoError, setLogoError] = useState(false);

  // Modals
  const [storeOpen, setStoreOpen] = useState(false);
  const [storeInitialTab, setStoreInitialTab] = useState<StoreTab>('maps');
  const [homeOpen, setHomeOpen] = useState(false);
  const [rankModalOpen, setRankModalOpen] = useState(false);
  const [levelModalOpen, setLevelModalOpen] = useState(false);
  const [coinsModalOpen, setCoinsModalOpen] = useState(false);
  const [achievementsModalOpen, setAchievementsModalOpen] = useState(false);
  const [settingsModalOpen, setSettingsModalOpen] = useState(false);

  const anyModalOpen =
    storeOpen ||
    homeOpen ||
    rankModalOpen ||
    levelModalOpen ||
    coinsModalOpen ||
    achievementsModalOpen ||
    settingsModalOpen;
  const anyModalOpenRef = useRef(anyModalOpen);
  anyModalOpenRef.current = anyModalOpen;

  const exchangingRef = useRef(false);
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const containerRef = useRef<HTMLDivElement | null>(null);

  const activeMap = useMemo(
    () => getMapById(snapshot.selectedMap),
    [snapshot.selectedMap]
  );
  const activeBirdProfile = useMemo(() => {
    const base = getBirdSkin(snapshot.selectedBird);
    const prem = getPremiumBirdSkin(snapshot.selectedPremiumBird);
    const key = prem?.id ?? base.id;
    const upgLv = CoinProgression.birdUpgradeLevelFor(key, snapshot.birdUpgrades);
    return resolveActiveBirdProfile(base, prem, upgLv);
  }, [snapshot.selectedBird, snapshot.selectedPremiumBird, snapshot.birdUpgrades]);

  // Sync audio preferences & bird pitch
  useEffect(() => {
    soundEngine.muted = snapshot.muted;
    soundEngine.sfxEnabled = snapshot.sfxEnabled;
    soundEngine.bgmEnabled = snapshot.bgmEnabled;
    soundEngine.skinPitch = activeBirdProfile.pitchScale;
    if (phase === 'playing' && !snapshot.muted && snapshot.bgmEnabled) {
      soundEngine.startBgm();
    } else {
      soundEngine.stopBgm();
    }
  }, [
    snapshot.muted,
    snapshot.sfxEnabled,
    snapshot.bgmEnabled,
    activeBirdProfile.pitchScale,
    phase,
  ]);

  // Sequential Milestone Banner Queue
  const bannerQueueRef = useRef<MilestoneBannerEvent[]>([]);
  const seenDedupeRef = useRef<Set<string>>(new Set());

  const enqueueBanner = useCallback((evt: MilestoneBannerEvent) => {
    if (seenDedupeRef.current.has(evt.dedupeKey)) return;
    seenDedupeRef.current.add(evt.dedupeKey);
    bannerQueueRef.current.push(evt);
  }, []);

  useEffect(() => {
    if (activeBanner) {
      const timer = window.setTimeout(() => {
        setActiveBanner(null);
      }, Math.round(activeBanner.duration * 1000));
      return () => window.clearTimeout(timer);
    }
    if (bannerQueueRef.current.length > 0) {
      const next = bannerQueueRef.current.shift()!;
      setActiveBanner(next);
    }
  }, [activeBanner]);

  // Auto-hide Achievement Toast
  useEffect(() => {
    if (!toastAchievement) return;
    const t = window.setTimeout(() => setToastAchievement(null), 2600);
    return () => window.clearTimeout(t);
  }, [toastAchievement]);

  // Mutable Real-Time Simulation State
  const simRef = useRef({
    width: 480,
    height: 760,
    elapsedTime: 0,
    worldScroll: 0,
    birdX: 132,
    birdY: 320,
    birdVy: 0,
    birdAngle: 0,
    wingPhase: 0,
    flapSquash: 0,
    hatBounce: 0,
    invulnTimer: 0,
    flashAlpha: 0,
    shakeTimer: 0,
    shakeAmp: 0,
    score: 0,
    hearts: GamePhysics.maxLifelineHearts as number,
    runStartTotalDistance: 0,
    runDistancePx: 0,
    runCoins: 0,
    runDiamonds: 0,
    spawnCounter: 0,
    coinSpawnIdx: 0,
    diamondSpawnIdx: 0,
    pipes: [] as PipePair[],
    coins: [] as CoinPickup[],
    diamonds: [] as DiamondPickup[],
    clouds: makeInitialClouds(480, 678),
    particles: [] as FlapParticle[],
    feedbacks: [] as FloatingFeedback[],
    seenPipeHit: new Set<PipePair>(),
  });

  const commitSnapshot = useCallback(
    (updater: (prev: PlayerProgressSnapshot) => PlayerProgressSnapshot) => {
      const updated = saveProgressSnapshot(updater(snapRef.current));
      snapRef.current = updated;
      setSnapshot(updated);
      return updated;
    },
    []
  );

  const spawnBurstParticles = useCallback(
    (
      x: number,
      y: number,
      colors: string[],
      count: number,
      kind: FlapParticle['kind'] = 'spark'
    ) => {
      const qScale =
        GRAPHICS_QUALITY_CONFIG[snapRef.current.graphicsQuality].particleScale;
      const total = Math.max(2, Math.round(count * qScale));
      const sim = simRef.current;
      for (let i = 0; i < total; i++) {
        const ang = (Math.PI * 2 * i) / total + Math.random() * 0.45;
        const spd = 75 + Math.random() * 190;
        sim.particles.push({
          x,
          y,
          vx: Math.cos(ang) * spd,
          vy: Math.sin(ang) * spd - 45,
          size: 3.5 + Math.random() * 4.5,
          life: 0.45 + Math.random() * 0.35,
          maxLife: 0.75,
          color: colors[i % colors.length],
          kind,
          gravity: 340,
          drag: 2.2,
          rotation: Math.random() * Math.PI * 2,
          spin: (Math.random() - 0.5) * 9,
        });
      }
    },
    []
  );

  const addFloatingFeedback = useCallback(
    (x: number, y: number, text: string, color: string) => {
      simRef.current.feedbacks.push({
        x,
        y,
        text,
        color,
        life: 1.1,
        maxLife: 1.1,
      });
    },
    []
  );

  const checkAndUnlockAchievements = useCallback(
    (currentSnap: PlayerProgressSnapshot) => {
      const newly = evaluateNewAchievements(
        {
          totalPillars: currentSnap.totalPillars,
          bestScore: currentSnap.bestScore,
          goldenCoins: currentSnap.goldenCoins,
          unlockedBirdsCount: getUnlockedBirdsCount(currentSnap.purchasedBirds),
          unlockedMapsCount: GAME_MAPS.filter((m) =>
            CoinProgression.isMapUnlocked(m.id, currentSnap.unlockedMaps)
          ).length,
        },
        currentSnap.unlockedAchievements
      );
      if (newly.length === 0) return;

      const rewardSum = newly.reduce((acc, a) => acc + a.diamondReward, 0);
      commitSnapshot((prev) => ({
        ...prev,
        unlockedAchievements: [
          ...prev.unlockedAchievements,
          ...newly.map((a) => a.id),
        ],
        diamonds: prev.diamonds + rewardSum,
        totalDiamondsCollected: prev.totalDiamondsCollected + rewardSum,
      }));
      setRunAchievements((prev) => [...prev, ...newly]);
      setToastAchievement(newly[0]);
      soundEngine.play('milestone');
    },
    [commitSnapshot]
  );

  const resetToReady = useCallback(() => {
    const sim = simRef.current;
    const groundTop = sim.height - GamePhysics.groundHeight;
    sim.birdX = clamp(sim.width * 0.28, 86, 170);
    sim.birdY = groundTop * 0.44;
    sim.birdVy = 0;
    sim.birdAngle = 0;
    sim.invulnTimer = 0;
    sim.flashAlpha = 0;
    sim.shakeTimer = 0;
    sim.score = 0;
    sim.hearts = GamePhysics.maxLifelineHearts;
    sim.runDistancePx = 0;
    sim.runCoins = 0;
    sim.runDiamonds = 0;
    sim.spawnCounter = 0;
    sim.pipes = [];
    sim.coins = [];
    sim.diamonds = [];
    sim.particles = [];
    sim.feedbacks = [];
    sim.seenPipeHit.clear();

    phaseRef.current = 'ready';
    setPhase('ready');
    setScore(0);
    setHearts(GamePhysics.maxLifelineHearts);
    setRunDistanceMeters(0);
    setCoinsEarnedRun(0);
    setDiamondsEarnedRun(0);
    setIsNewBest(false);
    setRunPromotedRankLabel(null);
    setRunAchievements([]);
  }, []);

  const startNewRun = useCallback(
    (autoFlap = true) => {
      const sim = simRef.current;
      const groundTop = sim.height - GamePhysics.groundHeight;
      sim.birdX = clamp(sim.width * 0.28, 86, 170);
      sim.birdY = groundTop * 0.44;
      sim.birdVy = autoFlap
        ? GamePhysics.flapVelocity * activeBirdProfile.flapScale
        : 0;
      sim.birdAngle = autoFlap ? -0.35 : 0;
      sim.flapSquash = autoFlap ? 1 : 0;
      sim.hatBounce = autoFlap ? 1 : 0;
      sim.invulnTimer = 0;
      sim.flashAlpha = 0;
      sim.shakeTimer = 0;
      sim.score = 0;
      sim.hearts = GamePhysics.maxLifelineHearts;
      sim.runStartTotalDistance = snapRef.current.totalDistance;
      sim.runDistancePx = 0;
      sim.runCoins = 0;
      sim.runDiamonds = 0;
      sim.spawnCounter = 0;
      sim.pipes = [];
      sim.coins = [];
      sim.diamonds = [];
      sim.particles = [];
      sim.feedbacks = [];
      sim.seenPipeHit.clear();

      phaseRef.current = 'playing';
      setPhase('playing');
      setScore(0);
      setHearts(GamePhysics.maxLifelineHearts);
      setRunDistanceMeters(0);
      setCoinsEarnedRun(0);
      setDiamondsEarnedRun(0);
      setIsNewBest(false);
      setRunPromotedRankLabel(null);
      setRunAchievements([]);

      if (autoFlap) {
        soundEngine.play('flap');
        spawnBurstParticles(
          sim.birdX - 10,
          sim.birdY + 6,
          [activeBirdProfile.primaryLight, '#FFFFFF'],
          5,
          'feather'
        );
      }
    },
    [activeBirdProfile, spawnBurstParticles]
  );

  const performFlap = useCallback(() => {
    if (anyModalOpenRef.current) return;
    if (phaseRef.current === 'ready') {
      startNewRun(true);
      return;
    }
    if (phaseRef.current !== 'playing') return;

    const sim = simRef.current;
    sim.birdVy = GamePhysics.flapVelocity * activeBirdProfile.flapScale;
    sim.flapSquash = 1.0;
    sim.hatBounce = 1.0;
    soundEngine.play('flap');
    spawnBurstParticles(
      sim.birdX - 12,
      sim.birdY + 6,
      [activeBirdProfile.primaryLight, '#FFFFFF'],
      5,
      'feather'
    );
  }, [activeBirdProfile, spawnBurstParticles, startNewRun]);

  const finalizeGameOver = useCallback(() => {
    const sim = simRef.current;
    phaseRef.current = 'gameOver';
    setPhase('gameOver');
    soundEngine.stopBgm();
    const runMeters = Math.round(sim.runDistancePx / 28);
    setRunDistanceMeters(runMeters);

    const updated = commitSnapshot((prev) => {
      const nextBestScore = Math.max(prev.bestScore, sim.score);
      const nextBestDist = Math.max(prev.bestDistance, runMeters);
      return {
        ...prev,
        bestScore: nextBestScore,
        bestDistance: nextBestDist,
        totalDistance: Math.max(prev.totalDistance, sim.runStartTotalDistance + runMeters),
      };
    });
    checkAndUnlockAchievements(updated);
  }, [checkAndUnlockAchievements, commitSnapshot]);

  // Keyboard shortcuts
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if (anyModalOpenRef.current) {
        if (e.key === 'Escape') {
          setStoreOpen(false);
          setHomeOpen(false);
          setRankModalOpen(false);
          setLevelModalOpen(false);
          setCoinsModalOpen(false);
          setAchievementsModalOpen(false);
          setSettingsModalOpen(false);
        }
        return;
      }

      if (e.code === 'Space' || e.code === 'ArrowUp' || e.code === 'KeyW') {
        e.preventDefault();
        if (phaseRef.current === 'gameOver') {
          startNewRun(true);
        } else if (phaseRef.current === 'paused') {
          phaseRef.current = 'playing';
          setPhase('playing');
        } else {
          performFlap();
        }
      } else if (e.code === 'Escape' || e.code === 'KeyP') {
        if (phaseRef.current === 'playing') {
          phaseRef.current = 'paused';
          setPhase('paused');
        } else if (phaseRef.current === 'paused') {
          phaseRef.current = 'playing';
          setPhase('playing');
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [performFlap, startNewRun]);

  // Exchange Gold Coins For Diamonds (Single Source Of Truth + Double-Tap Lock)
  const handleExchangeCoinsForDiamond = useCallback(async (): Promise<CoinExchangeResult> => {
    if (exchangingRef.current) {
      return {
        ok: false,
        goldenCoins: snapRef.current.goldenCoins,
        diamonds: snapRef.current.diamonds,
        coinsSpent: 0,
        diamondsAdded: 0,
        errorMessage: 'Exchange Already In Progress. Please Wait A Moment.',
      };
    }
    exchangingRef.current = true;
    try {
      const cur = snapRef.current;
      const result = CoinProgression.exchangeCoinsForDiamond(
        cur.goldenCoins,
        cur.diamonds
      );
      if (!result.ok) {
        soundEngine.play('hit');
        return result;
      }

      commitSnapshot((prev) => ({
        ...prev,
        goldenCoins: result.goldenCoins,
        diamonds: result.diamonds,
        totalDiamondsCollected:
          prev.totalDiamondsCollected + result.diamondsAdded,
      }));
      soundEngine.play('milestone');
      return result;
    } finally {
      exchangingRef.current = false;
    }
  }, [commitSnapshot]);

  // Canvas resize observer
  useEffect(() => {
    const container = containerRef.current;
    const canvas = canvasRef.current;
    if (!container || !canvas) return;

    const updateSize = () => {
      const rect = container.getBoundingClientRect();
      const w = Math.max(300, Math.floor(rect.width));
      const h = Math.max(460, Math.floor(rect.height));
      const dpr = clamp(window.devicePixelRatio || 1, 1, 2);
      canvas.width = Math.floor(w * dpr);
      canvas.height = Math.floor(h * dpr);
      canvas.style.width = `${w}px`;
      canvas.style.height = `${h}px`;

      const sim = simRef.current;
      sim.width = w;
      sim.height = h;
      sim.birdX = clamp(w * 0.28, 86, 170);
      if (phaseRef.current === 'ready') {
        sim.birdY = (h - GamePhysics.groundHeight) * 0.44;
      }
      if (sim.clouds.length === 0) {
        sim.clouds = makeInitialClouds(w, h - GamePhysics.groundHeight);
      }
    };

    updateSize();
    const observer = new ResizeObserver(updateSize);
    observer.observe(container);
    return () => observer.disconnect();
  }, []);

  // Main 60fps Game Loop
  useEffect(() => {
    let rafId = 0;
    let lastTs = performance.now();

    const spawnPipeAndCollectibles = () => {
      const sim = simRef.current;
      const curSnap = snapRef.current;
      const map = getMapById(curSnap.selectedMap);
      const diff = DIFFICULTY_CONFIG[curSnap.difficulty];
      const modeCfg = GAME_MODE_CONFIG[curSnap.mode];
      const rank = RankHelper.fromGoldenCoins(curSnap.goldenCoins);
      const groundTop = sim.height - GamePhysics.groundHeight;

      sim.spawnCounter++;
      const spawnIdx = sim.spawnCounter;

      const baseGap =
        modeCfg.pipeGap +
        diff.gapDelta +
        map.gapDelta +
        rank.gapDelta;
      const gapHeight = clamp(baseGap, 108, 210);
      const minCenter = Math.max(96, gapHeight / 2 + 54);
      const maxCenter = Math.max(
        minCenter + 20,
        groundTop - gapHeight / 2 - 54
      );
      const gapCenterY =
        minCenter + Math.random() * Math.max(10, maxCenter - minCenter);

      let kind: ObstacleKind = 'emeraldCylinder';
      const hazRoll = Math.random();
      if (spawnIdx >= 4 && hazRoll < rank.hazardChance + 0.18) {
        const choices: ObstacleKind[] = [
          'hoverPropellerGate',
          'beaconTower',
          'crystalSpire',
          'teslaCoil',
          'skyDrone',
        ];
        kind = choices[spawnIdx % choices.length];
      }

      const hoverAmp =
        kind === 'skyDrone' || (spawnIdx > 6 && spawnIdx % 4 === 0)
          ? clamp(18 * rank.motionScale, 12, 34)
          : 0;
      const gapPulseAmp =
        kind === 'hoverPropellerGate' && spawnIdx > 8 ? 10 : 0;

      const pipeX = sim.width + 64;
      sim.pipes.push({
        x: pipeX,
        baseGapCenterY: gapCenterY,
        gapHeight,
        kind,
        hoverAmplitude: hoverAmp,
        hoverSpeed: 1.9 + Math.random() * 0.8,
        phase: Math.random() * Math.PI * 2,
        gapPulseAmplitude: gapPulseAmp,
        gapPulseSpeed: 2.2,
        passed: false,
      });

      const speed =
        (modeCfg.pipeSpeed + diff.speedDelta) *
        map.speedScale *
        rank.speedScale *
        activeBirdProfile.speedScale *
        (1 + CoinProgression.speedBonusForLevel(curSnap.currentLevel));
      const minHorizGap = getCoinMinHorizGap(speed);

      // Spawn Gold Coin every N pillars
      const coinInterval =
        curSnap.mode === 'speedUp'
          ? GamePhysics.goldenCoinSpawnInterval
          : GamePhysics.classicGoldenCoinPillars;
      if (spawnIdx % coinInterval === 0) {
        sim.coinSpawnIdx++;
        const bobAmp = CoinProgression.coinBobAmplitudeForLevel(
          curSnap.currentLevel
        );
        const coinX = pipeX + GamePhysics.pipeWidth / 2;
        const rawY =
          gapCenterY +
          ((sim.coinSpawnIdx % 3) - 1) * clamp(gapHeight * 0.18, 12, 28);
        const safeY = clampSafeCoinY(
          rawY,
          gapCenterY,
          gapHeight,
          groundTop,
          bobAmp
        );
        if (
          hasSafeCollectibleClearance(
            coinX,
            safeY,
            sim.coins,
            sim.diamonds,
            minHorizGap
          )
        ) {
          sim.coins.push({
            x: coinX,
            baseY: safeY,
            phase: Math.random() * Math.PI * 2,
            bobAmplitude: bobAmp,
            bobSpeed: CoinProgression.coinBobSpeedForLevel(curSnap.currentLevel),
            collectRadius: CoinProgression.coinCollectRadiusForLevel(
              curSnap.currentLevel
            ),
            value: 1,
            collected: false,
          });
        }
      }

      // Spawn rare collectible Diamond between pillars
      const dInterval = CoinProgression.pillarsPerDiamondForLevel(
        curSnap.currentLevel
      );
      if (
        spawnIdx % dInterval === 2 &&
        Math.random() <
          CoinProgression.diamondDropChanceForLevel(curSnap.currentLevel)
      ) {
        sim.diamondSpawnIdx++;
        const dX = pipeX + modeCfg.pipeSpacing * 0.5;
        const dBob = CoinProgression.diamondBobAmplitudeForLevel(
          curSnap.currentLevel
        );
        const rawDY =
          groundTop * 0.45 +
          CoinProgression.diamondVerticalOffsetForLevel(
            curSnap.currentLevel,
            sim.diamondSpawnIdx
          );
        const safeDY = clamp(rawDY, 84, groundTop - 52);
        if (
          hasSafeCollectibleClearance(
            dX,
            safeDY,
            sim.coins,
            sim.diamonds,
            minHorizGap
          )
        ) {
          const isJackpot =
            Math.random() <
            CoinProgression.diamondJackpotChanceForLevel(curSnap.currentLevel);
          sim.diamonds.push({
            x: dX,
            baseY: safeDY,
            phase: Math.random() * Math.PI * 2,
            bobAmplitude: dBob,
            bobSpeed: CoinProgression.diamondBobSpeedForLevel(
              curSnap.currentLevel
            ),
            collectRadius: CoinProgression.diamondCollectRadiusForLevel(
              curSnap.currentLevel
            ),
            value: isJackpot ? 3 : 1,
            collected: false,
          });
        }
      }
    };

    const handleObstacleDamage = (damage: number, sourceLabel: string) => {
      const sim = simRef.current;
      if (sim.invulnTimer > 0) return;

      const nextHearts = Math.max(0, sim.hearts - damage);
      sim.hearts = nextHearts;
      setHearts(nextHearts);

      sim.flashAlpha = 0.55;
      sim.shakeTimer = 0.28;
      sim.shakeAmp = 8;

      commitSnapshot((prev) => ({
        ...prev,
        totalLifelinesUsed: prev.totalLifelinesUsed + damage,
      }));

      if (nextHearts > 0) {
        sim.invulnTimer = 1.6;
        sim.birdVy = -260;
        soundEngine.play('shield');
        addFloatingFeedback(
          sim.birdX,
          sim.birdY - 28,
          `-${damage} Heart · ${sourceLabel}`,
          '#F43F5E'
        );
        spawnBurstParticles(
          sim.birdX,
          sim.birdY,
          ['#F43F5E', '#FDA4AF', '#FFFFFF'],
          12
        );
      } else {
        phaseRef.current = 'dying';
        setPhase('dying');
        sim.birdVy = -190;
        soundEngine.play('die');
        spawnBurstParticles(
          sim.birdX,
          sim.birdY,
          ['#EF4444', '#FBBF24', '#FFFFFF'],
          18
        );
      }
    };

    const step = (now: number) => {
      const dt = Math.min(0.05, Math.max(0.001, (now - lastTs) / 1000));
      lastTs = now;

      const sim = simRef.current;
      const curSnap = snapRef.current;
      const map = getMapById(curSnap.selectedMap);
      const modeCfg = GAME_MODE_CONFIG[curSnap.mode];
      const diff = DIFFICULTY_CONFIG[curSnap.difficulty];
      const rank = RankHelper.fromGoldenCoins(curSnap.goldenCoins);
      const groundTop = sim.height - GamePhysics.groundHeight;

      if (phaseRef.current !== 'paused') {
        sim.elapsedTime += dt;
      }

      // Compute cruise speed
      const speedBonus = CoinProgression.speedBonusForLevel(
        curSnap.currentLevel
      );
      const speedUpRamp =
        modeCfg.accelerates ? Math.min(130, sim.score * 2.2) : 0;
      const baseSpeed =
        (modeCfg.pipeSpeed + diff.speedDelta + speedUpRamp) *
        map.speedScale *
        rank.speedScale *
        activeBirdProfile.speedScale *
        (1 + speedBonus);

      if (phaseRef.current === 'ready') {
        sim.worldScroll += baseSpeed * 0.42 * dt;
        sim.birdY =
          groundTop * 0.44 + Math.sin(sim.elapsedTime * 3.4) * 9;
        sim.birdAngle = Math.sin(sim.elapsedTime * 3.4) * 0.08;
        sim.wingPhase += dt * 11;
      } else if (phaseRef.current === 'playing') {
        sim.worldScroll += baseSpeed * dt;
        sim.runDistancePx += baseSpeed * dt;
        setRunDistanceMeters(Math.round(sim.runDistancePx / 28));

        // Bird physics
        const gravity =
          GamePhysics.gravity *
          map.gravityScale *
          activeBirdProfile.gravityScale;
        sim.birdVy = Math.min(
          GamePhysics.maxFallSpeed,
          sim.birdVy + gravity * dt
        );
        sim.birdY += sim.birdVy * dt;
        if (sim.birdY < 22) {
          sim.birdY = 22;
          sim.birdVy = Math.max(0, sim.birdVy);
        }

        const targetAngle = clamp(sim.birdVy / 480, -0.52, 1.15);
        sim.birdAngle += (targetAngle - sim.birdAngle) * Math.min(1, dt * 10);
        sim.wingPhase += dt * (sim.birdVy < 0 ? 18 : 9);
        sim.flapSquash = Math.max(0, sim.flapSquash - dt * 5.2);
        sim.hatBounce = Math.max(0, sim.hatBounce - dt * 4.5);
        sim.invulnTimer = Math.max(0, sim.invulnTimer - dt);

        // Spawn next pipe when needed
        const lastPipe = sim.pipes[sim.pipes.length - 1];
        if (
          !lastPipe ||
          lastPipe.x < sim.width + 64 - modeCfg.pipeSpacing
        ) {
          spawnPipeAndCollectibles();
        }

        const hitRadius =
          GamePhysics.birdHitRadius * activeBirdProfile.hitRadiusScale;

        // Move & check Pipes
        for (const pipe of sim.pipes) {
          pipe.x -= baseSpeed * dt;

          const gapY = computePipeGapCenter(
            pipe.baseGapCenterY,
            pipe.hoverAmplitude,
            pipe.hoverSpeed,
            pipe.phase,
            sim.elapsedTime
          );
          const gapH = computeCurrentGapHeight(
            pipe.gapHeight,
            pipe.gapPulseAmplitude,
            pipe.gapPulseSpeed,
            pipe.phase,
            sim.elapsedTime
          );
          const bounds = pipeVerticalBounds(gapY, gapH, groundTop);

          // Check pillar pass
          if (!pipe.passed && pipe.x + GamePhysics.pipeWidth < sim.birdX) {
            pipe.passed = true;
            sim.score += 1;
            setScore(sim.score);
            soundEngine.play('score');

            const prevSnap = snapRef.current;
            const nextTotalPillars = prevSnap.totalPillars + 1;
            const prevBest = prevSnap.bestScore;
            if (sim.score > prevBest) {
              setIsNewBest(true);
            }

            // Level progression
            const prevLv = prevSnap.currentLevel;
            const nextLv = CoinProgression.levelFromTotalPillars(
              nextTotalPillars
            );
            const leveledUp = nextLv > prevLv;

            // 200-Pillar Diamond Milestone (Strictly Once, Coin-Independent)
            const milestoneResult =
              CoinProgression.claimPillarDiamondMilestones(
                nextTotalPillars,
                prevSnap.claimedPillarMilestones
              );

            const updatedSnap = commitSnapshot((p) => ({
              ...p,
              bestScore: Math.max(p.bestScore, sim.score),
              totalPillars: nextTotalPillars,
              currentLevel: Math.max(p.currentLevel, nextLv),
              highestLevel: Math.max(p.highestLevel, nextLv),
              lifelinesToReachLevel: leveledUp
                ? p.totalLifelinesUsed
                : p.lifelinesToReachLevel,
              claimedPillarMilestones: milestoneResult.newClaimedMilestones,
              diamonds: p.diamonds + milestoneResult.diamondsAwarded,
              totalDiamondsCollected:
                p.totalDiamondsCollected + milestoneResult.diamondsAwarded,
            }));

            if (milestoneResult.diamondsAwarded > 0) {
              sim.runDiamonds += milestoneResult.diamondsAwarded;
              setDiamondsEarnedRun(sim.runDiamonds);
              soundEngine.play('milestone');
              const dLabel =
                milestoneResult.diamondsAwarded === 1
                  ? '+1 Diamond! (200 Pillars)'
                  : `+${milestoneResult.diamondsAwarded} Diamonds!`;
              addFloatingFeedback(sim.birdX, sim.birdY - 34, dLabel, '#0284C7');
              spawnBurstParticles(
                sim.birdX,
                sim.birdY,
                ['#E0F2FE', '#38BDF8', '#FFFFFF'],
                16
              );
              enqueueBanner({
                kind: 'pillarDiamond',
                duration: 2.9,
                diamondsAwarded: milestoneResult.diamondsAwarded,
                milestonePillars: milestoneResult.latestMilestonePillars,
                dedupeKey: `pillar_diamond_${milestoneResult.newClaimedMilestones}`,
              });
            }

            if (leveledUp) {
              soundEngine.play('levelUp');
              enqueueBanner({
                kind: 'levelUp',
                duration: 2.6,
                level: nextLv,
                prevLevel: prevLv,
                dedupeKey: `level_up_${nextLv}`,
              });
            }

            checkAndUnlockAchievements(updatedSnap);
          }

          // Check obstacle collision
          if (!sim.seenPipeHit.has(pipe)) {
            let collided = false;
            if (pipe.kind === 'skyDrone') {
              const dx = sim.birdX - (pipe.x + GamePhysics.pipeWidth / 2);
              const dy = sim.birdY - gapY;
              const sumR = hitRadius + SKY_DRONE_HIT_RADIUS;
              collided = dx * dx + dy * dy < sumR * sumR;
            } else {
              const hitTop = circleIntersectsRect(
                sim.birdX,
                sim.birdY,
                hitRadius,
                pipe.x,
                -40,
                GamePhysics.pipeWidth,
                bounds.topBottom + 40
              );
              const hitBottom = circleIntersectsRect(
                sim.birdX,
                sim.birdY,
                hitRadius,
                pipe.x,
                bounds.bottomTop,
                GamePhysics.pipeWidth,
                groundTop - bounds.bottomTop
              );
              collided = hitTop || hitBottom;
            }

            if (collided) {
              sim.seenPipeHit.add(pipe);
              const dmg = GamePhysics.obstacleHeartDamage(pipe.kind);
              const label =
                pipe.kind === 'skyDrone'
                  ? 'Drone Hit'
                  : pipe.kind === 'teslaCoil'
                    ? 'Tesla Shock'
                    : 'Pillar Hit';
              handleObstacleDamage(dmg, label);
            }
          }
        }

        // Move & collect Golden Coins
        const coinMagnet = activeBirdProfile.coinMagnetScale;
        for (const coin of sim.coins) {
          coin.x -= baseSpeed * dt;
          if (coin.collected) continue;
          const cy =
            coin.baseY +
            Math.sin(sim.elapsedTime * coin.bobSpeed + coin.phase) *
              coin.bobAmplitude;
          const dx = sim.birdX - coin.x;
          const dy = sim.birdY - cy;
          const pickupR = coin.collectRadius * coinMagnet;
          if (dx * dx + dy * dy <= pickupR * pickupR) {
            coin.collected = true;
            sim.runCoins += coin.value;
            setCoinsEarnedRun(sim.runCoins);
            soundEngine.play('coin');
            addFloatingFeedback(coin.x, cy - 16, `+${coin.value} Coin`, '#D97706');
            spawnBurstParticles(
              coin.x,
              cy,
              ['#FEF08A', '#F59E0B', '#FFFFFF'],
              8
            );

            const prevCoins = snapRef.current.goldenCoins;
            const nextCoins = prevCoins + coin.value;
            const promoted = RankHelper.promotedBetween(prevCoins, nextCoins);
            const updatedSnap = commitSnapshot((p) => ({
              ...p,
              goldenCoins: p.goldenCoins + coin.value,
            }));

            if (promoted) {
              const prevBadge = RankHelper.fromGoldenCoins(prevCoins);
              setRunPromotedRankLabel(promoted.label);
              soundEngine.play('rankUp');
              enqueueBanner({
                kind: 'rankUp',
                duration: 3.1,
                rankBadge: promoted,
                prevRankBadge: prevBadge,
                dedupeKey: `rank_up_${promoted.id}`,
              });
            }
            checkAndUnlockAchievements(updatedSnap);
          }
        }

        // Move & collect Diamonds
        for (const gem of sim.diamonds) {
          gem.x -= baseSpeed * dt;
          if (gem.collected) continue;
          const gy =
            gem.baseY +
            Math.sin(sim.elapsedTime * gem.bobSpeed + gem.phase) *
              gem.bobAmplitude;
          const dx = sim.birdX - gem.x;
          const dy = sim.birdY - gy;
          const pickupR = gem.collectRadius * Math.max(1, coinMagnet * 0.92);
          if (dx * dx + dy * dy <= pickupR * pickupR) {
            gem.collected = true;
            sim.runDiamonds += gem.value;
            setDiamondsEarnedRun(sim.runDiamonds);
            soundEngine.play('diamond');
            addFloatingFeedback(
              gem.x,
              gy - 16,
              gem.value === 1 ? '+1 Diamond' : `+${gem.value} Diamonds`,
              '#0284C7'
            );
            spawnBurstParticles(
              gem.x,
              gy,
              ['#E0F2FE', '#38BDF8', '#FFFFFF'],
              12
            );
            commitSnapshot((p) => ({
              ...p,
              diamonds: p.diamonds + gem.value,
              totalDiamondsCollected: p.totalDiamondsCollected + gem.value,
            }));
          }
        }

        // Ground collision
        if (sim.birdY + hitRadius >= groundTop) {
          if (sim.hearts > 1) {
            sim.birdY = groundTop - hitRadius - 4;
            sim.birdVy = -340;
            handleObstacleDamage(1, 'Ground Bounce');
          } else {
            sim.birdY = groundTop - hitRadius;
            handleObstacleDamage(sim.hearts, 'Crash');
          }
        }

        // Cleanup offscreen entities
        sim.pipes = sim.pipes.filter((p) => p.x > -140);
        sim.coins = sim.coins.filter((c) => !c.collected && c.x > -80);
        sim.diamonds = sim.diamonds.filter((d) => !d.collected && d.x > -80);
      } else if (phaseRef.current === 'dying') {
        sim.birdVy = Math.min(
          GamePhysics.maxFallSpeed * 1.25,
          sim.birdVy + GamePhysics.gravity * 1.15 * dt
        );
        sim.birdY += sim.birdVy * dt;
        sim.birdAngle = Math.min(1.4, sim.birdAngle + dt * 5);
        if (sim.birdY + 15 >= groundTop) {
          sim.birdY = groundTop - 15;
          finalizeGameOver();
        }
      }

      // Clouds, Particles, Feedbacks, Shake, Flash (skipped when paused)
      if (phaseRef.current !== 'paused') {
        for (const cloud of sim.clouds) {
          cloud.x -= baseSpeed * cloud.speedFactor * dt * 0.45;
          if (cloud.x < -80) {
            cloud.x = sim.width + 80;
          }
        }

        for (const p of sim.particles) {
          p.life -= dt;
          p.vy += p.gravity * dt;
          p.vx *= Math.max(0, 1 - p.drag * dt);
          p.x += p.vx * dt;
          p.y += p.vy * dt;
          p.rotation += p.spin * dt;
        }
        sim.particles = sim.particles.filter((p) => p.life > 0);

        for (const fb of sim.feedbacks) {
          fb.life -= dt;
          fb.y -= 36 * dt;
        }
        sim.feedbacks = sim.feedbacks.filter((fb) => fb.life > 0);

        sim.flashAlpha = Math.max(0, sim.flashAlpha - dt * 2.4);
        sim.shakeTimer = Math.max(0, sim.shakeTimer - dt);
      }

      const shakeX =
        sim.shakeTimer > 0 ? (Math.random() - 0.5) * 2 * sim.shakeAmp : 0;
      const shakeY =
        sim.shakeTimer > 0 ? (Math.random() - 0.5) * 2 * sim.shakeAmp : 0;

      // Render Canvas
      const canvas = canvasRef.current;
      if (canvas) {
        const ctx = canvas.getContext('2d');
        if (ctx) {
          const dpr = canvas.width / Math.max(1, sim.width);
          ctx.save();
          ctx.scale(dpr, dpr);
          renderFlappyScene(ctx, {
            width: sim.width,
            height: sim.height,
            elapsedTime: sim.elapsedTime,
            worldScroll: sim.worldScroll,
            birdX: sim.birdX,
            birdY: sim.birdY,
            birdAngle: sim.birdAngle,
            wingPhase: sim.wingPhase,
            flapSquash: sim.flapSquash,
            hatBounce: sim.hatBounce,
            birdProfile: activeBirdProfile,
            pipes: sim.pipes,
            coins: sim.coins,
            diamonds: sim.diamonds,
            clouds: sim.clouds,
            particles: sim.particles,
            feedbacks: sim.feedbacks,
            flashAlpha: sim.flashAlpha,
            shakeX,
            shakeY,
            gameMap: map,
            graphicsQuality: curSnap.graphicsQuality,
            invulnTimer: sim.invulnTimer,
          });
          ctx.restore();
        }
      }

      rafId = requestAnimationFrame(step);
    };

    rafId = requestAnimationFrame(step);
    return () => cancelAnimationFrame(rafId);
  }, [
    activeBirdProfile,
    addFloatingFeedback,
    checkAndUnlockAchievements,
    commitSnapshot,
    enqueueBanner,
    finalizeGameOver,
    spawnBurstParticles,
  ]);

  const rankBadge = RankHelper.fromGoldenCoins(snapshot.goldenCoins);
  const rankMeta = RANK_CATEGORY_META[rankBadge.category];
  const pillarsIn200 =
    snapshot.totalPillars % CoinProgression.pillarsPerMilestoneDiamond;

  const stopProp = (e: React.SyntheticEvent) => {
    e.stopPropagation();
  };

  return (
    <div
      ref={containerRef}
      onPointerDown={() => performFlap()}
      className="relative h-full w-full overflow-hidden select-none"
    >
      <canvas ref={canvasRef} className="block h-full w-full cursor-pointer" />

      {/* =====================================================================
          READY / HOME LAUNCHER HUD
          ===================================================================== */}
      {phase === 'ready' && (
        <div className="pointer-events-none fixed inset-0 z-10 flex flex-col justify-between p-3 sm:p-5">
          {/* Top Bar */}
          <div
            onPointerDown={stopProp}
            className="pointer-events-auto flex flex-wrap items-center justify-between gap-2"
          >
            <div className="flex items-center gap-1.5 sm:gap-2">
              <button
                type="button"
                onClick={() => setRankModalOpen(true)}
                style={{
                  backgroundColor: rankMeta.badgeBgColor,
                  borderColor: rankMeta.primaryColor,
                }}
                className="press-depth-3d flex items-center gap-1.5 rounded-2xl border-2 px-2.5 py-1 shadow-md"
              >
                <RankBadgeIcon badge={rankBadge} size={24} />
                <span
                  style={{ color: rankMeta.darkColor }}
                  className="text-[11.5px] font-black"
                >
                  {rankBadge.label}
                </span>
              </button>

              <button
                type="button"
                onClick={() => setLevelModalOpen(true)}
                className="press-depth-3d flex items-center gap-1 rounded-2xl border-2 border-amber-400 bg-[#0F172A]/90 px-2.5 py-1 text-[11.5px] font-black text-white shadow-md"
              >
                <span className="text-amber-300">LV</span>
                <span>{snapshot.currentLevel}</span>
              </button>
            </div>

            <div className="flex items-center gap-1.5 sm:gap-2">
              <button
                type="button"
                onClick={() => setCoinsModalOpen(true)}
                className="press-depth-3d flex items-center gap-1.5 rounded-2xl border-2 border-amber-400 bg-white/95 px-2.5 py-1 text-[12px] font-black text-amber-950 shadow-md"
              >
                <CoinIcon size={16} />
                <span>{snapshot.goldenCoins}</span>
              </button>

              <button
                type="button"
                onClick={() => {
                  setStoreInitialTab('maps');
                  setStoreOpen(true);
                }}
                className="press-depth-3d flex items-center gap-1.5 rounded-2xl border-2 border-sky-400 bg-white/95 px-2.5 py-1 text-[12px] font-black text-sky-950 shadow-md"
              >
                <DiamondIcon size={16} />
                <span>{snapshot.diamonds}</span>
              </button>

              <button
                type="button"
                onClick={() =>
                  commitSnapshot((p) => ({ ...p, muted: !p.muted }))
                }
                aria-label={snapshot.muted ? 'Unmute Audio' : 'Mute Audio'}
                className="press-depth-3d rounded-2xl border-2 border-white bg-white/90 px-2.5 py-1 text-[11.5px] font-black text-[#15325B] shadow-md"
              >
                {snapshot.muted ? 'Muted' : 'Sound On'}
              </button>
            </div>
          </div>

          {/* Center Title + Mode + Play */}
          <div
            onPointerDown={stopProp}
            className="pointer-events-auto mx-auto flex w-full max-w-[380px] flex-col items-center text-center"
          >
            <div className="animate-float-slow mb-2 flex flex-col items-center">
              {!logoError ? (
                <img
                  src="/app-logo.png"
                  alt="Tap Flying Bird"
                  onError={() => setLogoError(true)}
                  className="h-16 w-16 rounded-2xl border-2 border-white object-cover shadow-lg sm:h-20 sm:w-20"
                />
              ) : (
                <div className="flex h-16 w-16 items-center justify-center rounded-2xl border-2 border-white bg-sky-400 shadow-lg">
                  <DiamondIcon size={32} />
                </div>
              )}
              <h1 className="font-display text-outline-white mt-2 text-[34px] font-black tracking-tight text-[#15325B] sm:text-[42px]">
                Tap Flying Bird
              </h1>
              <div className="mt-1 flex flex-wrap items-center justify-center gap-1.5">
                <span className="rounded-xl border border-white/80 bg-white/85 px-2.5 py-0.5 text-[11px] font-black text-[#15325B] shadow-xs">
                  #{activeMap.stageNumber} {activeMap.label}
                </span>
                <span className="flex items-center gap-1 rounded-xl border border-sky-300 bg-sky-50/95 px-2.5 py-0.5 text-[11px] font-black text-sky-900 shadow-xs">
                  <DiamondIcon size={12} />
                  {pillarsIn200}/200 Pillars
                </span>
              </div>
            </div>

            {/* Game Mode Selector */}
            <div className="mb-3 grid w-full grid-cols-2 gap-2 rounded-2xl border border-white/80 bg-white/85 p-1.5 shadow-md backdrop-blur-xs">
              {GAME_MODE_VALUES.map((m: GameMode) => {
                const cfg = GAME_MODE_CONFIG[m];
                const active = snapshot.mode === m;
                return (
                  <button
                    key={m}
                    type="button"
                    onClick={() => {
                      soundEngine.play('swoosh');
                      commitSnapshot((p) => ({ ...p, mode: m }));
                    }}
                    className={`rounded-xl py-2 text-[12.5px] font-black transition ${
                      active
                        ? 'bg-[#15325B] text-white shadow-sm'
                        : 'text-[#15325B] hover:bg-white'
                    }`}
                  >
                    {cfg.label}
                  </button>
                );
              })}
            </div>

            {/* Primary Play CTA */}
            <button
              type="button"
              onClick={() => startNewRun(true)}
              className="press-depth-3d relative w-full overflow-hidden rounded-2xl border-b-[4px] border-amber-700 bg-gradient-to-b from-amber-400 to-amber-500 py-3.5 text-[20px] font-black text-white shadow-xl hover:brightness-105"
            >
              <span className="relative z-10">Play</span>
              <span className="animate-sheen pointer-events-none absolute inset-y-0 left-0 w-1/3 bg-white/30" />
            </button>

            {/* Secondary Actions */}
            <div className="mt-2.5 grid w-full grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={() => {
                  soundEngine.play('swoosh');
                  setStoreInitialTab('maps');
                  setStoreOpen(true);
                }}
                className="press-depth-3d rounded-2xl border-b-[3px] border-sky-800 bg-sky-600 py-2.5 text-[14px] font-black text-white shadow-md hover:bg-sky-500"
              >
                Store
              </button>
              <button
                type="button"
                onClick={() => {
                  soundEngine.play('swoosh');
                  setHomeOpen(true);
                }}
                className="press-depth-3d rounded-2xl border-b-[3px] border-slate-300 bg-white py-2.5 text-[14px] font-black text-[#15325B] shadow-md hover:bg-slate-50"
              >
                Home & Profile
              </button>
            </div>
          </div>

          {/* Bottom Ready Hint */}
          <div className="flex justify-center">
            <span className="rounded-xl border border-white/75 bg-white/80 px-3.5 py-1 text-[11.5px] font-black text-[#15325B] shadow-xs">
              Tap Play, Sky, Or Space · Best: {snapshot.bestScore}
            </span>
          </div>
        </div>
      )}

      {/* =====================================================================
          IN-FLIGHT & PAUSE HUD
          ===================================================================== */}
      {(phase === 'playing' || phase === 'paused' || phase === 'dying') && (
        <div className="pointer-events-none fixed inset-0 z-10 flex flex-col justify-between p-3 sm:p-4">
          <div>
            {/* Row 1 */}
            <div className="flex items-start justify-between gap-2">
              <div className="flex items-center gap-1.5">
                <div
                  style={{
                    backgroundColor: rankMeta.badgeBgColor,
                    borderColor: rankMeta.primaryColor,
                  }}
                  className="flex items-center gap-1 rounded-xl border-2 px-2 py-1 shadow-sm"
                >
                  <RankBadgeIcon badge={rankBadge} size={20} />
                  <span
                    style={{ color: rankMeta.darkColor }}
                    className="text-[10.5px] font-black"
                  >
                    {rankBadge.shortLabel}
                  </span>
                </div>
                <div className="rounded-xl border border-amber-400 bg-[#0F172A]/85 px-2 py-1 text-[10.5px] font-black text-white shadow-sm">
                  LV {snapshot.currentLevel}
                </div>
              </div>

              <div className="font-display text-outline-white text-[36px] font-black leading-none text-[#15325B] sm:text-[42px]">
                {score}
              </div>

              <div
                onPointerDown={stopProp}
                className="pointer-events-auto flex items-center gap-1.5"
              >
                <div className="flex items-center gap-1 rounded-xl border border-amber-400 bg-white/95 px-2 py-1 text-[11.5px] font-black text-amber-950 shadow-sm">
                  <CoinIcon size={14} />
                  <span>{snapshot.goldenCoins}</span>
                </div>

                <button
                  type="button"
                  onClick={() =>
                    commitSnapshot((p) => ({ ...p, muted: !p.muted }))
                  }
                  className="rounded-xl border border-white bg-white/90 px-2 py-1 text-[10.5px] font-black text-[#15325B] shadow-sm"
                >
                  {snapshot.muted ? 'Off' : 'Sfx'}
                </button>

                <button
                  type="button"
                  onClick={() => {
                    if (phaseRef.current === 'playing') {
                      phaseRef.current = 'paused';
                      setPhase('paused');
                    } else if (phaseRef.current === 'paused') {
                      phaseRef.current = 'playing';
                      setPhase('playing');
                    }
                  }}
                  className="rounded-xl border border-white bg-white/95 px-2.5 py-1 text-[11px] font-black text-[#15325B] shadow-sm"
                >
                  {phase === 'paused' ? 'Resume' : 'Pause'}
                </button>
              </div>
            </div>

            {/* Row 2: Hearts + Diamonds + 200-Pillar Bonus */}
            <div className="mt-2 flex items-center justify-between gap-2">
              <div className="flex items-center gap-1 rounded-xl border border-white/80 bg-white/85 px-2.5 py-1 shadow-xs">
                {Array.from({ length: GamePhysics.maxLifelineHearts }).map(
                  (_, idx) => (
                    <HeartIcon
                      key={idx}
                      size={15}
                      filled={idx < hearts}
                    />
                  )
                )}
              </div>

              <div className="flex items-center gap-1.5">
                <div className="flex items-center gap-1 rounded-xl border border-sky-300 bg-white/90 px-2.5 py-1 text-[11px] font-black text-sky-900 shadow-xs">
                  <span>{pillarsIn200}/200</span>
                </div>
                <div className="flex items-center gap-1 rounded-xl border border-sky-400 bg-white/95 px-2.5 py-1 text-[11.5px] font-black text-sky-950 shadow-xs">
                  <DiamondIcon size={14} />
                  <span>{snapshot.diamonds}</span>
                </div>
              </div>
            </div>
          </div>

          {toastAchievement && (
            <div className="mx-auto mb-4 rounded-2xl border-2 border-emerald-400 bg-emerald-50/95 px-4 py-2 text-center shadow-lg">
              <p className="text-[10px] font-black text-emerald-700">
                Achievement Unlocked!
              </p>
              <p className="text-[13px] font-black text-[#15325B]">
                {toastAchievement.title} · +{toastAchievement.diamondReward}{' '}
                Diamonds
              </p>
            </div>
          )}
        </div>
      )}

      {/* Milestone Banner */}
      <MilestoneBanner event={activeBanner} />

      {/* =====================================================================
          PAUSE OVERLAY
          ===================================================================== */}
      {phase === 'paused' && !anyModalOpen && (
        <div
          onPointerDown={stopProp}
          className="fixed inset-0 z-20 flex items-center justify-center bg-[#15325B]/50 p-4 backdrop-blur-[2px]"
        >
          <div className="w-full max-w-[330px] rounded-[24px] border-2 border-white bg-white p-5 text-center shadow-2xl">
            <h2 className="font-display text-[24px] font-black text-[#15325B]">
              Game Paused
            </h2>
            <p className="mt-1 text-[12px] font-bold text-slate-500">
              Score {score} · Best {snapshot.bestScore}
            </p>
            <div className="mt-4 space-y-2">
              <button
                type="button"
                onClick={() => {
                  phaseRef.current = 'playing';
                  setPhase('playing');
                }}
                className="press-depth-3d w-full rounded-xl border-b-[3px] border-sky-800 bg-sky-600 py-2.5 text-[14px] font-black text-white hover:bg-sky-500"
              >
                Resume
              </button>
              <button
                type="button"
                onClick={() => startNewRun(true)}
                className="press-depth-3d w-full rounded-xl border-b-[3px] border-amber-700 bg-amber-500 py-2.5 text-[14px] font-black text-white hover:bg-amber-400"
              >
                Restart
              </button>
              <button
                type="button"
                onClick={() => setSettingsModalOpen(true)}
                className="w-full rounded-xl border border-slate-200 bg-slate-100 py-2.5 text-[13px] font-black text-[#15325B] hover:bg-slate-200"
              >
                Settings & Audio
              </button>
              <button
                type="button"
                onClick={resetToReady}
                className="w-full rounded-xl border border-slate-200 bg-white py-2 text-[13px] font-black text-slate-600 hover:bg-slate-50"
              >
                Home
              </button>
            </div>
          </div>
        </div>
      )}

      {/* =====================================================================
          GAME OVER OVERLAY
          ===================================================================== */}
      {phase === 'gameOver' && !anyModalOpen && (
        <div
          onPointerDown={stopProp}
          className="fixed inset-0 z-20 flex items-center justify-center bg-[#15325B]/55 p-4 backdrop-blur-[2px]"
        >
          <div className="w-full max-w-[380px] rounded-[26px] border-2 border-white bg-white p-5 shadow-2xl">
            <div className="text-center">
              <h2 className="font-display text-[28px] font-black text-[#15325B]">
                Game Over
              </h2>
              <div className="mt-1 inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-slate-50 px-3 py-1">
                <RankBadgeIcon badge={rankBadge} size={22} />
                <span className="text-[12px] font-black text-[#15325B]">
                  Current Rank: {rankBadge.label}
                </span>
              </div>
            </div>

            <div className="mt-3.5 grid grid-cols-2 gap-2.5">
              <div className="rounded-2xl border border-sky-200 bg-sky-50 p-3 text-center">
                <p className="text-[11px] font-extrabold text-sky-700">Score</p>
                <p className="text-[28px] font-black leading-tight text-[#15325B]">
                  {score}
                </p>
              </div>
              <div className="rounded-2xl border border-amber-200 bg-amber-50 p-3 text-center">
                <div className="flex items-center justify-center gap-1">
                  <p className="text-[11px] font-extrabold text-amber-800">
                    Best
                  </p>
                  {isNewBest && (
                    <span className="rounded bg-rose-500 px-1.5 py-0.5 text-[9px] font-black text-white">
                      New
                    </span>
                  )}
                </div>
                <p className="text-[28px] font-black leading-tight text-amber-950">
                  {snapshot.bestScore}
                </p>
              </div>
            </div>

            <div className="mt-2.5 grid grid-cols-3 gap-2 text-center">
              <div className="rounded-xl border border-slate-200 bg-slate-50 p-2">
                <p className="text-[9.5px] font-extrabold text-slate-500">
                  Coins Earned
                </p>
                <p className="mt-0.5 flex items-center justify-center gap-1 text-[13px] font-black text-amber-900">
                  <CoinIcon size={13} />+{coinsEarnedRun}
                </p>
              </div>
              <div className="rounded-xl border border-slate-200 bg-slate-50 p-2">
                <p className="text-[9.5px] font-extrabold text-slate-500">
                  Diamonds
                </p>
                <p className="mt-0.5 flex items-center justify-center gap-1 text-[13px] font-black text-sky-900">
                  <DiamondIcon size={13} />+{diamondsEarnedRun}
                </p>
              </div>
              <div className="rounded-xl border border-slate-200 bg-slate-50 p-2">
                <p className="text-[9.5px] font-extrabold text-slate-500">
                  Distance
                </p>
                <p className="mt-0.5 text-[13px] font-black text-[#15325B]">
                  {runDistanceMeters}m
                </p>
              </div>
            </div>

            {runPromotedRankLabel && (
              <div className="mt-2.5 rounded-xl border border-amber-300 bg-amber-50 px-3 py-2 text-center text-[11.5px] font-black text-amber-900">
                Rank Promotion: {runPromotedRankLabel}!
              </div>
            )}

            {runAchievements.length > 0 && (
              <div className="mt-2 rounded-xl border border-emerald-300 bg-emerald-50 px-3 py-2 text-center text-[11px] font-extrabold text-emerald-900">
                Unlocked: {runAchievements.map((a) => a.title).join(', ')}
              </div>
            )}

            <div className="mt-4 grid grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={() => {
                  setStoreInitialTab('maps');
                  setStoreOpen(true);
                }}
                className="press-depth-3d rounded-xl border-b-[3px] border-sky-800 bg-sky-600 py-2.5 text-[13.5px] font-black text-white hover:bg-sky-500"
              >
                Store
              </button>
              <button
                type="button"
                onClick={() => startNewRun(true)}
                className="press-depth-3d rounded-xl border-b-[3px] border-amber-700 bg-amber-500 py-2.5 text-[13.5px] font-black text-white hover:bg-amber-400"
              >
                Play Again
              </button>
            </div>

            <button
              type="button"
              onClick={resetToReady}
              className="mt-2 w-full rounded-xl py-1.5 text-[12px] font-black text-slate-500 hover:text-[#15325B]"
            >
              Back To Title Screen
            </button>
          </div>
        </div>
      )}

      {/* =====================================================================
          MODALS
          ===================================================================== */}
      <StoreModal
        open={storeOpen}
        initialTab={storeInitialTab}
        selectedMapId={snapshot.selectedMap}
        selectedBirdId={
          (BIRD_SKINS.some((b) => b.id === snapshot.selectedBird)
            ? snapshot.selectedBird
            : 'skyCap') as BirdSkinId
        }
        selectedPremiumId={
          PREMIUM_BIRD_SKINS.some((p) => p.id === snapshot.selectedPremiumBird)
            ? (snapshot.selectedPremiumBird as PremiumBirdSkinId)
            : null
        }
        diamonds={snapshot.diamonds}
        goldenCoins={snapshot.goldenCoins}
        unlockedMaps={snapshot.unlockedMaps}
        purchasedBirds={snapshot.purchasedBirds}
        birdUpgrades={snapshot.birdUpgrades}
        onClose={() => setStoreOpen(false)}
        onUpdateStoreState={(patch) => {
          const next = commitSnapshot((prev) => ({
            ...prev,
            diamonds: patch.diamonds ?? prev.diamonds,
            unlockedMaps: patch.unlockedMaps ?? prev.unlockedMaps,
            purchasedBirds: patch.purchasedBirds ?? prev.purchasedBirds,
            birdUpgrades: patch.birdUpgrades ?? prev.birdUpgrades,
            selectedMap: patch.selectedMapId ?? prev.selectedMap,
            selectedBird: patch.selectedBirdId ?? prev.selectedBird,
            selectedPremiumBird:
              patch.selectedPremiumId !== undefined
                ? patch.selectedPremiumId
                : prev.selectedPremiumBird,
          }));
          checkAndUnlockAchievements(next);
        }}
        onExchangeCoinsForDiamond={handleExchangeCoinsForDiamond}
      />

      <HomeDashboard
        open={homeOpen}
        snapshot={snapshot}
        onClose={() => setHomeOpen(false)}
        onUpdatePlayerName={(name) =>
          commitSnapshot((p) => ({ ...p, playerName: name }))
        }
        onOpenAchievements={() => setAchievementsModalOpen(true)}
        onOpenRankLadder={() => setRankModalOpen(true)}
        onToggleSfx={() =>
          commitSnapshot((p) => ({ ...p, sfxEnabled: !p.sfxEnabled }))
        }
        onToggleBgm={() =>
          commitSnapshot((p) => ({ ...p, bgmEnabled: !p.bgmEnabled }))
        }
        onToggleMuted={() =>
          commitSnapshot((p) => ({ ...p, muted: !p.muted }))
        }
        onSelectDifficulty={(d: DifficultyLevel) =>
          commitSnapshot((p) => ({ ...p, difficulty: d }))
        }
        onSelectGraphicsQuality={(q: GraphicsQuality) =>
          commitSnapshot((p) => ({ ...p, graphicsQuality: q }))
        }
        onExchangeCoinsForDiamond={handleExchangeCoinsForDiamond}
      />

      <RankLadderModal
        open={rankModalOpen}
        goldenCoins={snapshot.goldenCoins}
        onClose={() => setRankModalOpen(false)}
      />

      <LevelProgressModal
        open={levelModalOpen}
        snapshot={snapshot}
        onOpenAchievements={() => {
          setLevelModalOpen(false);
          setAchievementsModalOpen(true);
        }}
        onClose={() => setLevelModalOpen(false)}
      />

      <CoinsRewardsModal
        open={coinsModalOpen}
        goldenCoins={snapshot.goldenCoins}
        diamonds={snapshot.diamonds}
        onOpenRankLadder={() => {
          setCoinsModalOpen(false);
          setRankModalOpen(true);
        }}
        onExchangeCoinsForDiamond={handleExchangeCoinsForDiamond}
        onClose={() => setCoinsModalOpen(false)}
      />

      <AchievementsModal
        open={achievementsModalOpen}
        unlockedIds={snapshot.unlockedAchievements}
        onClose={() => setAchievementsModalOpen(false)}
      />

      <SettingsModal
        open={settingsModalOpen}
        snapshot={snapshot}
        onToggleSfx={() =>
          commitSnapshot((p) => ({ ...p, sfxEnabled: !p.sfxEnabled }))
        }
        onToggleBgm={() =>
          commitSnapshot((p) => ({ ...p, bgmEnabled: !p.bgmEnabled }))
        }
        onToggleMuted={() =>
          commitSnapshot((p) => ({ ...p, muted: !p.muted }))
        }
        onSelectDifficulty={(d: DifficultyLevel) =>
          commitSnapshot((p) => ({ ...p, difficulty: d }))
        }
        onSelectGraphicsQuality={(q: GraphicsQuality) =>
          commitSnapshot((p) => ({ ...p, graphicsQuality: q }))
        }
        onClose={() => setSettingsModalOpen(false)}
      />
    </div>
  );
}

export default App;
