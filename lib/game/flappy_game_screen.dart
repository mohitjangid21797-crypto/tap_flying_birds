import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ads/ad_config.dart';
import '../ads/ads_manager.dart';
import '../ads/life_revive_ad.dart';
import '../ads/rewarded_ad_button.dart';
import '../ads/rewarded_ads.dart';
import '../ads/ui_banner_ad.dart';
import 'bird_shop.dart';
import 'coin_icon.dart';
import 'diamond_icon.dart';
import 'game_config.dart';
import 'game_state.dart';
import 'heart_icon.dart';
import 'home_dashboard_screen.dart';
import 'pixel_sprites.dart';
import 'progress_storage.dart';
import 'sfx.dart';
import 'splash_screen.dart';
import 'store_screen.dart';
import 'ui_3d.dart';

class FlappyGameScreen extends StatefulWidget {
  const FlappyGameScreen({
    super.key,
    this.bootPayload,
  });

  final SplashBootPayload? bootPayload;

  @override
  State<FlappyGameScreen> createState() => _FlappyGameScreenState();
}

class _FlappyGameScreenState extends State<FlappyGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();
  late final SoundController _sfx =
      widget.bootPayload?.sfx ?? SoundController();
  late final ProgressStorageService _progressStorage =
      widget.bootPayload?.progressStorage ?? ProgressStorageService(_sfx);
  final AdsManager _adsManager = AdsManager.instance;
  final math.Random _rng = math.Random();

  Duration? _lastTick;
  double _elapsedTime = 0.0;
  double _worldScroll = 0.0;

  GamePhase _phase = GamePhase.ready;

  GameMode? _selectedMode;
  GameMode get _mode => _selectedMode ?? GameMode.classic;
  set _mode(GameMode value) => _selectedMode = value;

  String _playerName = PlayerProgressSnapshot.defaultPlayerName;

  BirdSkin? _selectedSkin;
  BirdSkin get _birdSkin => _selectedSkin ?? BirdSkin.skyCap;
  set _birdSkin(BirdSkin value) => _selectedSkin = value;

  PremiumBirdSkin? _selectedPremiumSkin;
  int _diamonds = 0;
  final ValueNotifier<int> _diamondsNotifier = ValueNotifier<int>(0);
  int _totalDiamondsCollected = 0;
  int _totalPillars = 0;
  int _claimedPillarMilestones = 0;
  List<int> _claimedLevelRewards = <int>[];
  bool _isExchangingCoins = false;
  String? _coinsModalExchangeMessage;
  bool _coinsModalExchangeIsError = false;
  int _currentLevel = 1;
  int _highestLevel = 1;
  int _bestDistance = 0;
  int _totalDistance = 0;
  int _distanceMeters = 0;
  double _runDistanceOffset = 0.0;
  int _pillarsClearedRun = 0;
  int _diamondsEarnedRun = 0;
  int _totalLifelinesUsed = 0;
  int _lifelinesToReachLevel = 0;
  List<String> _purchasedBirds = <String>[BirdSkin.skyCap.name];
  List<String> _unlockedMaps = <String>[GameMap.skyPastel.id];
  List<String> _unlockedAchievements = <String>[];
  Map<String, int> _birdUpgrades = <String, int>{};

  String get _activeBirdKey => _selectedPremiumSkin?.name ?? _birdSkin.name;

  int get _currentBirdUpgradeLevel =>
      CoinProgression.birdUpgradeLevelFor(_activeBirdKey, _birdUpgrades);

  ActiveBirdProfile get _activeBirdProfile => ActiveBirdProfile.resolve(
        _birdSkin,
        _selectedPremiumSkin,
        _currentBirdUpgradeLevel,
      );

  GameMap? _selectedMapVal;
  GameMap get _selectedMap => _selectedMapVal ?? GameMap.skyPastel;
  set _selectedMap(GameMap value) => _selectedMapVal = value;

  DifficultyLevel? _selectedDifficultyVal;
  DifficultyLevel get _difficulty =>
      _selectedDifficultyVal ?? DifficultyLevel.normal;
  set _difficulty(DifficultyLevel value) => _selectedDifficultyVal = value;

  GraphicsQuality _graphicsQuality = GraphicsQuality.high;

  Size _viewport = const Size(800, 600);
  double _birdY = 240.0;
  double _birdVelocity = 0.0;
  double _birdAngle = 0.0;

  double? _wingPhaseVal;
  double get _wingPhase => _wingPhaseVal ?? 0.0;
  set _wingPhase(double value) => _wingPhaseVal = value;

  double? _flapSquashVal;
  double get _flapSquash => _flapSquashVal ?? 0.0;
  set _flapSquash(double value) => _flapSquashVal = value;

  double? _hatBounceVal;
  double get _hatBounce => _hatBounceVal ?? 0.0;
  set _hatBounce(double value) => _hatBounceVal = value;

  double? _scorePopVal;
  double get _scorePop => _scorePopVal ?? 0.0;
  set _scorePop(double value) => _scorePopVal = value;

  int _score = 0;
  int _bestScore = 0;
  int _hearts = GamePhysics.maxLifelineHearts;
  double _invulnTimer = 0.0;
  int _goldenCoins = 0;
  int _goldenCoinsEarnedRun = 0;

  int get _playerLevel => math.max(
        _currentLevel,
        CoinProgression.levelFromTotalPillars(_totalPillars),
      );

  RankBadge get _currentRankBadge => RankBadge.fromGoldenCoins(_goldenCoins);

  static const double _levelBannerDuration = 2.0;
  static const double _rankBannerDuration = 2.6;

  MilestoneBannerEvent? _activeMilestone;
  double _milestoneTimer = 0.0;
  final List<MilestoneBannerEvent> _milestoneQueue = <MilestoneBannerEvent>[];
  final Set<String> _shownMilestoneKeys = <String>{};
  double _achievementBannerTimer = 0.0;
  String? _bannerAchievementText;
  RankBadge? _runUnlockedRank;
  List<AchievementDef> _runUnlockedAchievements = <AchievementDef>[];

  int _pillarsSinceLastCoin = 0;
  int _pillarsSinceLastDiamond = 0;
  int _coinClusterCooldownPillars = 0;

  int? _pipesSpawnedVal;
  int get _pipesSpawnedCount => _pipesSpawnedVal ?? 0;
  set _pipesSpawnedCount(int value) => _pipesSpawnedVal = value;

  bool _isNewBest = false;
  bool _showHomeScreen = false;
  bool _showRankLadder = false;
  bool _showLevelModal = false;
  bool _showCoinsModal = false;
  bool _showAchievementsModal = false;
  bool _showSettingsModal = false;
  String? _reviveStatusMessage;
  double _reviveCountdownTimer = 0.0;
  int _reviveCountdownStep = 0;
  double _reviveGoBannerTimer = 0.0;
  bool _isStoreRouteOpen = false;
  bool _isTopBannerVisible = false;

  /// Shows the compact top banner above the game viewport while preserving
  /// every game element below it. Automatically hides when StoreScreen (which
  /// owns its own banner slot) or a full-screen ad is active.
  bool get _shouldShowTopBanner =>
      !_isStoreRouteOpen && !_adsManager.isFullScreenAdShowing;
  int? _completedLevelPending;
  int? _nextLevelPending;
  LevelUpRewardResult? _pendingLevelReward;
  String? _levelBonusStatusMessage;
  bool _levelBonusClaimedForPending = false;
  bool _continuingLevelTransition = false;

  double _gameOverCooldown = 0.0;
  double _flashAlpha = 0.0;
  double _shakeTimer = 0.0;
  Offset _shakeOffset = Offset.zero;

  final List<PipePair> _pipes = [];
  List<CoinPickup>? _coinsList;
  List<CoinPickup> get _coins => _coinsList ??= <CoinPickup>[];

  List<DiamondPickup>? _diamondPickupsList;
  List<DiamondPickup> get _diamondPickups =>
      _diamondPickupsList ??= <DiamondPickup>[];

  List<SkyCloud>? _cloudsList;
  List<SkyCloud> get _clouds => _cloudsList ??= _createDefaultClouds();

  final List<FlapParticle> _particles = [];
  List<FloatingFeedback>? _feedbacksList;
  List<FloatingFeedback> get _feedbacks =>
      _feedbacksList ??= <FloatingFeedback>[];

  double? _lastGapY;

  double? _trailEmitAccumVal;
  double get _trailEmitAccum => _trailEmitAccumVal ?? 0.0;
  set _trailEmitAccum(double value) => _trailEmitAccumVal = value;
  double _bokehAlpha = 0.0;

  PlayerProgressSnapshot _buildProgressSnapshot() {
    final int resolvedLv = _playerLevel;
    return PlayerProgressSnapshot(
      version: PlayerProgressSnapshot.saveVersion,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
      playerName: _playerName,
      currentLevel: resolvedLv,
      highestLevel: math.max(_highestLevel, resolvedLv),
      bestScore: _bestScore,
      bestDistance: _bestDistance,
      totalDistance: _totalDistance,
      totalPillars: _totalPillars,
      claimedPillarMilestones: _claimedPillarMilestones,
      claimedLevelRewards: _claimedLevelRewards,
      totalDiamondsCollected: _totalDiamondsCollected,
      diamonds: _diamonds,
      goldenCoins: _goldenCoins,
      totalLifelinesUsed: _totalLifelinesUsed,
      lifelinesToReachLevel: _lifelinesToReachLevel,
      unlockedMaps: _unlockedMaps,
      purchasedBirds: _purchasedBirds,
      birdUpgrades: _birdUpgrades,
      selectedMap: _selectedMap.id,
      selectedBird: _birdSkin.name,
      selectedPremiumBird: _selectedPremiumSkin?.name,
      unlockedAchievements: _unlockedAchievements,
      difficulty: _difficulty.name,
      mode: _mode.name,
      muted: _sfx.muted,
      sfxEnabled: _sfx.sfxEnabled,
      bgmEnabled: _sfx.bgmEnabled,
      graphicsQuality: _graphicsQuality.name,
    );
  }

  void _persistProgress({bool immediate = true}) {
    final PlayerProgressSnapshot saved = _progressStorage.saveSnapshot(
      _buildProgressSnapshot(),
      immediate: immediate,
    );
    _currentLevel = saved.currentLevel;
    _highestLevel = saved.highestLevel;
    _bestScore = saved.bestScore;
    _bestDistance = saved.bestDistance;
    _totalDistance = saved.totalDistance;
    _totalPillars = saved.totalPillars;
    _claimedPillarMilestones = saved.claimedPillarMilestones;
    _claimedLevelRewards = List<int>.from(saved.claimedLevelRewards);
    _totalDiamondsCollected = saved.totalDiamondsCollected;
    _diamondsNotifier.value = _diamonds;
    _goldenCoins = saved.goldenCoins;
    _totalLifelinesUsed = saved.totalLifelinesUsed;
    _lifelinesToReachLevel = saved.lifelinesToReachLevel;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final SplashBootPayload? boot = widget.bootPayload;
    final PlayerProgressSnapshot snap =
        boot?.snapshot ?? _progressStorage.load();

    _playerName = snap.playerName;
    _bestScore = snap.bestScore;
    _bestDistance = snap.bestDistance;
    _totalDistance = snap.totalDistance;
    _totalPillars = snap.totalPillars;
    _claimedPillarMilestones = snap.claimedPillarMilestones;
    _claimedLevelRewards = List<int>.from(snap.claimedLevelRewards);
    _currentLevel = snap.currentLevel;
    _highestLevel = snap.highestLevel;
    _diamonds = snap.diamonds;
    _diamondsNotifier.value = snap.diamonds;
    _totalDiamondsCollected = snap.totalDiamondsCollected;
    _goldenCoins = snap.goldenCoins;
    _totalLifelinesUsed = snap.totalLifelinesUsed;
    _lifelinesToReachLevel = snap.lifelinesToReachLevel;
    _unlockedMaps = List<String>.from(snap.unlockedMaps);
    _purchasedBirds = List<String>.from(snap.purchasedBirds);
    _birdUpgrades = Map<String, int>.from(snap.birdUpgrades);
    _unlockedAchievements = List<String>.from(snap.unlockedAchievements);

    final GameMap? restoredMap = GameMap.byId(snap.selectedMap);
    if (restoredMap != null) {
      _selectedMap = restoredMap;
    }

    for (final BirdSkin b in BirdSkin.values) {
      if (b.name == snap.selectedBird) {
        _birdSkin = b;
        break;
      }
    }

    if (snap.selectedPremiumBird != null &&
        snap.selectedPremiumBird!.isNotEmpty) {
      for (final PremiumBirdSkin p in PremiumBirdSkin.values) {
        if (p.name == snap.selectedPremiumBird) {
          _selectedPremiumSkin = p;
          break;
        }
      }
    }

    for (final DifficultyLevel d in DifficultyLevel.values) {
      if (d.name == snap.difficulty) {
        _difficulty = d;
        break;
      }
    }

    final String normalizedMode = PlayerProgressSnapshot.normalizeModeName(snap.mode);
    for (final GameMode m in GameMode.values) {
      if (m.name == normalizedMode) {
        _mode = m;
        break;
      }
    }

    _sfx.muted = snap.muted;
    _sfx.sfxEnabled = snap.sfxEnabled;
    _sfx.bgmEnabled = snap.bgmEnabled;
    _graphicsQuality = GraphicsQuality.values.firstWhere(
      (GraphicsQuality q) => q.name == snap.graphicsQuality,
      orElse: () => GraphicsQuality.high,
    );

    _sfx.setSkinPitch(_activeBirdProfile.pitchScale);
    _sfx.init();
    _adsManager.setAudioPauseHook((bool adShowing) {
      _sfx.setPaused(adShowing || _phase == GamePhase.paused);
    });
    _adsManager.setReviveHandler(
      _reviveFromGameOver,
      canApply: () =>
          mounted &&
          (_phase == GamePhase.gameOver || _phase == GamePhase.dying),
    );
    _adsManager.setDiamondGrantHandler(_handleWatchAdForDiamond);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_adsManager.initialize());
    });
    _cloudsList = _createDefaultClouds();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _sfx.setPaused(
        _adsManager.isFullScreenAdShowing || _phase == GamePhase.paused,
      );
    } else {
      _sfx.setPaused(true);
      _persistProgress(immediate: true);
      _progressStorage.flush();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _adsManager.setAudioPauseHook(null);
    _adsManager.setReviveHandler(null);
    _adsManager.setDiamondGrantHandler(null);
    _diamondsNotifier.dispose();
    _persistProgress(immediate: true);
    _progressStorage.flush();
    _sfx.dispose();
    _ticker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<SkyCloud> _createDefaultClouds() {
    return [
      SkyCloud(x: 160, y: 110, scale: 1.05, speedFactor: 0.14),
      SkyCloud(x: 470, y: 82, scale: 0.85, speedFactor: 0.10),
      SkyCloud(x: 780, y: 132, scale: 1.15, speedFactor: 0.16),
    ];
  }

  double get _groundTop =>
      math.max(220.0, _viewport.height - GamePhysics.groundHeight);

  double get _birdX => (_viewport.width * 0.26).clamp(84.0, 220.0);

  bool get _isHomeMatch =>
      CoinProgression.isHomeTurfMatch(_birdSkin, _selectedMap);

  double get _effectiveGravity =>
      GamePhysics.gravity *
      _activeBirdProfile.gravityScale *
      _selectedMap.gravityScale;

  double get _effectiveHitRadius =>
      GamePhysics.birdHitRadius * _activeBirdProfile.hitRadiusScale;

  double get _baseSpeed =>
      _mode.pipeSpeedFor(_difficulty) *
      _activeBirdProfile.speedScale *
      _selectedMap.speedScale *
      _currentRankBadge.speedScale;

  double get _pipeSpacing => _mode.pipeSpacing;

  double get _currentSpeed {
    if (!_mode.accelerates) return _baseSpeed;
    return _baseSpeed + math.min(120.0, _score * 4.0);
  }

  double get _speedMultiplier => _currentSpeed / _baseSpeed;

  void _onTick(Duration elapsed) {
    final Duration? prev = _lastTick;
    _lastTick = elapsed;
    if (prev == null || _adsManager.isFullScreenAdShowing) return;

    final double rawDt = (elapsed - prev).inMicroseconds / 1000000.0;
    final double dt = rawDt.clamp(0.0, 0.033);

    setState(() {
      _update(dt);
    });
  }

  void _update(double dt) {
    if (_phase == GamePhase.paused || _adsManager.isFullScreenAdShowing) return;

    _elapsedTime += dt;
    final double targetBokeh = _phase == GamePhase.playing ? 1.0 : 0.0;
    _bokehAlpha += (targetBokeh - _bokehAlpha) * math.min(1.0, dt * 2.6);

    if (_flapSquash > 0) {
      _flapSquash = math.max(0.0, _flapSquash - dt * 5.2);
    }

    if (_hatBounce > 0) {
      _hatBounce = math.max(0.0, _hatBounce - dt * 4.0);
    }

    if (_scorePop > 0) {
      _scorePop = math.max(0.0, _scorePop - dt * 4.5);
    }

    if (_achievementBannerTimer > 0) {
      _achievementBannerTimer = math.max(0.0, _achievementBannerTimer - dt);
    }

    if (_flashAlpha > 0) {
      _flashAlpha = math.max(0.0, _flashAlpha - dt * 5.0);
    }

    if (_shakeTimer > 0) {
      _shakeTimer = math.max(0.0, _shakeTimer - dt);
      final double mag = (_shakeTimer / 0.22) * 7.0;
      _shakeOffset = Offset(
        (_rng.nextDouble() * 2 - 1) * mag,
        (_rng.nextDouble() * 2 - 1) * mag,
      );
    } else {
      _shakeOffset = Offset.zero;
    }

    for (int i = _particles.length - 1; i >= 0; i--) {
      final FlapParticle p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
        continue;
      }
      if (p.drag > 0) {
        final double damp = math.exp(-p.drag * dt);
        p.vx *= damp;
        p.vy *= damp;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.gravity * dt;
      if (p.spin != 0) {
        p.rotation += p.spin * dt;
      }
    }
    if (_particles.length > 200) {
      _particles.removeRange(0, _particles.length - 200);
    }

    for (int i = _feedbacks.length - 1; i >= 0; i--) {
      final FloatingFeedback fb = _feedbacks[i];
      fb.life -= dt;
      if (fb.life <= 0) {
        _feedbacks.removeAt(i);
        continue;
      }
      fb.y -= 42.0 * dt;
    }

    if (_phase == GamePhase.ready) {
      final double idleSpeed = _baseSpeed * 0.52;
      _worldScroll += idleSpeed * dt;
      _updateClouds(idleSpeed, dt);
      _birdY = _groundTop * 0.40 + math.sin(_elapsedTime * 5.0) * 9.0;
      _birdAngle = math.cos(_elapsedTime * 5.0) * 0.06;
      _wingPhase += dt * 11.0;
      return;
    }

    if (_phase == GamePhase.playing) {
      if (_reviveGoBannerTimer > 0.0) {
        _reviveGoBannerTimer = math.max(0.0, _reviveGoBannerTimer - dt);
      }

      if (_reviveCountdownTimer > 0.0) {
        _birdY = _groundTop * 0.42 + math.sin(_elapsedTime * 5.0) * 8.0;
        _birdAngle = math.cos(_elapsedTime * 5.0) * 0.06;
        _wingPhase += dt * 12.0;
        _invulnTimer = math.max(_invulnTimer, 2.6);

        _reviveCountdownTimer = math.max(0.0, _reviveCountdownTimer - dt);
        final int nextStep = _reviveCountdownTimer > 0.0
            ? _reviveCountdownTimer.ceil().clamp(1, 3)
            : 0;
        if (nextStep < _reviveCountdownStep) {
          _reviveCountdownStep = nextStep;
          if (nextStep > 0) {
            _sfx.play(GameSfx.score);
          } else {
            _hearts = GamePhysics.maxLifelineHearts;
            _invulnTimer = 2.6;
            _reviveGoBannerTimer = 0.55;
            _birdVelocity =
                GamePhysics.flapVelocity * _activeBirdProfile.flapScale * 0.68;
            _birdAngle = -0.26;
            _flapSquash = 0.85;
            for (int i = 0; i < 12; i++) {
              final double ang = (math.pi * 2 / 12) * i;
              final double spd = 75 + _rng.nextDouble() * 95;
              _particles.add(
                FlapParticle(
                  x: _birdX,
                  y: _birdY,
                  vx: math.cos(ang) * spd,
                  vy: math.sin(ang) * spd - 20,
                  size: 4.5 + _rng.nextDouble() * 2.5,
                  life: 0.45,
                  maxLife: 0.45,
                  color: i.isEven
                      ? const Color(0xFFFDE047)
                      : const Color(0xFFF43F5E),
                ),
              );
            }
            _sfx.play(GameSfx.flap);
            _sfx.play(GameSfx.swoosh);
          }
        }
        return;
      }

      if (_activeMilestone != null) {
        _milestoneTimer = math.max(0.0, _milestoneTimer - dt);
        if (_milestoneTimer <= 0.0) {
          _advanceMilestoneQueueOrResume();
        }
      }

      if (_invulnTimer > 0) {
        _invulnTimer = math.max(0.0, _invulnTimer - dt);
      }

      final double effectiveGravity = _effectiveGravity;

      final double speed = _currentSpeed;
      _worldScroll += speed * dt;
      final int newRunDistance = CoinProgression.distanceMetersFromScroll(
        _worldScroll - _runDistanceOffset,
      );
      if (newRunDistance > _distanceMeters) {
        _totalDistance += newRunDistance - _distanceMeters;
        _distanceMeters = newRunDistance;
        if (_distanceMeters > _bestDistance) {
          _bestDistance = _distanceMeters;
        }
        _persistProgress(immediate: false);
      }
      _updateClouds(speed, dt);
      _wingPhase += dt * (_birdVelocity < 0 ? 22.0 : 12.0);

      final double prevY = _birdY;
      _birdVelocity = math.min(
        GamePhysics.maxFallSpeed,
        _birdVelocity + effectiveGravity * dt,
      );
      _birdY += _birdVelocity * dt;

      final double minY = _effectiveHitRadius + 6.0;
      if (_birdY < minY) {
        _birdY = minY;
        if (_birdVelocity < 0) {
          _birdVelocity = 0;
        }
      }

      // Persistent fading slipstream trail whenever the bird changes altitude
      final double altitudeChange = (_birdY - prevY).abs();
      final double verticalSpeed = _birdVelocity.abs();
      if (altitudeChange > 0.2 || verticalSpeed > 32.0) {
        final double emitRate = 24.0 + math.min(36.0, verticalSpeed * 0.085);
        _trailEmitAccum += dt * emitRate;
        final bool climbing = _birdVelocity < 0;
        while (_trailEmitAccum >= 1.0) {
          _trailEmitAccum -= 1.0;
          final double life = climbing
              ? 0.56 + _rng.nextDouble() * 0.16
              : 0.46 + _rng.nextDouble() * 0.14;
          final double tailOffsetX = -17.0 + (_rng.nextDouble() * 4.0 - 2.0);
          final double tailOffsetY =
              (climbing ? 4.0 : -1.0) + (_rng.nextDouble() * 6.0 - 3.0);
          _particles.add(
            FlapParticle(
              x: _birdX + tailOffsetX,
              y: _birdY + tailOffsetY,
              vx: -speed * (0.88 + _rng.nextDouble() * 0.14),
              vy: -_birdVelocity * 0.06 + (_rng.nextDouble() * 24.0 - 12.0),
              size: (climbing ? 5.2 : 4.2) +
                  math.min(2.8, verticalSpeed * 0.004) +
                  _rng.nextDouble() * 1.6,
              life: life,
              maxLife: life,
              color: climbing
                  ? (_rng.nextDouble() < 0.55
                      ? Colors.white.withValues(alpha: 0.9)
                      : _activeBirdProfile.primaryLight)
                  : (_rng.nextDouble() < 0.65
                      ? _activeBirdProfile.primaryLight
                      : Colors.white.withValues(alpha: 0.82)),
              kind: ParticleKind.trail,
              gravity: climbing ? 22.0 : -10.0,
              drag: 0.9,
            ),
          );

          if (verticalSpeed > 260.0 && _rng.nextDouble() < 0.24) {
            final double fLife = 0.5 + _rng.nextDouble() * 0.18;
            _particles.add(
              FlapParticle(
                x: _birdX - 18.0,
                y: _birdY + (_rng.nextDouble() * 8.0 - 4.0),
                vx: -speed * (0.76 + _rng.nextDouble() * 0.18),
                vy: -_birdVelocity * 0.1 + (_rng.nextDouble() * 34.0 - 17.0),
                size: 3.6 + _rng.nextDouble() * 1.8,
                life: fLife,
                maxLife: fLife,
                color: _activeBirdProfile.primaryMid,
                kind: ParticleKind.feather,
                gravity: 40.0,
                drag: 1.0,
                rotation: _rng.nextDouble() * math.pi * 2,
                spin: (_rng.nextDouble() - 0.5) * 8.0,
              ),
            );
          }
        }
      }

      if (_birdVelocity < 90) {
        _birdAngle = (_birdAngle - dt * 6.5).clamp(-0.42, 1.32);
      } else {
        final double fallRatio =
            ((_birdVelocity - 90) / (GamePhysics.maxFallSpeed - 90))
                .clamp(0.0, 1.0);
        final double targetAngle = -0.14 + fallRatio * 1.44;
        _birdAngle += (targetAngle - _birdAngle) * math.min(1.0, dt * 8.0);
      }

      for (final PipePair pipe in _pipes) {
        pipe.x -= speed * dt;
        if (!pipe.passed && pipe.x + GamePhysics.pipeWidth / 2 < _birdX) {
          pipe.passed = true;
          _incrementScore(1, isPillarClear: true);
          _sfx.play(
            _score > 0 && _score % 10 == 0
                ? GameSfx.milestone
                : GameSfx.score,
          );
        }
      }
      _pipes.removeWhere((p) => p.x < -GamePhysics.pipeWidth - 40);

      for (final CoinPickup coin in _coins) {
        coin.x -= speed * dt;
        if (!coin.collected) {
          final double cy = coin.baseY +
              math.sin(_elapsedTime * coin.bobSpeed + coin.phase) *
                  coin.bobAmplitude;
          final double dx = coin.x - _birdX;
          final double dy = cy - _birdY;
          final double magnetBonus = _isHomeMatch ? 1.15 : 1.0;
          final double r = coin.collectRadius *
              _activeBirdProfile.coinMagnetScale *
              magnetBonus;
          if (dx * dx + dy * dy <= r * r) {
            _collectCoin(coin, cy);
          }
        }
      }
      _coins.removeWhere((c) => c.collected || c.x < -40);

      for (final DiamondPickup diamond in _diamondPickups) {
        diamond.x -= speed * dt;
        if (!diamond.collected) {
          final double dyPos = diamond.baseY +
              math.sin(_elapsedTime * diamond.bobSpeed + diamond.phase) *
                  diamond.bobAmplitude;
          final double dx = diamond.x - _birdX;
          final double dy = dyPos - _birdY;
          final double magnetBonus = _isHomeMatch ? 1.15 : 1.0;
          final double r = diamond.collectRadius *
              _activeBirdProfile.coinMagnetScale *
              magnetBonus;
          if (dx * dx + dy * dy <= r * r) {
            _collectDiamond(diamond, dyPos);
          }
        }
      }
      _diamondPickups.removeWhere((d) => d.collected || d.x < -40);

      if (_activeMilestone == null && _milestoneQueue.isNotEmpty) {
        _advanceMilestoneQueueOrResume();
      }

      if (_pipes.isEmpty) {
        _spawnPipe(math.max(_viewport.width + 60, _birdX + 340));
      } else {
        final double rightmostX = _pipes.last.x;
        if (rightmostX < _viewport.width - _pipeSpacing + 90) {
          _spawnPipe(rightmostX + _pipeSpacing);
        }
      }

      if (_birdY + _effectiveHitRadius >= _groundTop) {
        if (_invulnTimer > 0) {
          _birdY = _groundTop - _effectiveHitRadius - 2.0;
          _birdVelocity = -280.0;
        } else {
          _applyObstacleDamage(damage: 1, hitGround: true);
        }
        return;
      }

      if (_invulnTimer <= 0) {
        final PipePair? hitPipe = _checkPipeCollision();
        if (hitPipe != null) {
          _applyObstacleDamage(
            damage: GamePhysics.obstacleHeartDamage(hitPipe.kind),
            hitPipe: hitPipe,
            hitGround: false,
          );
        }
      }
      return;
    }

    if (_phase == GamePhase.dying) {
      _birdVelocity = math.min(
        GamePhysics.maxFallSpeed * 1.25,
        _birdVelocity + _effectiveGravity * 1.15 * dt,
      );
      _birdY += _birdVelocity * dt;
      _birdAngle = math.min(1.48, _birdAngle + dt * 5.2);

      _trailEmitAccum += dt * 26.0;
      while (_trailEmitAccum >= 1.0) {
        _trailEmitAccum -= 1.0;
        final double life = 0.42 + _rng.nextDouble() * 0.14;
        _particles.add(
          FlapParticle(
            x: _birdX + (_rng.nextDouble() * 10.0 - 5.0),
            y: _birdY - 6.0 + (_rng.nextDouble() * 6.0 - 3.0),
            vx: -55.0 + (_rng.nextDouble() * 50.0 - 25.0),
            vy: -65.0 - _rng.nextDouble() * 45.0,
            size: 4.5 + _rng.nextDouble() * 2.5,
            life: life,
            maxLife: life,
            color: _rng.nextBool()
                ? _activeBirdProfile.primaryLight
                : Colors.white,
            kind: ParticleKind.trail,
            gravity: 25.0,
            drag: 1.5,
          ),
        );
      }

      final double floorY = _groundTop - _effectiveHitRadius;
      if (_birdY >= floorY) {
        _birdY = floorY;
        _finalizeGameOver();
      }
      return;
    }

    if (_phase == GamePhase.gameOver && _gameOverCooldown > 0) {
      _gameOverCooldown = math.max(0.0, _gameOverCooldown - dt);
    }
  }

  void _finalizeGameOver() {
    _phase = GamePhase.gameOver;
    _gameOverCooldown = 0.35;
    _activeMilestone = null;
    _milestoneTimer = 0.0;
    _milestoneQueue.clear();
    _checkAndAwardAchievements();
    _persistProgress(immediate: true);
    _progressStorage.flush();
    _sfx.stopBgm();
  }

  void _awardDiamonds(int amount) {
    if (amount <= 0) return;
    _diamonds += amount;
    _totalDiamondsCollected += amount;
    _diamondsEarnedRun += amount;
    _diamondsNotifier.value = _diamonds;
    _persistProgress(immediate: true);
    _progressStorage.flush();
  }

  Future<int> _handleWatchAdForDiamond([
    int amount = AdConfig.diamondAdRewardAmount,
  ]) async {
    if (mounted) {
      setState(() {
        _awardDiamonds(amount);
      });
    } else {
      _awardDiamonds(amount);
    }
    return _diamonds;
  }

  void _handleReviveOutcome(LifeReviveOutcome outcome) {
    if (!mounted) return;
    if (!outcome.revived && _phase != GamePhase.playing) {
      setState(() {
        _reviveStatusMessage = outcome.message;
      });
      return;
    }
    if (_reviveStatusMessage != null) {
      setState(() {
        _reviveStatusMessage = null;
      });
    }
  }

  void _reviveFromGameOver() {
    final int targetRunId = _adsManager.lifeReviveAd.currentRunId;
    if (!mounted ||
        (_phase != GamePhase.gameOver && _phase != GamePhase.dying)) {
      debugPrint(
        '[ReviveDiag] reviveSkipped(mounted=$mounted, phase=$_phase, runId=$targetRunId)',
      );
      return;
    }

    void applyReviveState() {
      if (!mounted ||
          (_phase != GamePhase.gameOver && _phase != GamePhase.dying) ||
          _adsManager.lifeReviveAd.currentRunId != targetRunId) {
        debugPrint(
          '[ReviveDiag] reviveSkipped(apply mounted=$mounted, phase=$_phase, '
          'targetRun=$targetRunId, currentRun=${_adsManager.lifeReviveAd.currentRunId})',
        );
        return;
      }

      setState(() {
        _hearts = GamePhysics.maxLifelineHearts;
        _reviveStatusMessage = null;
        _showHomeScreen = false;
        _showRankLadder = false;
        _showLevelModal = false;
        _showCoinsModal = false;
        _showAchievementsModal = false;
        _showSettingsModal = false;
        _completedLevelPending = null;
        _nextLevelPending = null;
        _continuingLevelTransition = false;
        _pipes.removeWhere(
          (PipePair p) =>
              p.x + GamePhysics.pipeWidth > _birdX - 68 && p.x < _birdX + 210,
        );
        _birdY = math.max(_effectiveHitRadius + 16.0, _groundTop * 0.42);
        _birdVelocity = 0.0;
        _birdAngle = 0.0;
        _invulnTimer = 2.6;
        _gameOverCooldown = 0.0;
        _flashAlpha = 0.25;
        _shakeTimer = 0.0;
        _reviveCountdownTimer = 3.0;
        _reviveCountdownStep = 3;
        _reviveGoBannerTimer = 0.0;
        _phase = GamePhase.playing;
        _lastTick = null;
        _feedbacks.add(
          FloatingFeedback(
            x: _birdX,
            y: _birdY - 36,
            text: '3 Hearts Restored!',
            color: const Color(0xFFE11D48),
            life: 1.5,
            maxLife: 1.5,
          ),
        );
        for (int i = 0; i < 16; i++) {
          final double ang = (math.pi * 2 / 16) * i;
          final double spd = 85 + _rng.nextDouble() * 110;
          _particles.add(
            FlapParticle(
              x: _birdX,
              y: _birdY,
              vx: math.cos(ang) * spd,
              vy: math.sin(ang) * spd - 35,
              size: 5.0 + _rng.nextDouble() * 2.5,
              life: 0.55,
              maxLife: 0.55,
              color:
                  i.isEven ? const Color(0xFFF43F5E) : const Color(0xFFFDE047),
            ),
          );
        }
      });
      try {
        _sfx.setPaused(false);
        _sfx.play(GameSfx.heart);
        _sfx.startBgm();
      } catch (e) {
        debugPrint('[ReviveDiag] postReviveAudioError=$e');
      }
      try {
        _persistProgress(immediate: true);
        _progressStorage.flush();
      } catch (e) {
        debugPrint('[ReviveDiag] postRevivePersistError=$e');
      }
      try {
        _focusNode.requestFocus();
      } catch (e) {
        debugPrint('[ReviveDiag] postReviveFocusError=$e');
      }
      WidgetsBinding.instance.ensureVisualUpdate();
    }

    // Apply immediately since releaseFullScreenAd() already completed.
    // Only defer to post-frame if currently inside Flutter's build/layout pass.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        applyReviveState();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    } else {
      applyReviveState();
    }
  }

  Future<void> _continueAfterLevelCompletion() async {
    if (_continuingLevelTransition || _completedLevelPending == null) return;
    final int completedLevel = _completedLevelPending!;
    final int nextLevel = _nextLevelPending ?? _playerLevel;

    setState(() {
      _continuingLevelTransition = true;
    });

    await _adsManager.levelUpInterstitial.maybeShowAfterLevelCompletion(
      completedLevel,
    );
    if (!mounted) return;

    setState(() {
      _completedLevelPending = null;
      _nextLevelPending = null;
      _pendingLevelReward = null;
      _levelBonusStatusMessage = null;
      _levelBonusClaimedForPending = false;
      _continuingLevelTransition = false;
      _pipes.removeWhere(
        (PipePair p) =>
            p.x + GamePhysics.pipeWidth > _birdX - 48 && p.x < _birdX + 150,
      );
      final double safeMinY = _effectiveHitRadius + 24.0;
      final double safeMaxY = math.max(
        safeMinY,
        _groundTop - _effectiveHitRadius - 48.0,
      );
      _birdY = _birdY.clamp(safeMinY, safeMaxY);
      _invulnTimer = math.max(_invulnTimer, 1.8);
      _birdVelocity = -165.0;
      _birdAngle = -0.18;
      _phase = GamePhase.playing;
      _lastTick = null;
    });
    _sfx.setPaused(false);
    _enqueueMilestone(
      MilestoneBannerEvent(
        kind: MilestoneBannerKind.levelUp,
        duration: _levelBannerDuration,
        level: nextLevel,
        prevLevel: completedLevel,
      ),
    );
    _focusNode.requestFocus();
  }

  Future<CoinExchangeResult> _handleExchangeCoinsForDiamond() async {
    if (_isExchangingCoins) {
      return CoinExchangeResult(
        ok: false,
        goldenCoins: _goldenCoins,
        diamonds: _diamonds,
        coinsSpent: 0,
        diamondsAdded: 0,
        reason: 'Exchange Already In Progress. Please Wait A Moment.',
      );
    }
    _isExchangingCoins = true;
    try {
      final CoinExchangeResult result =
          CoinProgression.exchangeCoinsForDiamond(_goldenCoins, _diamonds);
      if (!result.ok) {
        return result;
      }
      if (mounted) {
        setState(() {
          _goldenCoins = result.goldenCoins;
          _diamonds = result.diamonds;
          _totalDiamondsCollected += result.diamondsAdded;
        });
      } else {
        _goldenCoins = result.goldenCoins;
        _diamonds = result.diamonds;
        _totalDiamondsCollected += result.diamondsAdded;
      }
      _sfx.play(GameSfx.milestone);
      _persistProgress(immediate: true);
      _progressStorage.flush();
      return result;
    } finally {
      _isExchangingCoins = false;
    }
  }

  void _checkAndAwardAchievements() {
    final int unlockedBirdsCount = BirdSkin.values
            .where((BirdSkin b) => CoinProgression.isBirdUnlocked(
                  b,
                  purchasedIds: _purchasedBirds,
                ))
            .length +
        PremiumBirdSkin.values
            .where((PremiumBirdSkin p) =>
                CoinProgression.isPremiumSkinUnlocked(p, _purchasedBirds))
            .length;
    final int unlockedMapsCount = GameMap.values
        .where((GameMap m) => CoinProgression.isMapUnlocked(m, _unlockedMaps))
        .length;
    final List<AchievementDef> newly =
        CoinProgression.evaluateNewAchievements(
      AchievementStats(
        totalPillars: _totalPillars,
        bestScore: _bestScore,
        goldenCoins: _goldenCoins,
        unlockedBirdsCount: unlockedBirdsCount,
        unlockedMapsCount: unlockedMapsCount,
      ),
      _unlockedAchievements,
    );
    if (newly.isEmpty) return;
    int rewardSum = 0;
    for (final AchievementDef ach in newly) {
      _unlockedAchievements.add(ach.id);
      rewardSum += ach.diamondReward;
      if (!_runUnlockedAchievements.any((AchievementDef x) => x.id == ach.id)) {
        _runUnlockedAchievements.add(ach);
      }
    }
    if (rewardSum > 0) {
      _awardDiamonds(rewardSum);
    } else {
      _persistProgress(immediate: true);
    }
    _bannerAchievementText = '${newly.first.title} (+$rewardSum Gems)';
    _achievementBannerTimer = math.max(_achievementBannerTimer, 3.0);
  }

  void _enqueueMilestone(MilestoneBannerEvent event) {
    if (_shownMilestoneKeys.contains(event.dedupeKey)) {
      return;
    }
    if (_activeMilestone?.dedupeKey == event.dedupeKey ||
        _milestoneQueue.any(
          (MilestoneBannerEvent e) => e.dedupeKey == event.dedupeKey,
        )) {
      return;
    }
    if (event.kind == MilestoneBannerKind.rankUp) {
      final int insertIndex = _milestoneQueue.indexWhere(
        (MilestoneBannerEvent e) => e.kind != MilestoneBannerKind.rankUp,
      );
      if (insertIndex == -1) {
        _milestoneQueue.add(event);
      } else {
        _milestoneQueue.insert(insertIndex, event);
      }
    } else {
      _milestoneQueue.add(event);
    }
  }

  void _activateMilestone(MilestoneBannerEvent event) {
    _shownMilestoneKeys.add(event.dedupeKey);
    _activeMilestone = event;
    _milestoneTimer = event.duration;
    _flashAlpha = math.max(
      _flashAlpha,
      event.kind == MilestoneBannerKind.rankUp ? 0.34 : 0.28,
    );
    _sfx.play(
      event.kind == MilestoneBannerKind.rankUp
          ? GameSfx.rankUp
          : (event.kind == MilestoneBannerKind.pillarDiamond
              ? GameSfx.milestone
              : GameSfx.levelUp),
    );
  }

  void _advanceMilestoneQueueOrResume() {
    if (_milestoneQueue.isNotEmpty) {
      final MilestoneBannerEvent next = _milestoneQueue.removeAt(0);
      _activateMilestone(next);
      return;
    }
    _activeMilestone = null;
    _milestoneTimer = 0.0;
  }

  bool _awardGoldenCoins(int amount) {
    if (amount <= 0) return false;
    final int prevCoins = _goldenCoins;
    final RankBadge prevRank = RankBadge.fromGoldenCoins(prevCoins);
    _goldenCoins += amount;
    _goldenCoinsEarnedRun += amount;
    _persistProgress(immediate: true);
    final RankBadge? promoted =
        RankBadge.promotedBetween(prevCoins, _goldenCoins);
    if (promoted != null) {
      _runUnlockedRank = promoted;
      _enqueueMilestone(
        MilestoneBannerEvent(
          kind: MilestoneBannerKind.rankUp,
          duration: _rankBannerDuration,
          rankBadge: promoted,
          prevRankBadge: prevRank,
        ),
      );
      _feedbacks.add(
        FloatingFeedback(
          x: _birdX,
          y: _birdY - 58,
          text: 'Rank Up! ${promoted.label}',
          color: promoted.category.primaryColor,
          life: 1.5,
          maxLife: 1.5,
        ),
      );
      for (int i = 0; i < 20; i++) {
        final double a = (math.pi * 2 / 20) * i;
        final double spd = 110 + _rng.nextDouble() * 130;
        _particles.add(
          FlapParticle(
            x: _birdX,
            y: _birdY,
            vx: math.cos(a) * spd,
            vy: math.sin(a) * spd - 45,
            size: 5.5 + _rng.nextDouble() * 3.0,
            life: 0.72,
            maxLife: 0.72,
            color: i % 3 == 0
                ? promoted.category.primaryColor
                : (i % 3 == 1 ? const Color(0xFFFDE047) : Colors.white),
          ),
        );
      }
      return true;
    }
    return false;
  }

  void _incrementScore(int points, {bool isPillarClear = false}) {
    final int prevLevel = _playerLevel;
    _score += points;
    _scorePop = 1.0;
    bool shouldPersist = false;
    bool milestoneRewarded = false;
    if (_score > _bestScore) {
      _bestScore = _score;
      _isNewBest = true;
      shouldPersist = true;
    }

    if (isPillarClear) {
      _totalPillars += 1;
      _pillarsClearedRun += 1;
      shouldPersist = true;

      final PillarDiamondMilestoneResult pillarMilestone =
          CoinProgression.claimPillarDiamondMilestones(
        _totalPillars,
        _claimedPillarMilestones,
      );
      if (pillarMilestone.diamondsAwarded > 0) {
        milestoneRewarded = true;
        _claimedPillarMilestones = pillarMilestone.newClaimedMilestones;
        _diamonds += pillarMilestone.diamondsAwarded;
        _totalDiamondsCollected += pillarMilestone.diamondsAwarded;
        _diamondsEarnedRun += pillarMilestone.diamondsAwarded;
        _enqueueMilestone(
          MilestoneBannerEvent(
            kind: MilestoneBannerKind.pillarDiamond,
            duration: 2.3,
            diamondsAwarded: pillarMilestone.diamondsAwarded,
            milestonePillars: pillarMilestone.latestMilestonePillars,
          ),
        );
        final String diamondWord =
            pillarMilestone.diamondsAwarded == 1 ? 'Diamond' : 'Diamonds';
        _feedbacks.add(
          FloatingFeedback(
            x: _birdX,
            y: _birdY - 64,
            text:
                '+${pillarMilestone.diamondsAwarded} $diamondWord! (${pillarMilestone.latestMilestonePillars} Pillars)',
            color: const Color(0xFF0EA5E9),
            life: 1.65,
            maxLife: 1.65,
          ),
        );
        for (int i = 0; i < 18; i++) {
          final double a = (math.pi * 2 / 18) * i;
          final double spd = 100 + _rng.nextDouble() * 125;
          _particles.add(
            FlapParticle(
              x: _birdX,
              y: _birdY,
              vx: math.cos(a) * spd,
              vy: math.sin(a) * spd - 42,
              size: 5.0 + _rng.nextDouble() * 3.0,
              life: 0.68,
              maxLife: 0.68,
              color: i.isEven ? const Color(0xFF38BDF8) : Colors.white,
            ),
          );
        }
      }

      final int derivedLevel =
          CoinProgression.levelFromTotalPillars(_totalPillars);
      if (derivedLevel > _currentLevel) {
        _currentLevel = derivedLevel;
      }
      if (_playerLevel > _highestLevel) {
        _highestLevel = _playerLevel;
      }

      final int newLevel = _playerLevel;
      if (newLevel > prevLevel) {
        final LevelUpRewardResult rewardRes =
            CoinProgression.grantLevelUpRewardOnce(
          completedLevel: prevLevel,
          goldenCoins: _goldenCoins,
          diamonds: _diamonds,
          claimedLevelRewards: _claimedLevelRewards,
          coinsReward: AdConfig.guaranteedLevelUpCoins,
          diamondsReward: AdConfig.guaranteedLevelUpDiamonds,
        );
        if (rewardRes.granted) {
          _goldenCoins = rewardRes.goldenCoins;
          _diamonds = rewardRes.diamonds;
          _totalDiamondsCollected += rewardRes.diamondsAwarded;
          _diamondsEarnedRun += rewardRes.diamondsAwarded;
          _claimedLevelRewards = rewardRes.claimedLevelRewards;
          _diamondsNotifier.value = _diamonds;
          _persistProgress(immediate: true);
          _progressStorage.flush();
        }
        _lifelinesToReachLevel = _totalLifelinesUsed;
        _completedLevelPending = prevLevel;
        _nextLevelPending = newLevel;
        _pendingLevelReward = rewardRes;
        _levelBonusStatusMessage = null;
        _levelBonusClaimedForPending = false;
        _continuingLevelTransition = false;
        _phase = GamePhase.paused;
        _sfx.setPaused(true);
        _sfx.play(GameSfx.levelUp);
        _feedbacks.add(
          FloatingFeedback(
            x: _birdX,
            y: _birdY - 40,
            text: 'Level Up! LV $newLevel',
            color: GameColors.accentGold,
            life: 1.4,
            maxLife: 1.4,
          ),
        );
        for (int i = 0; i < 20; i++) {
          final double a = (math.pi * 2 / 20) * i;
          final double spd = 105 + _rng.nextDouble() * 120;
          _particles.add(
            FlapParticle(
              x: _birdX,
              y: _birdY,
              vx: math.cos(a) * spd,
              vy: math.sin(a) * spd - 45,
              size: 5.5 + _rng.nextDouble() * 3.0,
              life: 0.68,
              maxLife: 0.68,
              color: i % 3 == 0
                  ? GameColors.accentGold
                  : (i % 3 == 1 ? GameColors.accentSky : Colors.white),
            ),
          );
        }
      }
    }

    if (shouldPersist) {
      _persistProgress(immediate: true);
      if (milestoneRewarded) {
        _progressStorage.flush();
      }
    }
    if (isPillarClear) {
      _checkAndAwardAchievements();
    }
  }

  void _collectCoin(CoinPickup coin, double cy) {
    if (coin.collected) return;
    coin.collected = true;
    _awardGoldenCoins(coin.value);
    _incrementScore(1);
    _feedbacks.add(
      FloatingFeedback(
        x: coin.x,
        y: cy - 18,
        text: coin.value > 1 ? '+${coin.value} Coins' : '+1 Coin',
        color: GameColors.coinDeep,
        life: 1.05,
        maxLife: 1.05,
      ),
    );
    _sfx.play(GameSfx.coin);
    _persistProgress(immediate: true);
    _checkAndAwardAchievements();

    for (int i = 0; i < 12; i++) {
      final double a = (math.pi * 2 / 12) * i;
      final double spd = 70 + _rng.nextDouble() * 85;
      _particles.add(
        FlapParticle(
          x: coin.x,
          y: cy,
          vx: math.cos(a) * spd,
          vy: math.sin(a) * spd - 30,
          size: 5 + _rng.nextDouble() * 3,
          life: 0.45,
          maxLife: 0.45,
          color: i.isEven ? GameColors.coinBright : GameColors.coinGold,
        ),
      );
    }
  }

  void _collectDiamond(DiamondPickup diamond, double dy) {
    diamond.collected = true;
    _awardDiamonds(diamond.value);
    _sfx.play(diamond.value > 1 ? GameSfx.milestone : GameSfx.coin);
    _feedbacks.add(
      FloatingFeedback(
        x: diamond.x,
        y: dy - 16,
        text: diamond.value > 1
            ? '+${diamond.value} Rare Gems!'
            : '+1 Gem',
        color: diamond.value > 1
            ? const Color(0xFF0284C7)
            : const Color(0xFF0EA5E9),
        life: 1.15,
        maxLife: 1.15,
      ),
    );
    for (int i = 0; i < 12; i++) {
      final double a = (math.pi * 2 / 12) * i;
      final double spd = 75 + _rng.nextDouble() * 90;
      _particles.add(
        FlapParticle(
          x: diamond.x,
          y: dy,
          vx: math.cos(a) * spd,
          vy: math.sin(a) * spd - 28,
          size: 4.5 + _rng.nextDouble() * 2.5,
          life: 0.48,
          maxLife: 0.48,
          color: i.isEven ? const Color(0xFF38BDF8) : Colors.white,
        ),
      );
    }
  }

  void _updateClouds(double speed, double dt) {
    final double w = math.max(420.0, _viewport.width);
    for (final SkyCloud cloud in _clouds) {
      cloud.x -= speed * cloud.speedFactor * dt;
      if (cloud.x < -140) {
        cloud.x = w + 140 + _rng.nextDouble() * 80;
        cloud.y = 68 + _rng.nextDouble() * 88;
      }
    }
  }

  void _spawnPipe(double x) {
    _pipesSpawnedCount += 1;
    final RankBadge rank = _currentRankBadge;
    double nextRand() => _rng.nextDouble();

    final List<ObstacleKind> rotation = _selectedMap.obstacleMix;
    ObstacleKind kind;
    if (_pipesSpawnedCount == 1) {
      kind = rotation.first;
    } else {
      kind = rotation[(_pipesSpawnedCount - 2) % rotation.length];
    }

    if (_pipesSpawnedCount > 1 &&
        (kind == ObstacleKind.emeraldCylinder ||
            kind == ObstacleKind.beaconTower) &&
        rank.hazardChance > 0 &&
        nextRand() < rank.hazardChance) {
      final double roll = nextRand();
      if (roll < 0.36) {
        kind = ObstacleKind.teslaCoil;
      } else if (roll < 0.68) {
        kind = ObstacleKind.skyDrone;
      } else {
        kind = ObstacleKind.hoverPropellerGate;
      }
    }

    final double motionScale = rank.motionScale;
    final double hoverAmplitude = switch (kind) {
      ObstacleKind.hoverPropellerGate => 20.0,
      ObstacleKind.crystalSpire => 12.0,
      ObstacleKind.skyDrone => 34.0,
      _ => 0.0,
    };
    final double hoverSpeed = switch (kind) {
      ObstacleKind.crystalSpire => 1.9 * motionScale,
      ObstacleKind.skyDrone => 2.0 * motionScale,
      _ => 2.2 * motionScale,
    };
    final double gapPulseAmplitude =
        kind == ObstacleKind.teslaCoil ? 18.0 : 0.0;
    final double gapPulseSpeed =
        kind == ObstacleKind.teslaCoil ? 2.6 * motionScale : 0.0;

    final double baseGap =
        _mode.pipeGapFor(_difficulty) + _selectedMap.gapDelta + rank.gapDelta;
    final double gap = math.max(
      94.0,
      kind == ObstacleKind.teslaCoil ? baseGap + 18.0 : baseGap,
    );
    final double margin = kind == ObstacleKind.skyDrone
        ? math.min(120.0, _groundTop * 0.28)
        : 68.0 + gap / 2 + hoverAmplitude + gapPulseAmplitude / 2;
    final double minY = margin;
    final double maxY = math.max(minY + 10.0, _groundTop - margin);

    final double? prevGapYForCorridor = _lastGapY;
    double gapY;
    if (_lastGapY == null) {
      gapY = minY + nextRand() * (maxY - minY);
    } else {
      const double maxDelta = 155.0;
      final double lo = math.max(minY, _lastGapY! - maxDelta);
      final double hi = math.min(maxY, _lastGapY! + maxDelta);
      gapY = lo + nextRand() * math.max(1.0, hi - lo);
    }
    _lastGapY = gapY;

    final double phase = nextRand() * math.pi * 2;
    final PipePair spawnedPipe = PipePair(
      x: x,
      baseGapCenterY: gapY,
      gapHeight: gap,
      kind: kind,
      hoverAmplitude: hoverAmplitude,
      hoverSpeed: hoverSpeed,
      phase: phase,
      gapPulseAmplitude: gapPulseAmplitude,
      gapPulseSpeed: gapPulseSpeed,
    );
    _pipes.add(spawnedPipe);

    final int level = _playerLevel;
    final double speed = _currentSpeed;
    final double bobAmp = CoinProgression.coinBobAmplitudeForLevel(level);
    final double collectRadius = CoinProgression.coinCollectRadiusForLevel(level);
    final double minHorizGap = CoinSpacingHelper.minHorizontalGapForSpeed(speed);
    final int interval = _mode == GameMode.classic
        ? GamePhysics.classicGoldenCoinPillars
        : GamePhysics.goldenCoinSpawnInterval;
    if (_coinClusterCooldownPillars > 0) {
      _coinClusterCooldownPillars -= 1;
    }

    bool spawnedCoinOnPillar = false;
    _pillarsSinceLastCoin += 1;
    if (_pillarsSinceLastCoin >= interval) {
      final bool allowCluster = _coinClusterCooldownPillars == 0 &&
          (_mode == GameMode.speedUp || _pipesSpawnedCount >= 6) &&
          nextRand() < (level >= 3 ? 0.34 : 0.24);
      final List<CoinPlacementCandidate> candidates =
          CoinSpacingHelper.generateSpawnCandidates(
        pipe: spawnedPipe,
        prevGapY: prevGapYForCorridor,
        pipeSpacing: _pipeSpacing,
        speed: speed,
        groundTop: _groundTop,
        level: level,
        spawnIndex: _pipesSpawnedCount,
        allowCluster: allowCluster,
        bobAmplitude: bobAmp,
        randValue: nextRand(),
      );

      int placedCount = 0;
      for (final CoinPlacementCandidate cand in candidates) {
        if (!CoinSpacingHelper.isInsidePlayableBounds(
          cand.baseY,
          _groundTop,
          bobAmplitude: bobAmp,
        )) {
          continue;
        }
        final bool clear = CoinSpacingHelper.hasSafeClearance(
          x: cand.x,
          y: cand.baseY,
          existingCoins: _coins,
          existingDiamonds: _diamondPickups,
          minHorizontalGap: allowCluster
              ? CoinSpacingHelper.minClusterStepXForSpeed(speed) - 4.0
              : minHorizGap,
          minVerticalGap: allowCluster ? 16.0 : 44.0,
          minEuclidean: allowCluster ? 60.0 : 76.0,
        );
        if (!clear) continue;

        _coins.add(
          CoinPickup(
            x: cand.x,
            baseY: cand.baseY,
            phase: nextRand() * math.pi * 2,
            bobAmplitude: bobAmp,
            bobSpeed: CoinProgression.coinBobSpeedForLevel(level),
            collectRadius: collectRadius,
          ),
        );
        placedCount += 1;
      }

      if (placedCount > 0) {
        spawnedCoinOnPillar = true;
        _pillarsSinceLastCoin = 0;
        if (placedCount > 1) {
          _coinClusterCooldownPillars = 3;
        }
      }
    }

    // Free Fire-style rare Diamond pickups whose rarity & difficulty scale strictly with level
    if (!spawnedCoinOnPillar) {
      _pillarsSinceLastDiamond += 1;
      final int diamondInterval =
          CoinProgression.pillarsPerDiamondForLevel(level);
      if (_pillarsSinceLastDiamond >= diamondInterval) {
        _pillarsSinceLastDiamond = 0;
        final double dropChance =
            CoinProgression.diamondDropChanceForLevel(level);
        if (nextRand() < dropChance) {
          final int gemValue =
              nextRand() < CoinProgression.diamondJackpotChanceForLevel(level)
                  ? 2
                  : 1;
          final double vertOffset =
              CoinProgression.diamondVerticalOffsetForLevel(
            level,
            _pipesSpawnedCount,
          );
          final double gemBobAmp =
              CoinProgression.diamondBobAmplitudeForLevel(level);
          final double rawGemY = kind == ObstacleKind.skyDrone
              ? (gapY > _groundTop * 0.5 ? gapY - 80.0 : gapY + 80.0)
              : gapY + vertOffset;
          final double gemY = CoinSpacingHelper.clampSafeYForPipe(
            rawGemY,
            pipe: spawnedPipe,
            groundTop: _groundTop,
            bobAmplitude: gemBobAmp,
          );
          final double gemX = x + GamePhysics.pipeWidth / 2;
          if (CoinSpacingHelper.hasSafeClearance(
            x: gemX,
            y: gemY,
            existingCoins: _coins,
            existingDiamonds: _diamondPickups,
            minHorizontalGap: minHorizGap,
          )) {
            _diamondPickups.add(
              DiamondPickup(
                x: gemX,
                baseY: gemY,
                phase: nextRand() * math.pi * 2,
                bobAmplitude: gemBobAmp,
                bobSpeed: CoinProgression.diamondBobSpeedForLevel(level),
                collectRadius:
                    CoinProgression.diamondCollectRadiusForLevel(level),
                value: gemValue,
              ),
            );
          }
        }
      }
    }
  }

  PipePair? _checkPipeCollision() {
    final double bx = _birdX;
    final double by = _birdY;
    final double r = _effectiveHitRadius;

    for (final PipePair pipe in _pipes) {
      if (pipe.kind == ObstacleKind.skyDrone) {
        final double droneX = pipe.x + GamePhysics.pipeWidth / 2;
        final double droneY = pipe.currentGapCenterY(_elapsedTime);
        final double dx = bx - droneX;
        final double dy = by - droneY;
        final double combinedR = r + PipePair.skyDroneHitRadius;
        if (dx * dx + dy * dy < combinedR * combinedR) {
          return pipe;
        }
        continue;
      }

      if (pipe.x - GamePhysics.pipeCapOverhang > bx + r ||
          pipe.x + GamePhysics.pipeWidth + GamePhysics.pipeCapOverhang <
              bx - r) {
        continue;
      }

      final double topBottom = pipe.topPipeBottomAt(_elapsedTime);
      final double bottomTop = pipe.bottomPipeTopAt(_elapsedTime);

      if (pipe.kind == ObstacleKind.crystalSpire) {
        if (topBottom > 0) {
          final double tipH = math.min(34.0, (topBottom + 12.0) * 0.45);
          final Rect topShaft = Rect.fromLTWH(
            pipe.x,
            -220,
            GamePhysics.pipeWidth,
            (topBottom - tipH) + 220,
          );
          final Rect topTipCore = Rect.fromLTWH(
            pipe.x + 12,
            topBottom - tipH,
            GamePhysics.pipeWidth - 24,
            tipH,
          );
          if (_circleIntersectsRect(bx, by, r, topShaft) ||
              _circleIntersectsRect(bx, by, r, topTipCore)) {
            return pipe;
          }
        }
        if (bottomTop < _groundTop) {
          final double tipH = math.min(34.0, (_groundTop - bottomTop) * 0.45);
          final Rect bottomShaft = Rect.fromLTWH(
            pipe.x,
            bottomTop + tipH,
            GamePhysics.pipeWidth,
            _groundTop - (bottomTop + tipH),
          );
          final Rect bottomTipCore = Rect.fromLTWH(
            pipe.x + 12,
            bottomTop,
            GamePhysics.pipeWidth - 24,
            tipH,
          );
          if (_circleIntersectsRect(bx, by, r, bottomShaft) ||
              _circleIntersectsRect(bx, by, r, bottomTipCore)) {
            return pipe;
          }
        }
        continue;
      }

      if (topBottom > 0) {
        final Rect topShaft = Rect.fromLTWH(
          pipe.x,
          -220,
          GamePhysics.pipeWidth,
          topBottom + 220,
        );
        final Rect topCap = Rect.fromLTWH(
          pipe.x - GamePhysics.pipeCapOverhang,
          topBottom - GamePhysics.pipeCapHeight,
          GamePhysics.pipeWidth + GamePhysics.pipeCapOverhang * 2,
          GamePhysics.pipeCapHeight,
        );
        if (_circleIntersectsRect(bx, by, r, topShaft) ||
            _circleIntersectsRect(bx, by, r, topCap)) {
          return pipe;
        }
      }

      if (bottomTop < _groundTop) {
        final Rect bottomShaft = Rect.fromLTWH(
          pipe.x,
          bottomTop,
          GamePhysics.pipeWidth,
          _groundTop - bottomTop,
        );
        final Rect bottomCap = Rect.fromLTWH(
          pipe.x - GamePhysics.pipeCapOverhang,
          bottomTop,
          GamePhysics.pipeWidth + GamePhysics.pipeCapOverhang * 2,
          GamePhysics.pipeCapHeight,
        );
        if (_circleIntersectsRect(bx, by, r, bottomShaft) ||
            _circleIntersectsRect(bx, by, r, bottomCap)) {
          return pipe;
        }
      }
    }

    return null;
  }

  bool _circleIntersectsRect(double cx, double cy, double r, Rect rect) {
    final double closestX = cx.clamp(rect.left, rect.right);
    final double closestY = cy.clamp(rect.top, rect.bottom);
    final double dx = cx - closestX;
    final double dy = cy - closestY;
    return (dx * dx + dy * dy) < (r * r);
  }

  void _triggerCrash({required bool hitGround}) {
    _sfx.stopBgm();
    _sfx.play(GameSfx.hit);
    _flashAlpha = 0.72;
    _shakeTimer = 0.22;

    for (int i = 0; i < 14; i++) {
      final double angle = _rng.nextDouble() * math.pi * 2;
      final double spd = 75 + _rng.nextDouble() * 170;
      _particles.add(
        FlapParticle(
          x: _birdX,
          y: _birdY,
          vx: math.cos(angle) * spd,
          vy: math.sin(angle) * spd - 60,
          size: 4.5 + _rng.nextDouble() * 4,
          life: 0.45 + _rng.nextDouble() * 0.25,
          maxLife: 0.7,
          color: i.isEven
              ? _activeBirdProfile.primaryMid
              : _activeBirdProfile.hatCrown,
        ),
      );
    }

    final double floorY = _groundTop - _effectiveHitRadius;
    if (hitGround || _birdY >= floorY - 2) {
      _birdY = floorY;
      _finalizeGameOver();
    } else {
      _birdVelocity = -120.0;
      _phase = GamePhase.dying;
      _sfx.play(GameSfx.die);
    }
  }

  void _applyObstacleDamage({
    required int damage,
    PipePair? hitPipe,
    required bool hitGround,
  }) {
    final int prevHearts = _hearts;
    final int nextHearts = math.max(0, prevHearts - damage);
    final int heartsLost = math.max(0, prevHearts - nextHearts);
    _hearts = nextHearts;
    if (heartsLost > 0) {
      _totalLifelinesUsed += heartsLost;
      _persistProgress(immediate: true);
    }
    if (_hearts <= 0) {
      _triggerCrash(hitGround: hitGround);
      return;
    }

    _invulnTimer = 1.4;
    _sfx.play(GameSfx.hit);
    _flashAlpha = 0.45;
    _shakeTimer = 0.16;

    for (int i = 0; i < 12; i++) {
      final double angle =
          (math.pi * 2 * i) / 12 + _rng.nextDouble() * 0.25;
      final double spd = 80 + _rng.nextDouble() * 140;
      _particles.add(
        FlapParticle(
          x: _birdX,
          y: _birdY,
          vx: math.cos(angle) * spd,
          vy: math.sin(angle) * spd - 45,
          size: 4.5 + _rng.nextDouble() * 3,
          life: 0.42 + _rng.nextDouble() * 0.2,
          maxLife: 0.62,
          color: i.isEven ? const Color(0xFFF43F5E) : Colors.white,
        ),
      );
    }

    _feedbacks.add(
      FloatingFeedback(
        x: _birdX,
        y: _birdY - 36,
        text: damage > 1 ? '-$damage Hearts!' : '-1 Heart',
        color: GameColors.scoreRed,
        life: 1.25,
        maxLife: 1.25,
      ),
    );

    if (hitGround) {
      _birdY = _groundTop - _effectiveHitRadius - 4.0;
      _birdVelocity = -360.0;
    } else if (hitPipe != null) {
      if (hitPipe.kind == ObstacleKind.skyDrone) {
        final double droneY = hitPipe.currentGapCenterY(_elapsedTime);
        _birdVelocity = _birdY < droneY ? -260.0 : 120.0;
      } else {
        final double topBottom = hitPipe.topPipeBottomAt(_elapsedTime);
        final double bottomTop = hitPipe.bottomPipeTopAt(_elapsedTime);
        final double gapCenterY = hitPipe.currentGapCenterY(_elapsedTime);
        final double safeMin = topBottom + _effectiveHitRadius + 6.0;
        final double safeMax = bottomTop - _effectiveHitRadius - 6.0;
        if (safeMin <= safeMax) {
          _birdY = _birdY.clamp(safeMin, safeMax);
        } else {
          _birdY = gapCenterY;
        }
        _birdY = _birdY.clamp(
          _effectiveHitRadius + 8.0,
          _groundTop - _effectiveHitRadius - 8.0,
        );
        _birdVelocity = -180.0;
      }
    }
  }

  void _flap() {
    if (_showHomeScreen ||
        _showRankLadder ||
        _showLevelModal ||
        _showCoinsModal ||
        _showAchievementsModal ||
        _showSettingsModal ||
        _completedLevelPending != null ||
        _adsManager.isFullScreenAdShowing) {
      return;
    }
    if (_phase == GamePhase.paused ||
        _phase == GamePhase.dying ||
        _phase == GamePhase.gameOver ||
        _reviveCountdownTimer > 0.0) {
      return;
    }

    final bool startedPlaying = _phase == GamePhase.ready;

    setState(() {
      if (_phase == GamePhase.ready) {
        _phase = GamePhase.playing;
        _score = 0;
        _hearts = GamePhysics.maxLifelineHearts;
        _invulnTimer = 0.0;
        _distanceMeters = 0;
        _runDistanceOffset = _worldScroll;
        _goldenCoinsEarnedRun = 0;
        _diamondsEarnedRun = 0;
        _pillarsClearedRun = 0;
        _persistProgress(immediate: true);
        _pillarsSinceLastCoin = 0;
        _pillarsSinceLastDiamond = 0;
        _coinClusterCooldownPillars = 0;
        _pipesSpawnedCount = 0;
        _activeMilestone = null;
        _milestoneTimer = 0.0;
        _milestoneQueue.clear();
        _isNewBest = false;
        _runUnlockedAchievements = <AchievementDef>[];
        _bannerAchievementText = null;
        _achievementBannerTimer = 0.0;
        _runUnlockedRank = null;
        _pipes.clear();
        _coins.clear();
        _diamondPickups.clear();
        _feedbacks.clear();
        _lastGapY = null;
        _trailEmitAccum = 0.0;
        _spawnPipe(math.max(_viewport.width * 0.85, _birdX + 340));
      }

      _birdVelocity = GamePhysics.flapVelocity * _activeBirdProfile.flapScale;
      _birdAngle = -0.42;
      _flapSquash = 1.0;
      _hatBounce = 1.0;

      final double worldSpeed = _currentSpeed;
      for (int i = 0; i < 6; i++) {
        final double life = 0.52 + _rng.nextDouble() * 0.2;
        _particles.add(
          FlapParticle(
            x: _birdX - 16 - i * 2.5 + (_rng.nextDouble() * 6 - 3),
            y: _birdY + 5 + (_rng.nextDouble() * 8 - 4),
            vx: -worldSpeed * (0.82 + _rng.nextDouble() * 0.22),
            vy: 35 + _rng.nextDouble() * 65,
            size: 5.5 + _rng.nextDouble() * 3.5,
            life: life,
            maxLife: life,
            color: i.isEven
                ? Colors.white.withValues(alpha: 0.92)
                : _activeBirdProfile.primaryLight,
            kind: ParticleKind.trail,
            gravity: 55.0,
            drag: 1.15,
          ),
        );
      }

      for (int i = 0; i < 3; i++) {
        final double life = 0.58 + _rng.nextDouble() * 0.18;
        _particles.add(
          FlapParticle(
            x: _birdX - 18 + (_rng.nextDouble() * 6 - 3),
            y: _birdY + 3 + (_rng.nextDouble() * 8 - 4),
            vx: -worldSpeed * (0.68 + _rng.nextDouble() * 0.24),
            vy: 18 + _rng.nextDouble() * 70,
            size: 4.5 + _rng.nextDouble() * 2.2,
            life: life,
            maxLife: life,
            color: i == 0
                ? Colors.white
                : (i == 1
                    ? _activeBirdProfile.primaryLight
                    : _activeBirdProfile.primaryMid),
            kind: ParticleKind.feather,
            gravity: 88.0,
            drag: 1.0,
            rotation: _rng.nextDouble() * math.pi * 2,
            spin: (_rng.nextDouble() - 0.5) * 9.0,
          ),
        );
      }
    });
    if (startedPlaying) {
      _sfx.startBgm();
    }
    _sfx.play(GameSfx.flap);
  }

  void _startNewRunImmediately() {
    _sfx.stopBgm();
    _sfx.play(GameSfx.swoosh);
    _adsManager.lifeReviveAd.resetRunLimit();
    setState(() {
      _showHomeScreen = false;
      _showRankLadder = false;
      _showLevelModal = false;
      _showCoinsModal = false;
      _showAchievementsModal = false;
      _showSettingsModal = false;
      _reviveStatusMessage = null;
      _reviveCountdownTimer = 0.0;
      _reviveCountdownStep = 0;
      _reviveGoBannerTimer = 0.0;
      _completedLevelPending = null;
      _nextLevelPending = null;
      _pendingLevelReward = null;
      _levelBonusStatusMessage = null;
      _levelBonusClaimedForPending = false;
      _continuingLevelTransition = false;
      _phase = GamePhase.ready;
      _score = 0;
      _hearts = GamePhysics.maxLifelineHearts;
      _invulnTimer = 0.0;
      _distanceMeters = 0;
      _runDistanceOffset = _worldScroll;
      _goldenCoinsEarnedRun = 0;
      _diamondsEarnedRun = 0;
      _pillarsClearedRun = 0;
      _pillarsSinceLastCoin = 0;
      _pillarsSinceLastDiamond = 0;
      _coinClusterCooldownPillars = 0;
      _pipesSpawnedCount = 0;
      _activeMilestone = null;
      _milestoneTimer = 0.0;
      _milestoneQueue.clear();
      _flapSquash = 0.0;
      _hatBounce = 0.0;
      _scorePop = 0.0;
      _isNewBest = false;
      _runUnlockedAchievements = <AchievementDef>[];
      _bannerAchievementText = null;
      _achievementBannerTimer = 0.0;
      _runUnlockedRank = null;
      _pipes.clear();
      _coins.clear();
      _diamondPickups.clear();
      _particles.clear();
      _feedbacks.clear();
      _lastGapY = null;
      _birdVelocity = 0.0;
      _birdAngle = 0.0;
      _birdY = _groundTop * 0.40;
      _trailEmitAccum = 0.0;
      _bokehAlpha = 0.0;
      _flashAlpha = 0.0;
      _shakeTimer = 0.0;
    });
    _persistProgress(immediate: true);
    _focusNode.requestFocus();
  }

  void _restartRunImmediately() {
    _startNewRunImmediately();
    _flap();
  }

  Future<void> _openStoreScreen({StoreTab initialTab = StoreTab.maps}) async {
    _sfx.play(GameSfx.swoosh);
    if (mounted) {
      setState(() => _isStoreRouteOpen = true);
    }
    final StoreScreenResult? res;
    try {
      res = await Navigator.of(context).push<StoreScreenResult>(
        PageRouteBuilder<StoreScreenResult>(
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 190),
          pageBuilder: (_, _, _) => StoreScreen(
          initialTab: initialTab,
          selectedMap: _selectedMap,
          selectedBird: _birdSkin,
          selectedPremiumSkin: _selectedPremiumSkin,
          diamonds: _diamonds,
          goldenCoins: _goldenCoins,
          totalPillars: _totalPillars,
          unlockedMaps: _unlockedMaps,
          purchasedBirds: _purchasedBirds,
          birdUpgrades: _birdUpgrades,
          sfx: _sfx,
          graphicsQuality: _graphicsQuality,
          onExchangeCoinsForDiamond: _handleExchangeCoinsForDiamond,
          adsManager: _adsManager,
          onWatchAdForDiamond: _handleWatchAdForDiamond,
          diamondsListenable: _diamondsNotifier,
        ),
        transitionsBuilder: (_, Animation<double> anim, _, Widget child) {
          final Animation<double> curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
      );
    } finally {
      if (mounted) {
        setState(() => _isStoreRouteOpen = false);
      }
    }
    if (!mounted) return;
    if (res != null) {
      final StoreScreenResult result = res;
      final bool skinChanged = result.selectedBird != _birdSkin ||
          result.selectedPremiumSkin != _selectedPremiumSkin;
      final String nextKey =
          result.selectedPremiumSkin?.name ?? result.selectedBird.name;
      final ActiveBirdProfile nextProfile = ActiveBirdProfile.resolve(
        result.selectedBird,
        result.selectedPremiumSkin,
        CoinProgression.birdUpgradeLevelFor(nextKey, result.birdUpgrades),
      );
      _sfx.setSkinPitch(nextProfile.pitchScale);
      if (skinChanged) {
        _sfx.play(GameSfx.flap);
      }
      setState(() {
        _diamonds = result.diamonds;
        _diamondsNotifier.value = result.diamonds;
        _goldenCoins = result.goldenCoins;
        _unlockedMaps = result.unlockedMaps;
        _purchasedBirds = result.purchasedBirds;
        _birdUpgrades = result.birdUpgrades;
        if (CoinProgression.isMapUnlocked(
          result.selectedMap,
          result.unlockedMaps,
        )) {
          _selectedMap = result.selectedMap;
        }
        _birdSkin = result.selectedBird;
        _selectedPremiumSkin = result.selectedPremiumSkin;
        _checkAndAwardAchievements();
      });
      _persistProgress(immediate: true);
      _progressStorage.flush();
    }
    _focusNode.requestFocus();
  }

  void _togglePause() {
    if (_completedLevelPending != null || _adsManager.isFullScreenAdShowing) {
      return;
    }
    if (_phase == GamePhase.playing) {
      setState(() => _phase = GamePhase.paused);
      _sfx.setPaused(true);
      _persistProgress(immediate: true);
      _progressStorage.flush();
    } else if (_phase == GamePhase.paused) {
      setState(() {
        _phase = GamePhase.playing;
        _lastTick = null;
      });
      _sfx.setPaused(false);
    }
    _focusNode.requestFocus();
  }

  void _toggleMute() {
    setState(() {
      _sfx.muted = !_sfx.muted;
    });
    _persistProgress(immediate: true);
    if (!_sfx.muted) {
      _sfx.play(GameSfx.swoosh);
    }
    _focusNode.requestFocus();
  }

  void _toggleSfxEnabled() {
    setState(() {
      _sfx.sfxEnabled = !_sfx.sfxEnabled;
    });
    _persistProgress(immediate: true);
    if (_sfx.sfxEnabled && !_sfx.muted) {
      _sfx.play(GameSfx.swoosh);
    }
    _focusNode.requestFocus();
  }

  void _toggleBgmEnabled() {
    setState(() {
      _sfx.bgmEnabled = !_sfx.bgmEnabled;
    });
    _persistProgress(immediate: true);
    if (!_sfx.muted) {
      _sfx.play(GameSfx.swoosh);
    }
    _focusNode.requestFocus();
  }

  void _selectGraphicsQuality(GraphicsQuality quality) {
    _sfx.play(GameSfx.swoosh);
    setState(() {
      _graphicsQuality = quality;
    });
    _persistProgress(immediate: true);
    _focusNode.requestFocus();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;

    if (_adsManager.isFullScreenAdShowing) {
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      if (_completedLevelPending != null) {
        unawaited(_continueAfterLevelCompletion());
      } else if (_phase == GamePhase.gameOver && _gameOverCooldown <= 0) {
        _startNewRunImmediately();
      } else {
        _flap();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      if (_showSettingsModal) {
        setState(() => _showSettingsModal = false);
        return KeyEventResult.handled;
      }
      if (_showAchievementsModal) {
        setState(() => _showAchievementsModal = false);
        return KeyEventResult.handled;
      }
      if (_showLevelModal) {
        setState(() => _showLevelModal = false);
        return KeyEventResult.handled;
      }
      if (_showCoinsModal) {
        setState(() => _showCoinsModal = false);
        return KeyEventResult.handled;
      }
      if (_showRankLadder) {
        setState(() => _showRankLadder = false);
        return KeyEventResult.handled;
      }
      if (_completedLevelPending != null) {
        return KeyEventResult.handled;
      }
      if (_phase == GamePhase.playing || _phase == GamePhase.paused) {
        _togglePause();
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.keyR || key == LogicalKeyboardKey.enter) {
      if (_completedLevelPending != null) {
        if (key == LogicalKeyboardKey.enter) {
          unawaited(_continueAfterLevelCompletion());
        }
        return KeyEventResult.handled;
      }
      if (_phase == GamePhase.gameOver || _phase == GamePhase.paused) {
        _startNewRunImmediately();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _selectedMap.skyBaseColors.first,
      body: Column(
        children: [
          ListenableBuilder(
            listenable: _adsManager,
            builder: (BuildContext context, Widget? _) {
              return UiBannerAd(
                adsManager: _adsManager,
                enabled: _shouldShowTopBanner,
                placementTag: 'GameTopBanner',
                position: BannerAdPosition.top,
                preferCompactHeight: true,
                onVisibilityChanged: (bool visible) {
                  if (!mounted || _isTopBannerVisible == visible) return;
                  setState(() => _isTopBannerVisible = visible);
                },
              );
            },
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: _isTopBannerVisible,
              child: Focus(
                focusNode: _focusNode,
                autofocus: true,
                onKeyEvent: _handleKeyEvent,
                child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            _viewport = Size(constraints.maxWidth, constraints.maxHeight);
            return Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (_) {
                    _focusNode.requestFocus();
                    _flap();
                  },
                  child: CustomPaint(
                    size: _viewport,
                    painter: FlappyScenePainter(
                      elapsedTime: _elapsedTime,
                      worldScroll: _worldScroll,
                      birdX: _birdX,
                      birdY: _birdY,
                      birdAngle: _birdAngle,
                      wingPhase: _wingPhase,
                      flapSquash: _flapSquash,
                      hatBounce: _hatBounce,
                      birdSkin: _birdSkin,
                      premiumSkin: _selectedPremiumSkin,
                      pipes: _pipes,
                      coins: _coins,
                      diamonds: _diamondPickups,
                      clouds: _clouds,
                      particles: _particles,
                      feedbacks: _feedbacks,
                      flashAlpha: _flashAlpha,
                      shakeOffset: _shakeOffset,
                      gameMap: _selectedMap,
                      bokehAlpha: _bokehAlpha,
                      sessionDuration: _elapsedTime,
                      graphicsQuality: _graphicsQuality,
                      invulnTimer: _invulnTimer,
                    ),
                  ),
                ),

                if (_phase == GamePhase.playing ||
                    _phase == GamePhase.dying ||
                    _phase == GamePhase.paused)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      child: LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                          final double w = constraints.maxWidth;
                          final bool veryNarrow = w < 380;
                          final bool compact = w < 720;
                          final double hPad = veryNarrow ? 8.0 : 12.0;
                          final double vPad = veryNarrow ? 8.0 : 12.0;

                          return Padding(
                            padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, 0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Top-Left: Level Indicator (+ 7-Rank Badge)
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.topLeft,
                                        child: IgnorePointer(
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: veryNarrow ? 7 : 10,
                                              vertical: veryNarrow ? 5 : 6,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: <Color>[
                                                  Color(0xFAFFFFFF),
                                                  Color(0xF0F1F5F9),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                              border: Border.all(
                                                color: GameColors.panelBorder
                                                    .withValues(alpha: 0.18),
                                                width: 1.3,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x220F2744),
                                                  offset: Offset(0, 3),
                                                ),
                                                BoxShadow(
                                                  color: Color(0x1E0F2744),
                                                  blurRadius: 12,
                                                  offset: Offset(0, 5),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 7,
                                                    vertical: 2.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: GameColors.brandNavy,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Text(
                                                    'LV $_playerLevel',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize:
                                                          veryNarrow ? 10 : 11,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                                if (!veryNarrow) ...[
                                                  const SizedBox(width: 5),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 5,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: _currentRankBadge
                                                          .category
                                                          .badgeBgColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              6),
                                                      border: Border.all(
                                                        color: _currentRankBadge
                                                            .category
                                                            .primaryColor
                                                            .withValues(
                                                                alpha: 0.7),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        SizedBox(
                                                          width: 13,
                                                          height: 13,
                                                          child: CustomPaint(
                                                            painter:
                                                                RankBadgePainter(
                                                              badge:
                                                                  _currentRankBadge,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 3),
                                                        Text(
                                                          _currentRankBadge
                                                              .label,
                                                          style: TextStyle(
                                                            color:
                                                                _currentRankBadge
                                                                    .category
                                                                    .darkColor,
                                                            fontSize: 9.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                                if (!compact) ...[
                                                  const SizedBox(width: 8),
                                                  Flexible(
                                                    child: Text(
                                                      '$_playerName · ${_mode.label} · ${_difficulty.label} · #${_selectedMap.stageNumber} ${_selectedMap.label}',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: GameColors
                                                            .brandNavy,
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                    ),
                                                  ),
                                                  if (_mode.accelerates) ...[
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      '${_speedMultiplier.toStringAsFixed(1)}x',
                                                      style: const TextStyle(
                                                        color: GameColors
                                                            .accentSky,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Top-Center: Current Score
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: veryNarrow ? 6 : 12,
                                      ),
                                      child: IgnorePointer(
                                        child: Transform.scale(
                                          scale: 1.0 + _scorePop * 0.24,
                                          child: TweenAnimationBuilder<double>(
                                            duration:
                                                MediaQuery.disableAnimationsOf(
                                                        context)
                                                    ? Duration.zero
                                                    : const Duration(
                                                        milliseconds: 220),
                                            curve: Curves.easeOutCubic,
                                            tween: Tween<double>(
                                              end: _score.toDouble(),
                                            ),
                                            builder: (BuildContext context,
                                                double value, Widget? child) {
                                              return _OutlinedText(
                                                text: '${value.round()}',
                                                fontSize: veryNarrow
                                                    ? 38
                                                    : (compact ? 44 : 52),
                                                strokeWidth: veryNarrow ? 5 : 6,
                                                fillColor: GameColors.scoreRed,
                                                strokeColor: Colors.white,
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Top-Right: Golden Coins Counter (+ desktop controls)
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.topRight,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            IgnorePointer(
                                              child: Container(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal:
                                                      veryNarrow ? 7 : 9,
                                                  vertical: veryNarrow ? 5 : 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: <Color>[
                                                      Color(0xFAFFFBEB),
                                                      Color(0xF5FDE68A),
                                                    ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(13),
                                                  border: Border.all(
                                                    color: const Color(
                                                            0xFFF59E0B)
                                                        .withValues(alpha: 0.55),
                                                    width: 1.4,
                                                  ),
                                                  boxShadow: const [
                                                    BoxShadow(
                                                      color: Color(0x40D97706),
                                                      offset: Offset(0, 3),
                                                    ),
                                                    BoxShadow(
                                                      color: Color(0x220F2744),
                                                      blurRadius: 10,
                                                      offset: Offset(0, 5),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    CoinIcon(
                                                      size:
                                                          veryNarrow ? 14 : 16,
                                                    ),
                                                    const SizedBox(width: 5),
                                                    TweenAnimationBuilder<
                                                        double>(
                                                      duration: MediaQuery
                                                              .disableAnimationsOf(
                                                                  context)
                                                          ? Duration.zero
                                                          : const Duration(
                                                              milliseconds:
                                                                  240),
                                                      curve:
                                                          Curves.easeOutCubic,
                                                      tween: Tween<double>(
                                                        end: _goldenCoins
                                                            .toDouble(),
                                                      ),
                                                      builder: (
                                                        BuildContext context,
                                                        double value,
                                                        Widget? child,
                                                      ) {
                                                        return Text(
                                                          '${value.round()}',
                                                          style: TextStyle(
                                                            color: const Color(
                                                                0xFF92400E),
                                                            fontSize: veryNarrow
                                                                ? 11.5
                                                                : 12.5,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                    if (_goldenCoinsEarnedRun >
                                                        0) ...[
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '+$_goldenCoinsEarnedRun',
                                                        style: const TextStyle(
                                                          color: Color(
                                                              0xFFD97706),
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w900,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (!compact) ...[
                                              const SizedBox(width: 8),
                                              _HudIconButton(
                                                tooltip: _sfx.muted
                                                    ? 'Unmute Sound'
                                                    : 'Mute Sound',
                                                icon: _sfx.muted
                                                    ? Icons.volume_off_rounded
                                                    : Icons.volume_up_rounded,
                                                onPressed: _toggleMute,
                                              ),
                                              if (_phase == GamePhase.playing ||
                                                  _phase ==
                                                      GamePhase.paused) ...[
                                                const SizedBox(width: 6),
                                                _HudIconButton(
                                                  tooltip:
                                                      _phase == GamePhase.paused
                                                          ? 'Resume'
                                                          : 'Pause',
                                                  icon:
                                                      _phase == GamePhase.paused
                                                          ? Icons
                                                              .play_arrow_rounded
                                                          : Icons.pause_rounded,
                                                  onPressed: _togglePause,
                                                ),
                                              ],
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Row 2 (Below HUD): 3-Heart Lifelines + Diamond balance + stage info (left) & compact controls (right)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: IgnorePointer(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: _hearts <= 1
                                                        ? const <Color>[
                                                            Color(0xFAFFF1F2),
                                                            Color(0xF5FFE4E6),
                                                          ]
                                                        : const <Color>[
                                                            Color(0xFAFFFFFF),
                                                            Color(0xF2F8FAFC),
                                                          ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(11),
                                                  border: Border.all(
                                                    color: _hearts <= 1
                                                        ? const Color(
                                                                0xFFE11D48)
                                                            .withValues(
                                                                alpha: 0.65)
                                                        : GameColors.panelBorder
                                                            .withValues(
                                                                alpha: 0.16),
                                                    width: 1.2,
                                                  ),
                                                  boxShadow: <BoxShadow>[
                                                    BoxShadow(
                                                      color: _hearts <= 1
                                                          ? const Color(
                                                              0x30E11D48)
                                                          : const Color(
                                                              0x1A0F2744),
                                                      offset:
                                                          const Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    for (int i = 0;
                                                        i <
                                                            GamePhysics
                                                                .maxLifelineHearts;
                                                        i++) ...[
                                                      if (i > 0)
                                                        const SizedBox(
                                                            width: 3),
                                                      HeartIcon(
                                                        size: 13,
                                                        filled: i < _hearts,
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      begin:
                                                          Alignment.topCenter,
                                                      end: Alignment
                                                          .bottomCenter,
                                                      colors: <Color>[
                                                        Color(0xFAFFFFFF),
                                                        Color(0xF2EFF6FF),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            11),
                                                    border: Border.all(
                                                      color: const Color(
                                                              0xFF38BDF8)
                                                          .withValues(
                                                              alpha: 0.35),
                                                      width: 1.2,
                                                    ),
                                                    boxShadow: const <BoxShadow>[
                                                      BoxShadow(
                                                        color:
                                                            Color(0x180F2744),
                                                        offset: Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const DiamondIcon(
                                                          size: 12),
                                                      const SizedBox(width: 4),
                                                      TweenAnimationBuilder<
                                                          double>(
                                                        duration: MediaQuery
                                                                .disableAnimationsOf(
                                                                    context)
                                                            ? Duration.zero
                                                            : const Duration(
                                                                milliseconds:
                                                                    240),
                                                        curve: Curves
                                                            .easeOutCubic,
                                                        tween: Tween<double>(
                                                          end: _diamonds
                                                              .toDouble(),
                                                        ),
                                                        builder: (
                                                          BuildContext context,
                                                          double value,
                                                          Widget? child,
                                                        ) {
                                                          return Text(
                                                            '${value.round()}',
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF0369A1),
                                                              fontSize: 11,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                      if (veryNarrow) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        Text(
                                                          _currentRankBadge
                                                              .shortLabel,
                                                          style: TextStyle(
                                                            color:
                                                                _currentRankBadge
                                                                    .category
                                                                    .darkColor,
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w900,
                                                          ),
                                                        ),
                                                      ],
                                                      if (compact) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        Flexible(
                                                          child: Text(
                                                            '#${_selectedMap.stageNumber} ${_selectedMap.label}${_mode.accelerates ? ' · ${_speedMultiplier.toStringAsFixed(1)}x' : ''}',
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF475569),
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              if (!veryNarrow) ...[
                                                const SizedBox(width: 6),
                                                Builder(
                                                  builder:
                                                      (BuildContext context) {
                                                    final int nextTarget =
                                                        CoinProgression
                                                            .nextPillarMilestoneTarget(
                                                      _claimedPillarMilestones,
                                                    );
                                                    final int base = math.max(
                                                      0,
                                                      nextTarget -
                                                          CoinProgression
                                                              .pillarsPerMilestoneDiamond,
                                                    );
                                                    final int into =
                                                        (_totalPillars - base)
                                                            .clamp(
                                                      0,
                                                      CoinProgression
                                                          .pillarsPerMilestoneDiamond,
                                                    );
                                                    return Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 7,
                                                        vertical: 4,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            const LinearGradient(
                                                          begin: Alignment
                                                              .topCenter,
                                                          end: Alignment
                                                              .bottomCenter,
                                                          colors: <Color>[
                                                            Color(0xFAFFFFFF),
                                                            Color(0xF2E0F2FE),
                                                          ],
                                                        ),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(11),
                                                        border: Border.all(
                                                          color: const Color(
                                                                  0xFF0284C7)
                                                              .withValues(
                                                                  alpha: 0.28),
                                                          width: 1.1,
                                                        ),
                                                        boxShadow: const <BoxShadow>[
                                                          BoxShadow(
                                                            color: Color(
                                                                0x180F2744),
                                                            offset:
                                                                Offset(0, 2),
                                                          ),
                                                        ],
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const DiamondIcon(
                                                              size: 10),
                                                          const SizedBox(
                                                              width: 3),
                                                          Text(
                                                            '$into/200p',
                                                            style:
                                                                const TextStyle(
                                                              color: Color(
                                                                  0xFF0369A1),
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w900,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (compact) ...[
                                      const SizedBox(width: 8),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _HudIconButton(
                                            tooltip: _sfx.muted
                                                ? 'Unmute Sound'
                                                : 'Mute Sound',
                                            icon: _sfx.muted
                                                ? Icons.volume_off_rounded
                                                : Icons.volume_up_rounded,
                                            onPressed: _toggleMute,
                                          ),
                                          if (_phase == GamePhase.playing ||
                                              _phase == GamePhase.paused) ...[
                                            const SizedBox(width: 6),
                                            _HudIconButton(
                                              tooltip:
                                                  _phase == GamePhase.paused
                                                      ? 'Resume'
                                                      : 'Pause',
                                              icon: _phase == GamePhase.paused
                                                  ? Icons.play_arrow_rounded
                                                  : Icons.pause_rounded,
                                              onPressed: _togglePause,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                if ((_phase == GamePhase.playing ||
                        _phase == GamePhase.dying ||
                        _phase == GamePhase.paused) &&
                    _achievementBannerTimer > 0 &&
                    _bannerAchievementText != null &&
                    _activeMilestone == null)
                  Positioned(
                    top: _viewport.width < 720 ? 104 : 92,
                    left: 12,
                    right: 12,
                    child: SafeArea(
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  GameColors.brandNavy.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: GameColors.accentGold,
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x400F2744),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: GameColors.accentGold,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Achievement! $_bannerAchievementText',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                if (_phase == GamePhase.playing && _activeMilestone != null)
                  Positioned(
                    top: _viewport.width < 720 ? 96 : 82,
                    left: 12,
                    right: 12,
                    child: SafeArea(
                      bottom: false,
                      child: IgnorePointer(
                        child: Center(
                          child: _CompactHeaderMilestoneBanner(
                            event: _activeMilestone!,
                            progress: (1.0 -
                                    (_milestoneTimer /
                                        math.max(0.1, _activeMilestone!.duration)))
                                .clamp(0.0, 1.0),
                          ),
                        ),
                      ),
                    ),
                  ),

                if (_phase == GamePhase.gameOver)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: SafeArea(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HudIconButton(
                            tooltip: _sfx.muted ? 'Unmute Sound' : 'Mute Sound',
                            icon: _sfx.muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            onPressed: _toggleMute,
                          ),
                        ],
                      ),
                    ),
                  ),

                if (_phase == GamePhase.playing &&
                    (_reviveCountdownTimer > 0.0 ||
                        _reviveGoBannerTimer > 0.0))
                  _buildReviveCountdownOverlay(),

                if (_phase == GamePhase.ready) _buildReadyOverlay(),
                if (_phase == GamePhase.paused && _completedLevelPending == null)
                  _buildPausedOverlay(),
                if (_completedLevelPending != null)
                  _buildLevelCompletionOverlay(),
                if (_phase == GamePhase.gameOver) _buildGameOverOverlay(),
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !_showHomeScreen,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _showHomeScreen
                          ? KeyedSubtree(
                              key: const ValueKey<String>('home-dashboard'),
                              child: _buildHomeDashboardOverlay(),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
                if (_showRankLadder) _buildRankLadderOverlay(),
                if (_showLevelModal) _buildLevelProgressOverlay(),
                if (_showCoinsModal) _buildCoinsRewardsOverlay(),
                if (_showAchievementsModal) _buildAchievementsOverlay(),
                if (_showSettingsModal) _buildSettingsOverlay(),
              ],
            );
          },
        ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeDashboardOverlay() {
    return ListenableBuilder(
      listenable: _adsManager,
      builder: (BuildContext context, Widget? _) {
        return HomeDashboardView(
          playerName: _playerName,
          onUpdatePlayerName: (String nextName) {
            final String sanitized = PlayerProgressSnapshot.sanitizePlayerName(
              nextName,
              fallback: _playerName,
            );
            setState(() {
              _playerName = sanitized;
            });
            _persistProgress(immediate: true);
            _progressStorage.flush();
          },
          playerLevel: _playerLevel,
          highestLevel: _highestLevel,
          bestScore: _bestScore,
          bestDistance: _bestDistance,
          totalDistance: _totalDistance,
          totalPillars: _totalPillars,
          claimedPillarMilestones: _claimedPillarMilestones,
          totalLifelinesUsed: _totalLifelinesUsed,
          lifelinesToReachLevel: _lifelinesToReachLevel,
          diamonds: _diamonds,
          goldenCoins: _goldenCoins,
          unlockedMaps: _unlockedMaps,
          purchasedBirds: _purchasedBirds,
          unlockedAchievements: _unlockedAchievements,
          birdUpgrades: _birdUpgrades,
          selectedMap: _selectedMap,
          selectedBird: _birdSkin,
          selectedPremiumSkin: _selectedPremiumSkin,
          sfxEnabled: _sfx.sfxEnabled,
          bgmEnabled: _sfx.bgmEnabled,
          muted: _sfx.muted,
          difficulty: _difficulty,
          graphicsQuality: _graphicsQuality,
          onBack: () {
            _sfx.play(GameSfx.swoosh);
            setState(() => _showHomeScreen = false);
            _focusNode.requestFocus();
          },
          onOpenAchievements: () {
            _sfx.play(GameSfx.swoosh);
            setState(() => _showAchievementsModal = true);
          },
          onOpenRankLadder: () {
            _sfx.play(GameSfx.swoosh);
            setState(() => _showRankLadder = true);
          },
          onToggleSfx: _toggleSfxEnabled,
          onToggleBgm: _toggleBgmEnabled,
          onToggleMuted: _toggleMute,
          onSelectDifficulty: (DifficultyLevel difficulty) {
            _sfx.play(GameSfx.swoosh);
            setState(() => _difficulty = difficulty);
            _persistProgress(immediate: true);
          },
          onSelectGraphicsQuality: _selectGraphicsQuality,
          onExchangeCoinsForDiamond: _handleExchangeCoinsForDiamond,
          showPrivacyOptions: _adsManager.privacyOptionsRequired,
          onOpenPrivacyOptions: () => unawaited(_adsManager.showPrivacyOptions()),
        );
      },
    );
  }

  Widget _buildReadyOverlay() {
    final bool compact = _viewport.width < 600;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double playPulse =
        reduceMotion ? 0.5 : (0.5 + 0.5 * math.sin(_elapsedTime * 3.2));
    final int unlockedMapsCount = GameMap.values
        .where((GameMap m) => CoinProgression.isMapUnlocked(m, _unlockedMaps))
        .length;

    return SafeArea(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final bool shortViewport = box.maxHeight < 620;
          final bool tight = compact || shortViewport;
          final double bottomOffset = compact
              ? 12.0
              : math.min(GamePhysics.groundHeight + 10.0, box.maxHeight * 0.14);
          final double levelProgress =
              CoinProgression.progressInCurrentLevel(_totalPillars);

          final Widget topHudBar = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Left: Metallic 3D Rank Badge + Dimensional Level
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PressDepth3D(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey<String>(_currentRankBadge.id),
                              tween: Tween<double>(begin: 0.94, end: 1.0),
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              builder: (BuildContext context, double scale,
                                  Widget? child) {
                                return Transform.scale(
                                    scale: scale, child: child);
                              },
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(13),
                                child: InkWell(
                                  onTap: () {
                                    _sfx.play(GameSfx.swoosh);
                                    setState(() => _showRankLadder = true);
                                  },
                                  borderRadius: BorderRadius.circular(13),
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight: compact ? 38 : 42,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compact ? 8 : 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white,
                                          _currentRankBadge
                                              .category.badgeBgColor,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: _currentRankBadge
                                            .category.primaryColor,
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _currentRankBadge
                                              .category.darkColor
                                              .withValues(alpha: 0.25),
                                          offset: const Offset(0, 3),
                                        ),
                                        const BoxShadow(
                                          color: Color(0x220F2744),
                                          blurRadius: 10,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedRankBadge3D(
                                          badge: _currentRankBadge,
                                          size: compact ? 22 : 26,
                                          enableGlow: false,
                                        ),
                                        const SizedBox(width: 6),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Rank',
                                              style: TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.8,
                                                height: 1.0,
                                              ),
                                            ),
                                            const SizedBox(height: 1),
                                            Text(
                                              _currentRankBadge.label,
                                              style: TextStyle(
                                                color: _currentRankBadge
                                                    .category.darkColor,
                                                fontSize: compact ? 11.5 : 13,
                                                fontWeight: FontWeight.w900,
                                                height: 1.05,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? 6 : 8),
                          PressDepth3D(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey<int>(_playerLevel),
                              tween: Tween<double>(begin: 0.94, end: 1.0),
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              builder: (BuildContext context, double scale,
                                  Widget? child) {
                                return Transform.scale(
                                    scale: scale, child: child);
                              },
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(13),
                                child: InkWell(
                                  onTap: () {
                                    _sfx.play(GameSfx.swoosh);
                                    setState(() => _showLevelModal = true);
                                  },
                                  borderRadius: BorderRadius.circular(13),
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight: compact ? 38 : 42,
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compact ? 8 : 11,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFF1E3A8A),
                                          Color(0xFF0F172A),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(
                                        color: const Color(0xFF38BDF8)
                                            .withValues(alpha: 0.65),
                                        width: 1.3,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFF0A1124),
                                          offset: Offset(0, 3),
                                        ),
                                        BoxShadow(
                                          color: Color(0x2E0F2744),
                                          blurRadius: 10,
                                          offset: Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: compact ? 22 : 25,
                                          height: compact ? 22 : 25,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                Color(0xFFFEF08A),
                                                Color(0xFFF59E0B),
                                                Color(0xFFB45309),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(7),
                                            border: Border.all(
                                              color: const Color(0xFF78350F),
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            '$_playerLevel',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w900,
                                              shadows: [
                                                Shadow(
                                                  color: Color(0xB3451A03),
                                                  offset: Offset(0, 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        SizedBox(
                                          width: compact ? 44 : 60,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    'LV $_playerLevel',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize:
                                                          compact ? 10.5 : 11.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      height: 1.0,
                                                    ),
                                                  ),
                                                  if (!compact)
                                                    Text(
                                                      '${(levelProgress * 100).round()}%',
                                                      style: const TextStyle(
                                                        color:
                                                            Color(0xFFBAE6FD),
                                                        fontSize: 9,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        height: 1.0,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                                child: LinearProgressIndicator(
                                                  value: math.max(
                                                    0.08,
                                                    levelProgress,
                                                  ),
                                                  minHeight: 4.5,
                                                  backgroundColor: Colors.white
                                                      .withValues(alpha: 0.16),
                                                  valueColor:
                                                      const AlwaysStoppedAnimation<
                                                          Color>(
                                                    Color(0xFF38BDF8),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Top Right: Gold Coins + Diamonds (+ Store shortcut) + Mute
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Gold Coins Pill
                          PressDepth3D(
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                              child: InkWell(
                                onTap: () {
                                  _sfx.play(GameSfx.swoosh);
                                  setState(() => _showCoinsModal = true);
                                },
                                borderRadius: BorderRadius.circular(13),
                                child: Container(
                                  constraints: BoxConstraints(
                                    minHeight: compact ? 38 : 42,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 8 : 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFFFFBEB),
                                        Color(0xFFFEF3C7),
                                        Color(0xFFFDE68A),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: const Color(0xFFF59E0B),
                                      width: 1.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFFD97706),
                                        offset: Offset(0, 3),
                                      ),
                                      BoxShadow(
                                        color: Color(0x28B45309),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CoinIcon(size: compact ? 16 : 18),
                                      const SizedBox(width: 5),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (!compact)
                                            const Text(
                                              'Coins',
                                              style: TextStyle(
                                                color: Color(0xFFB45309),
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.7,
                                                height: 1.0,
                                              ),
                                            ),
                                          TweenAnimationBuilder<double>(
                                            tween: Tween<double>(
                                              begin: _goldenCoins.toDouble(),
                                              end: _goldenCoins.toDouble(),
                                            ),
                                            duration: const Duration(
                                                milliseconds: 260),
                                            curve: Curves.easeOutCubic,
                                            builder: (BuildContext context,
                                                double val, Widget? _) {
                                              return Text(
                                                '${val.round()}',
                                                style: TextStyle(
                                                  color:
                                                      const Color(0xFF78350F),
                                                  fontSize: compact ? 12 : 13,
                                                  fontWeight: FontWeight.w900,
                                                  height: 1.1,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? 6 : 8),
                          // Diamonds Pill (Opens Store)
                          PressDepth3D(
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(13),
                              child: InkWell(
                                onTap: () => _openStoreScreen(
                                    initialTab: StoreTab.maps),
                                borderRadius: BorderRadius.circular(13),
                                child: Container(
                                  constraints: BoxConstraints(
                                    minHeight: compact ? 38 : 42,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: compact ? 8 : 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFF0F9FF),
                                        Color(0xFFE0F2FE),
                                        Color(0xFFBAE6FD),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: const Color(0xFF0284C7),
                                      width: 1.5,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF0369A1),
                                        offset: Offset(0, 3),
                                      ),
                                      BoxShadow(
                                        color: Color(0x2E0284C7),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      DiamondIcon(size: compact ? 16 : 18),
                                      const SizedBox(width: 5),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (!compact)
                                            const Text(
                                              'Diamonds',
                                              style: TextStyle(
                                                color: Color(0xFF0369A1),
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.7,
                                                height: 1.0,
                                              ),
                                            ),
                                          TweenAnimationBuilder<double>(
                                            tween: Tween<double>(
                                              begin: _diamonds.toDouble(),
                                              end: _diamonds.toDouble(),
                                            ),
                                            duration: const Duration(
                                                milliseconds: 260),
                                            curve: Curves.easeOutCubic,
                                            builder: (BuildContext context,
                                                double val, Widget? _) {
                                              return Text(
                                                '${val.round()}',
                                                style: TextStyle(
                                                  color:
                                                      const Color(0xFF0C4A6E),
                                                  fontSize: compact ? 12 : 13,
                                                  fontWeight: FontWeight.w900,
                                                  height: 1.1,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 5),
                                      Container(
                                        width: 16,
                                        height: 16,
                                        decoration: const BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: <Color>[
                                              Color(0xFF38BDF8),
                                              Color(0xFF0284C7),
                                            ],
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: const Text(
                                          '+',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            height: 1.0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? 6 : 8),
                          _HudIconButton(
                            tooltip: _sfx.muted ? 'Unmute Sound' : 'Mute Sound',
                            icon: _sfx.muted
                                ? Icons.volume_off_rounded
                                : Icons.volume_up_rounded,
                            onPressed: _toggleMute,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

          final Widget logoBlock = IgnorePointer(
            child: FloatingPerspective3D(
              enabled: _graphicsQuality != GraphicsQuality.low,
              floatAmplitude: 4.5,
              tiltAmplitudeY: 0.08,
              tiltAmplitudeX: 0.04,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: compact ? 46 : 58,
                      height: compact ? 46 : 58,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(compact ? 13 : 16),
                        border: Border.all(
                          color: Colors.white,
                          width: 2.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF38BDF8).withValues(
                              alpha: 0.28 + playPulse * 0.22,
                            ),
                            blurRadius: 18,
                            spreadRadius: 1,
                          ),
                          const BoxShadow(
                            color: Color(0x460E2544),
                            blurRadius: 12,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(compact ? 11 : 14),
                        child: Image.asset(
                          'assets/images/app_logo.png',
                          width: compact ? 42 : 54,
                          height: compact ? 42 : 54,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const ColoredBox(
                            color: GameColors.skyTop,
                            child: Icon(
                              Icons.flutter_dash,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    _OutlinedText(
                      text: 'Tap Flying Bird',
                      fontSize: compact ? 27 : 40,
                      strokeWidth: compact ? 5.5 : 7,
                      fillColor: GameColors.scoreRed,
                      strokeColor: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
          );

          final Widget actionDock = Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: compact ? 420 : 500,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DimensionalCard3D(
                    padding: EdgeInsets.all(tight ? 10 : 14),
                    borderRadius: 23,
                    topColor: Colors.white.withValues(alpha: 0.97),
                    bottomColor: const Color(0xF5F6FAFF),
                    elevationOffset: 5,
                    glowColor: const Color(0x2E0F2744),
                    graphicsQuality: _graphicsQuality,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Compact Active Loadout & 200-Pillar Diamond Milestone Strip
                        Builder(
                          builder: (BuildContext context) {
                            final int nextTarget =
                                CoinProgression.nextPillarMilestoneTarget(
                              _claimedPillarMilestones,
                            );
                            final int base = math.max(
                              0,
                              nextTarget -
                                  CoinProgression.pillarsPerMilestoneDiamond,
                            );
                            final int into = (_totalPillars - base).clamp(
                              0,
                              CoinProgression.pillarsPerMilestoneDiamond,
                            );
                            final double milestonePct = (into /
                                    CoinProgression
                                        .pillarsPerMilestoneDiamond)
                                .clamp(0.0, 1.0);
                            return PressDepth3D(
                              pressedScale: 0.985,
                              pressedOffsetY: 1.5,
                              child: Material(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  onTap: () => _openStoreScreen(
                                    initialTab: StoreTab.birds,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: tight ? 9 : 11,
                                      vertical: tight ? 6 : 8,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: <Color>[
                                          Color(0xFFF0F9FF),
                                          Color(0xFFFFFFFF),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFF38BDF8)
                                            .withValues(alpha: 0.36),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: tight ? 38 : 42,
                                          height: tight ? 32 : 36,
                                          decoration: BoxDecoration(
                                            gradient: RadialGradient(
                                              colors: <Color>[
                                                _activeBirdProfile.accentGlow
                                                    .withValues(alpha: 0.34),
                                                const Color(0xFFE0F2FE),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: _activeBirdProfile
                                                  .primaryMid
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: AnimatedBirdPreview(
                                            skin: _birdSkin,
                                            premiumSkin: _selectedPremiumSkin,
                                            scale: tight ? 0.44 : 0.48,
                                          ),
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${_activeBirdProfile.label} · #${_selectedMap.stageNumber} ${_selectedMap.label}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: GameColors.brandNavy,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Row(
                                                children: [
                                                  const DiamondIcon(size: 10),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '$into/200p',
                                                    style: const TextStyle(
                                                      color: Color(0xFF0369A1),
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              4),
                                                      child:
                                                          LinearProgressIndicator(
                                                        value: milestonePct,
                                                        minHeight: 4.5,
                                                        backgroundColor:
                                                            const Color(
                                                                0xFFE2E8F0),
                                                        valueColor:
                                                            const AlwaysStoppedAnimation<
                                                                Color>(
                                                          Color(0xFF0284C7),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: Color(0xFF0284C7),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        SizedBox(height: tight ? 7 : 9),

                        // 2. Game Mode Selection
                        _ModeSelector(
                          selected: _mode,
                          compact: compact,
                          onSelected: (GameMode mode) {
                            _sfx.play(GameSfx.swoosh);
                            setState(() {
                              _mode = mode;
                            });
                            _persistProgress(immediate: true);
                            _focusNode.requestFocus();
                          },
                        ),
                        SizedBox(height: tight ? 7 : 9),

                        // 3. Full-width Prominent Animated 3D Play Button
                        TactileButton3D(
                          label: 'Play',
                          icon: Icons.play_arrow_rounded,
                          topColor: const Color(0xFF60D5FA),
                          color: const Color(0xFF0284C7),
                          shadowColor: const Color(0xFF0369A1),
                          height: tight ? 50 : 54,
                          borderRadius: 16,
                          fontSize: 17.5,
                          letterSpacing: 1.1,
                          depth: 5,
                          enableSheen: _graphicsQuality != GraphicsQuality.low,
                          onPressed: _flap,
                        ),
                        SizedBox(height: tight ? 7 : 9),

                        // 4. Two Equal Navigation Buttons: Store & Home
                        Row(
                          children: [
                            Expanded(
                              child: PressDepth3D(
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () => _openStoreScreen(
                                      initialTab: StoreTab.maps,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minHeight: tight ? 44 : 48,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: <Color>[
                                            Colors.white,
                                            Color(0xFFF1F5F9),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFF38BDF8)
                                              .withValues(alpha: 0.35),
                                          width: 1.3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0xFFCBD5E1),
                                            offset: Offset(0, 3),
                                          ),
                                          BoxShadow(
                                            color: Color(0x160F2744),
                                            blurRadius: 8,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.storefront_rounded,
                                              size: 19,
                                              color: Color(0xFF0284C7),
                                            ),
                                            const SizedBox(width: 6),
                                            const Text(
                                              'Store',
                                              style: TextStyle(
                                                color: GameColors.brandNavy,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '($unlockedMapsCount/${GameMap.values.length})',
                                              style: const TextStyle(
                                                color: Color(0xFF64748B),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PressDepth3D(
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    onTap: () {
                                      _sfx.play(GameSfx.swoosh);
                                      setState(() {
                                        _showHomeScreen = true;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      constraints: BoxConstraints(
                                        minHeight: tight ? 44 : 48,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: <Color>[
                                            Colors.white,
                                            Color(0xFFF1F5F9),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFF38BDF8)
                                              .withValues(alpha: 0.35),
                                          width: 1.3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0xFFCBD5E1),
                                            offset: Offset(0, 3),
                                          ),
                                          BoxShadow(
                                            color: Color(0x160F2744),
                                            blurRadius: 8,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.home_rounded,
                                            size: 20,
                                            color: Color(0xFF0284C7),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Home',
                                            style: TextStyle(
                                              color: GameColors.brandNavy,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.84),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      child: Text(
                        '$_playerName · Best: $_bestScore · Tap Play, Sky, Or Space',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: GameColors.brandNavy.withValues(alpha: 0.92),
                          fontSize: compact ? 10.5 : 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );

          if (box.maxHeight < 480) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                10,
                compact ? 8 : 12,
                10,
                bottomOffset,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  topHudBar,
                  SizedBox(height: tight ? 10 : 14),
                  logoBlock,
                  const SizedBox(height: 10),
                  actionDock,
                ],
              ),
            );
          }

          return Stack(
            children: [
              Positioned(
                top: compact ? 8 : 12,
                left: compact ? 10 : 16,
                right: compact ? 10 : 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    topHudBar,
                    SizedBox(height: tight ? 10 : 16),
                    logoBlock,
                  ],
                ),
              ),
              Positioned(
                bottom: bottomOffset,
                left: 12,
                right: 12,
                child: actionDock,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPausedOverlay() {
    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.45),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: _Modern3DCard(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
                  ),
                ),
                child: const Icon(
                  Icons.pause_rounded,
                  color: Color(0xFF0284C7),
                  size: 28,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Game Paused',
                style: TextStyle(
                  color: GameColors.brandNavy,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '#${_selectedMap.stageNumber} ${_selectedMap.label} · ${_activeBirdProfile.label}',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GameColors.panelBorder.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          'Score',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_score',
                          style: const TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: const Color(0xFFE2E8F0),
                    ),
                    Column(
                      children: [
                        const Text(
                          'Best',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_bestScore',
                          style: const TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TactileButton3D(
                  label: 'Resume',
                  icon: Icons.play_arrow_rounded,
                  color: GameColors.pipeMid,
                  shadowColor: GameColors.pipeShadowRight,
                  enableSheen: _graphicsQuality != GraphicsQuality.low,
                  onPressed: _togglePause,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _TactileButton(
                      label: 'Restart',
                      color: GameColors.accentCoral,
                      shadowColor: GameColors.accentCoralDark,
                      onPressed: _restartRunImmediately,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PressDepth3D(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: _startNewRunImmediately,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  Colors.white,
                                  Color(0xFFF1F5F9),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: GameColors.panelBorder
                                    .withValues(alpha: 0.16),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFFCBD5E1),
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Text(
                              'Home',
                              style: TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PressDepth3D(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () {
                      _sfx.play(GameSfx.swoosh);
                      setState(() {
                        _showSettingsModal = true;
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Color(0xFFF0F9FF),
                            Color(0xFFE0F2FE),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              const Color(0xFF38BDF8).withValues(alpha: 0.65),
                        ),
                        boxShadow: const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x300284C7),
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.settings_rounded,
                            size: 18,
                            color: Color(0xFF0369A1),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Settings & Audio',
                            style: TextStyle(
                              color: Color(0xFF0369A1),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReviveCountdownOverlay() {
    final bool isCounting = _reviveCountdownTimer > 0.0;
    final int displayNumber =
        isCounting ? _reviveCountdownTimer.ceil().clamp(1, 3) : 0;
    final double stepProgress = isCounting
        ? (1.0 - (_reviveCountdownTimer - (displayNumber - 1)).clamp(0.0, 1.0))
        : 0.0;
    final double popScale = isCounting
        ? 1.0 + math.max(0.0, 0.28 * (1.0 - stepProgress * 2.2))
        : 1.0 + (0.18 * (_reviveGoBannerTimer / 0.55).clamp(0.0, 1.0));
    final double goProgress =
        isCounting ? 0.0 : (1.0 - (_reviveGoBannerTimer / 0.55)).clamp(0.0, 1.0);
    final double opacity = isCounting
        ? 1.0
        : (1.0 - math.max(0.0, (goProgress - 0.55) / 0.45)).clamp(0.0, 1.0);

    return Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Container(
            color: isCounting
                ? GameColors.brandNavy.withValues(alpha: 0.22)
                : Colors.transparent,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: popScale,
                  child: isCounting
                      ? Container(
                          width: 112,
                          height: 112,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0xFFFDE047),
                                Color(0xFFF59E0B),
                              ],
                            ),
                            border: Border.all(
                              color: Colors.white,
                              width: 5,
                            ),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0xFFB45309),
                                offset: Offset(0, 6),
                              ),
                              BoxShadow(
                                color: Color(0x4D0F2744),
                                blurRadius: 22,
                                offset: Offset(0, 12),
                              ),
                            ],
                          ),
                          child: _OutlinedText(
                            text: '$displayNumber',
                            fontSize: 64,
                            strokeWidth: 7,
                            fillColor: GameColors.brandNavy,
                            strokeColor: Colors.white,
                          ),
                        )
                      : const _OutlinedText(
                          text: 'Start!',
                          fontSize: 54,
                          strokeWidth: 8,
                          fillColor: Color(0xFF16A34A),
                          strokeColor: Colors.white,
                        ),
                ),
                if (isCounting) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[
                          Color(0xFFE11D48),
                          Color(0xFFF43F5E),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white,
                        width: 2.2,
                      ),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x400F2744),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0;
                            i < GamePhysics.maxLifelineHearts;
                            i++) ...[
                          if (i > 0) const SizedBox(width: 4),
                          const HeartIcon(size: 16, filled: true),
                        ],
                        const SizedBox(width: 8),
                        const Text(
                          '3 Hearts Restored',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    final RankBadge rankBadge = _currentRankBadge;

    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.40),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingPerspective3D(
              enabled: _graphicsQuality != GraphicsQuality.low,
              floatAmplitude: 3.5,
              tiltAmplitudeY: 0.06,
              child: const _OutlinedText(
                text: 'Game Over',
                fontSize: 38,
                strokeWidth: 7,
                fillColor: GameColors.scoreRed,
                strokeColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            _Modern3DCard(
              width: 370,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '$_playerName · ${_mode.label} · ${_difficulty.label} · ${_activeBirdProfile.label}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: GameColors.accentSky,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              const Color(0xFFE11D48).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0;
                              i < GamePhysics.maxLifelineHearts;
                              i++) ...[
                            if (i > 0) const SizedBox(width: 2),
                            HeartIcon(size: 10, filled: i < _hearts),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const DiamondIcon(size: 12),
                        const SizedBox(width: 3),
                        Text(
                          '$_diamonds',
                          style: const TextStyle(
                            color: Color(0xFF0369A1),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InteractiveTilt3D(
                      enabled: _graphicsQuality != GraphicsQuality.low,
                      child: Column(
                        children: [
                          const Text(
                            'Current Rank',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 72,
                            height: 72,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: <Color>[
                                  Colors.white,
                                  rankBadge.category.badgeBgColor,
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: rankBadge.category.primaryColor,
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: rankBadge.category.primaryColor
                                      .withValues(alpha: 0.30),
                                  offset: const Offset(0, 3),
                                ),
                                BoxShadow(
                                  color: rankBadge.category.primaryColor
                                      .withValues(alpha: 0.26),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: AnimatedRankBadge3D(
                              badge: rankBadge,
                              size: 56,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            rankBadge.label,
                            style: TextStyle(
                              color: rankBadge.category.darkColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CoinIcon(size: 11),
                              const SizedBox(width: 3),
                              Text(
                                '$_goldenCoins Coins',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: GameColors.panelBorder
                                          .withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Score',
                                        style: TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        '$_score',
                                        style: const TextStyle(
                                          color: GameColors.brandNavy,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          height: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isNewBest
                                        ? const Color(0xFFFFFBEB)
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _isNewBest
                                          ? const Color(0xFFF59E0B)
                                          : GameColors.panelBorder
                                              .withValues(alpha: 0.12),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Text(
                                            'Best',
                                            style: TextStyle(
                                              color: Color(0xFF64748B),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if (_isNewBest) ...[
                                            const SizedBox(width: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: GameColors.accentCoral,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: const Text(
                                                'New',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      Text(
                                        '$_bestScore',
                                        style: const TextStyle(
                                          color: GameColors.brandNavy,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w900,
                                          height: 1.1,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0F9FF),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: const Color(0xFF38BDF8)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '+$_diamondsEarnedRun',
                                      style: const TextStyle(
                                        color: Color(0xFF0369A1),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const DiamondIcon(size: 11),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '+$_goldenCoinsEarnedRun',
                                      style: const TextStyle(
                                        color: Color(0xFF92400E),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const CoinIcon(size: 11),
                                  ],
                                ),
                                Text(
                                  '${_distanceMeters}m · $_pillarsClearedRun p',
                                  style: const TextStyle(
                                    color: Color(0xFF475569),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _LevelProgressBadge(
                  level: _playerLevel,
                  totalPillars: _totalPillars,
                  diamonds: _diamonds,
                  fullWidth: true,
                ),
                const SizedBox(height: 8),
                _RankProgressButton(
                  badge: _currentRankBadge,
                  goldenCoins: _goldenCoins,
                  earnedRun: _goldenCoinsEarnedRun,
                  onPressed: () {
                    _sfx.play(GameSfx.swoosh);
                    setState(() {
                      _showRankLadder = true;
                    });
                  },
                ),
                if (_runUnlockedRank != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _runUnlockedRank!.category.badgeBgColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _runUnlockedRank!.category.primaryColor,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedRankBadge3D(
                          badge: _runUnlockedRank!,
                          size: 28,
                          enableGlow: false,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Rank Promoted: ${_runUnlockedRank!.label}! (${_runUnlockedRank!.difficultySummary})',
                            style: TextStyle(
                              color: _runUnlockedRank!.category.darkColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_runUnlockedAchievements.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final AchievementDef ach in _runUnlockedAchievements)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF38BDF8),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xFF0369A1),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    'Achievement: ${ach.title} (+${ach.diamondReward}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF0C4A6E),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const DiamondIcon(size: 12),
                                const Text(
                                  ')',
                                  style: TextStyle(
                                    color: Color(0xFF0C4A6E),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 14),
                if (_adsManager.lifeReviveAd.canReviveThisRun) ...[
                  SizedBox(
                    width: double.infinity,
                    child: RewardedAdButton(
                      placement: RewardedAdPlacement.revive,
                      adsManager: _adsManager,
                      enableSheen: _graphicsQuality != GraphicsQuality.low,
                      onReviveOutcome: _handleReviveOutcome,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_reviveStatusMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      _reviveStatusMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF0369A1),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TactileButton3D(
                        label: 'Play Again',
                        icon: Icons.replay_rounded,
                        color: GameColors.accentCoral,
                        shadowColor: GameColors.accentCoralDark,
                        enableSheen: _graphicsQuality != GraphicsQuality.low,
                        onPressed: _restartRunImmediately,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton3D(
                        label: 'Home',
                        icon: Icons.home_rounded,
                        topColor: Colors.white,
                        color: const Color(0xFFF1F5F9),
                        shadowColor: const Color(0xFFCBD5E1),
                        textColor: GameColors.brandNavy,
                        onPressed: _startNewRunImmediately,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildLevelCompletionOverlay() {
    final int completedLevel = _completedLevelPending ?? 1;
    final int nextLevel = _nextLevelPending ?? (completedLevel + 1);
    final String rankTitle = CoinProgression.rankTitleForLevel(nextLevel);

    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.48),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: StaggeredEntrance3D(
        durationMs: 220,
        beginScale: 0.92,
        child: _Modern3DCard(
          width: 345,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingPerspective3D(
                enabled: _graphicsQuality != GraphicsQuality.low,
                floatAmplitude: 3.5,
                tiltAmplitudeY: 0.08,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Color(0xFFFEF08A), Color(0xFFF59E0B)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x45D97706),
                        blurRadius: 16,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: GameColors.brandNavy,
                    size: 34,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Level $completedLevel Complete',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: GameColors.brandNavy,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Unlocked LV $nextLevel · $rankTitle',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF0284C7),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F9FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Run Score',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_score',
                          style: const TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Pillars Cleared',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$_totalPillars',
                          style: const TextStyle(
                            color: GameColors.brandNavy,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Level Reward',
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          (_pendingLevelReward?.granted ?? false)
                              ? '+${_pendingLevelReward!.coinsAwarded} Coins · +${_pendingLevelReward!.diamondsAwarded} Diamond'
                              : 'Already Claimed',
                          style: const TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!_levelBonusClaimedForPending) ...[
                SizedBox(
                  width: double.infinity,
                  child: RewardedAdButton(
                    placement: RewardedAdPlacement.levelBonus,
                    adsManager: _adsManager,
                    height: 44,
                    enableSheen: _graphicsQuality != GraphicsQuality.low,
                    onGrantDiamonds: (int amount) async {
                      await _handleWatchAdForDiamond(amount);
                      if (!mounted) return;
                      setState(() {
                        _levelBonusClaimedForPending = true;
                        _levelBonusStatusMessage =
                            '+$amount Bonus Diamonds Earned';
                      });
                    },
                    onDiamondOutcome: (DiamondAdOutcome outcome) {
                      if (!mounted) return;
                      setState(() {
                        if (outcome.earned) {
                          _levelBonusClaimedForPending = true;
                          _levelBonusStatusMessage = outcome.message;
                        } else {
                          _levelBonusStatusMessage = outcome.message;
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_levelBonusStatusMessage != null) ...[
                Text(
                  _levelBonusStatusMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _levelBonusClaimedForPending
                        ? const Color(0xFF15803D)
                        : const Color(0xFF0369A1),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TactileButton3D(
                  label: _continuingLevelTransition
                      ? 'Loading Ad'
                      : 'Continue To LV $nextLevel',
                  icon: Icons.play_arrow_rounded,
                  topColor: const Color(0xFF60D5FA),
                  color: const Color(0xFF0284C7),
                  shadowColor: const Color(0xFF0369A1),
                  enableSheen: _graphicsQuality != GraphicsQuality.low &&
                      !_continuingLevelTransition,
                  enabled: !_continuingLevelTransition,
                  onPressed: _continuingLevelTransition
                      ? null
                      : _continueAfterLevelCompletion,
                ),
              ),
              ListenableBuilder(
                listenable: _adsManager.levelUpInterstitial,
                builder: (BuildContext context, Widget? _) {
                  final bool readyForBreak =
                      _adsManager.levelUpInterstitial.completedLevelsSinceLastAd +
                              1 >=
                          _adsManager.levelUpInterstitial.levelFrequency &&
                      _adsManager.levelUpInterstitial.isReady &&
                      !_adsManager.wasRewardedRecentlyShown();
                  if (!readyForBreak) return const SizedBox.shrink();
                  return const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Short Ad Break Before Next Stage',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRankLadderOverlay() {
    final RankBadge current = _currentRankBadge;
    final RankBadge? next = RankBadge.nextAfter(current);
    final double progress = RankBadge.progressInRank(_goldenCoins);

    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.48),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        child: _Modern3DCard(
          width: 410,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedRankBadge3D(
                    badge: current,
                    size: 46,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '7-Tier Rank Ladder',
                          style: TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          current.label,
                          style: TextStyle(
                            color: current.category.darkColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          next != null
                              ? '$_goldenCoins / ${next.requiredGoldenCoins} Golden Coins To ${next.label}'
                              : '$_goldenCoins Golden Coins · Peak Grandmaster Tier!',
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ModalCloseButton3D(
                    onPressed: () {
                      setState(() {
                        _showRankLadder = false;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE2E8F0),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    current.category.primaryColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  'Collect Spinning 3D Golden Coins Along Flight Paths And Score Milestones To Promote Across The 7 Competitive Ranks: Bronze → Silver → Gold → Platinum → Diamond → Heroic → Grandmaster.',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int index = 0;
                          index < RankBadge.values.length;
                          index++) ...[
                        if (index > 0) const SizedBox(height: 6),
                        Builder(
                          builder: (BuildContext context) {
                            final RankBadge b = RankBadge.values[index];
                            final bool isCurrent = b.index == current.index;
                            final bool unlocked =
                                _goldenCoins >= b.requiredGoldenCoins;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? b.category.badgeBgColor
                                    : (unlocked
                                        ? const Color(0xFFF8FAFC)
                                        : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isCurrent
                                      ? b.category.primaryColor
                                      : GameColors.panelBorder
                                          .withValues(alpha: 0.12),
                                  width: isCurrent ? 1.8 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  AnimatedRankBadge3D(
                                    badge: b,
                                    size: 32,
                                    locked: !unlocked,
                                    enableGlow: isCurrent,
                                    phaseOffset: index * 0.14,
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              b.label,
                                              style: TextStyle(
                                                color: unlocked
                                                    ? b.category.darkColor
                                                    : const Color(0xFF64748B),
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            if (isCurrent) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 5,
                                                  vertical: 1.5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      b.category.primaryColor,
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                ),
                                                child: const Text(
                                                  'Current',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Text(
                                          b.difficultySummary,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: unlocked
                                          ? const Color(0xFFFEF3C7)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: unlocked
                                            ? const Color(0xFFF59E0B)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const CoinIcon(size: 11),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${b.requiredGoldenCoins}',
                                          style: TextStyle(
                                            color: unlocked
                                                ? const Color(0xFF92400E)
                                                : const Color(0xFF64748B),
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLevelProgressOverlay() {
    final int lv = _playerLevel;
    final String rankTitle = CoinProgression.rankTitleForLevel(lv);
    final int into = CoinProgression.pillarsIntoCurrentLevel(_totalPillars);
    final int span = CoinProgression.pillarsSpanForCurrentLevel(_totalPillars);
    final int remaining =
        CoinProgression.pillarsRemainingToNextLevel(_totalPillars);
    final double progress =
        CoinProgression.progressInCurrentLevel(_totalPillars);
    final int pct = (progress * 100).round().clamp(0, 100);
    final int shownLifelines =
        lv > 1 ? _lifelinesToReachLevel : _totalLifelinesUsed;

    return GestureDetector(
      onTap: () => setState(() => _showLevelModal = false),
      child: Container(
        color: GameColors.brandNavy.withValues(alpha: 0.48),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          child: GestureDetector(
            onTap: () {},
            child: SingleChildScrollView(
              child: _Modern3DCard(
                width: 390,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF1E3A8A),
                                Color(0xFF0F172A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF59E0B),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'LV',
                                style: TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0,
                                ),
                              ),
                              Text(
                                '$lv',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Level Progression',
                                style: TextStyle(
                                  color: Color(0xFF0284C7),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                rankTitle,
                                style: const TextStyle(
                                  color: GameColors.brandNavy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '$remaining More Pillars To Reach LV ${lv + 1}',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ModalCloseButton3D(
                          onPressed: () {
                            setState(() => _showLevelModal = false);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F9FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              const Color(0xFF38BDF8).withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'LV $lv → LV ${lv + 1}',
                                style: const TextStyle(
                                  color: Color(0xFF0369A1),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '$into / $span Pillars ($pct%)',
                                style: const TextStyle(
                                  color: Color(0xFF0369A1),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: Colors.white,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF0284C7),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Clearing Sky Pillars Advances Your Player Level, Boosts Cruise Speed, And Increases Rare Diamond Drop Intensity. Every 200 Pillars Awards +1 Bonus Diamond!',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: GameColors.panelBorder
                                    .withValues(alpha: 0.12),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Total Pillars',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$_totalPillars',
                                  style: const TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF1F2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF43F5E)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Lifelines To LV $lv',
                                  style: const TextStyle(
                                    color: Color(0xFFBE123C),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const HeartIcon(size: 13, filled: true),
                                    const SizedBox(width: 4),
                                    Text(
                                      '$shownLifelines',
                                      style: const TextStyle(
                                        color: Color(0xFF9F1239),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    PressDepth3D(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          onTap: () {
                            _sfx.play(GameSfx.swoosh);
                            setState(() {
                              _showLevelModal = false;
                              _showAchievementsModal = true;
                            });
                          },
                          borderRadius: BorderRadius.circular(13),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  Color(0xFFF0F9FF),
                                  Color(0xFFE0F2FE),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: const Color(0xFF38BDF8),
                                width: 1.2,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x300284C7),
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Text(
                              'View Career Achievements →',
                              style: TextStyle(
                                color: Color(0xFF0369A1),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmExchangeCoinsFromModal() async {
    if (_isExchangingCoins) return;
    if (_goldenCoins < CoinProgression.coinExchangeCost) {
      final int missing = CoinProgression.coinExchangeCost - _goldenCoins;
      _sfx.play(GameSfx.hit);
      setState(() {
        _coinsModalExchangeIsError = true;
        _coinsModalExchangeMessage =
            'You Need $missing More Gold Coins To Exchange For 1 Diamond. Collect Coins In Flight To Reach 100!';
      });
      return;
    }

    _sfx.play(GameSfx.swoosh);
    bool dialogBusy = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: GameColors.brandNavy.withValues(alpha: 0.48),
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: StaggeredEntrance3D(
                durationMs: 200,
                beginScale: 0.92,
                child: DimensionalCard3D(
                  maxWidth: 360,
                  borderRadius: 22,
                  padding: const EdgeInsets.all(20),
                  graphicsQuality: _graphicsQuality,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: <Color>[
                                  Color(0xFFFEF3C7),
                                  Color(0xFFE0F2FE),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: const Color(0xFF38BDF8)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const CoinIcon(size: 20),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Currency Exchange',
                                  style: TextStyle(
                                    color: Color(0xFF0284C7),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                Text(
                                  'Confirm Coin Exchange',
                                  style: TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Exchange Rate: 100 Gold Coins = 1 Diamond',
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0xFFFFFBEB),
                              Color(0xFFF0F9FF),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                const Color(0xFFF59E0B).withValues(alpha: 0.45),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Cost',
                                  style: TextStyle(
                                    color: Color(0xFF78350F),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CoinIcon(size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      '100 Gold Coins',
                                      style: TextStyle(
                                        color: Color(0xFF92400E),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Reward',
                                  style: TextStyle(
                                    color: Color(0xFF0369A1),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    DiamondIcon(size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      '1 Diamond',
                                      style: TextStyle(
                                        color: Color(0xFF0C4A6E),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'After Exchange',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_goldenCoins - CoinProgression.coinExchangeCost} Coins · ${_diamonds + CoinProgression.coinExchangeRewardDiamonds} Diamonds',
                                  style: const TextStyle(
                                    color: GameColors.brandNavy,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TactileButton3D(
                              label: 'Cancel',
                              topColor: Colors.white,
                              color: const Color(0xFFF1F5F9),
                              shadowColor: const Color(0xFFCBD5E1),
                              textColor: GameColors.brandNavy,
                              height: 44,
                              fontSize: 13,
                              enabled: !dialogBusy,
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TactileButton3D(
                              label: dialogBusy
                                  ? 'Exchanging...'
                                  : 'Confirm Exchange',
                              topColor: const Color(0xFF38BDF8),
                              color: const Color(0xFF0284C7),
                              shadowColor: const Color(0xFF0369A1),
                              height: 44,
                              fontSize: 13,
                              enabled: !dialogBusy,
                              onPressed: () async {
                                setDialogState(() => dialogBusy = true);
                                final CoinExchangeResult res =
                                    await _handleExchangeCoinsForDiamond();
                                if (!ctx.mounted) return;
                                Navigator.of(dialogContext).pop();
                                if (!mounted) return;
                                setState(() {
                                  _coinsModalExchangeIsError = !res.ok;
                                  _coinsModalExchangeMessage = res.ok
                                      ? 'Exchanged 100 Gold Coins For 1 Diamond!'
                                      : (res.reason == 'insufficient_coins'
                                          ? 'Need ${res.deficit > 0 ? res.deficit : CoinProgression.coinExchangeCost} More Gold Coins To Exchange For 1 Diamond (${res.goldenCoins}/${CoinProgression.coinExchangeCost}).'
                                          : (res.reason ??
                                              'Could Not Complete Exchange.'));
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCoinsRewardsOverlay() {
    final RankBadge current = _currentRankBadge;
    final RankBadge? next = RankBadge.nextAfter(current);
    final double progress = RankBadge.progressInRank(_goldenCoins);
    final int pct = (progress * 100).round().clamp(0, 100);
    final bool canExchange = _goldenCoins >= CoinProgression.coinExchangeCost;

    return GestureDetector(
      onTap: () => setState(() {
        _showCoinsModal = false;
        _coinsModalExchangeMessage = null;
      }),
      child: Container(
        color: GameColors.brandNavy.withValues(alpha: 0.48),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          child: GestureDetector(
            onTap: () {},
            child: SingleChildScrollView(
              child: _Modern3DCard(
                width: 390,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFFFEF3C7),
                                Color(0xFFFDE68A),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFF59E0B),
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const CoinIcon(size: 28),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Golden Coins & Rank Power',
                                style: TextStyle(
                                  color: Color(0xFFD97706),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                '$_goldenCoins Golden Coins',
                                style: const TextStyle(
                                  color: GameColors.brandNavy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                next != null
                                    ? '${next.requiredGoldenCoins - _goldenCoins} More For ${next.label}'
                                    : 'Maximum Grandmaster Tier Unlocked!',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ModalCloseButton3D(
                          onPressed: () {
                            setState(() {
                              _showCoinsModal = false;
                              _coinsModalExchangeMessage = null;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: current.category.badgeBgColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: current.category.primaryColor
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              AnimatedRankBadge3D(
                                badge: current,
                                size: 30,
                                enableGlow: false,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current Rank: ${current.label}',
                                      style: TextStyle(
                                        color: current.category.darkColor,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      current.difficultySummary,
                                      style: const TextStyle(
                                        color: Color(0xFF475569),
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: const TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 7,
                              backgroundColor: Colors.white,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                current.category.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F9FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              const Color(0xFF38BDF8).withValues(alpha: 0.55),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const CoinIcon(size: 16),
                              const SizedBox(width: 5),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Exchange Coins For Diamonds',
                                      style: TextStyle(
                                        color: GameColors.brandNavy,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      '100 Gold Coins = 1 Diamond',
                                      style: TextStyle(
                                        color: Color(0xFF0369A1),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: _isExchangingCoins
                                    ? null
                                    : _confirmExchangeCoinsFromModal,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: canExchange
                                      ? const Color(0xFF0284C7)
                                      : const Color(0xFF94A3B8),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Exchange',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    DiamondIcon(size: 12),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_coinsModalExchangeMessage != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _coinsModalExchangeIsError
                                    ? const Color(0xFFFEF2F2)
                                    : const Color(0xFFF0FDF4),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _coinsModalExchangeIsError
                                      ? const Color(0xFFFCA5A5)
                                      : const Color(0xFF86EFAC),
                                ),
                              ),
                              child: Text(
                                _coinsModalExchangeMessage!,
                                style: TextStyle(
                                  color: _coinsModalExchangeIsError
                                      ? const Color(0xFFB91C1C)
                                      : const Color(0xFF15803D),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              const Color(0xFFF59E0B).withValues(alpha: 0.45),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CoinIcon(size: 15),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Golden Coins Spawn Every 2 Pillars In Speed Up And Every 3 Pillars In Classic. Collect Them To Advance Automatically Across All 7 Ranks.',
                              style: TextStyle(
                                color: Color(0xFF78350F),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _TactileButton(
                      label: 'Inspect 7-Tier Rank Progression →',
                      color: const Color(0xFFF59E0B),
                      shadowColor: const Color(0xFFB45309),
                      onPressed: () {
                        _sfx.play(GameSfx.swoosh);
                        setState(() {
                          _showCoinsModal = false;
                          _coinsModalExchangeMessage = null;
                          _showRankLadder = true;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAchievementsOverlay() {
    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.48),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: SingleChildScrollView(
          child: _Modern3DCard(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Milestones & Rewards',
                            style: TextStyle(
                              color: GameColors.accentSky,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Achievements (${_unlockedAchievements.length}/${AchievementDef.all.length})',
                            style: const TextStyle(
                              color: GameColors.brandNavy,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ModalCloseButton3D(
                      onPressed: () {
                        setState(() {
                          _showAchievementsModal = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 340),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: AchievementDef.all.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (BuildContext context, int index) {
                      final AchievementDef ach = AchievementDef.all[index];
                      final bool earned =
                          _unlockedAchievements.contains(ach.id);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: earned
                              ? const Color(0xFFF0FDF4)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: earned
                                ? const Color(0xFF22C55E)
                                : GameColors.panelBorder.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              earned
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: earned
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFF94A3B8),
                              size: 20,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ach.title,
                                    style: const TextStyle(
                                      color: GameColors.brandNavy,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    ach.description,
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '+${ach.diamondReward}',
                                    style: const TextStyle(
                                      color: Color(0xFF0369A1),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const DiamondIcon(size: 11),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsOverlay() {
    return Container(
      color: GameColors.brandNavy.withValues(alpha: 0.48),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: SingleChildScrollView(
          child: _Modern3DCard(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preferences',
                            style: TextStyle(
                              color: Color(0xFF0284C7),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Game Settings',
                            style: TextStyle(
                              color: GameColors.brandNavy,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PressDepth3D(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: () {
                            _sfx.play(GameSfx.swoosh);
                            setState(() => _showSettingsModal = false);
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: <Color>[
                                  Colors.white,
                                  Color(0xFFF1F5F9),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: GameColors.panelBorder
                                    .withValues(alpha: 0.14),
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x180F2744),
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: GameColors.brandNavy,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GameColors.panelBorder.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.graphic_eq_rounded,
                          size: 18,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sound Effects',
                              style: TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Flaps, Scores, Purchases & Milestones',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TactileSwitch3D(
                        value: _sfx.sfxEnabled,
                        semanticLabel: 'Sound Effects',
                        onChanged: (_) => _toggleSfxEnabled(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GameColors.panelBorder.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.music_note_rounded,
                          size: 18,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Background Music',
                              style: TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Dynamic Skyline Soundtrack During Flight',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TactileSwitch3D(
                        value: _sfx.bgmEnabled,
                        semanticLabel: 'Background Music',
                        onChanged: (_) => _toggleBgmEnabled(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Colors.white, Color(0xFFF8FAFC)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GameColors.panelBorder.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _sfx.muted
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          _sfx.muted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          size: 18,
                          color: _sfx.muted
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF16A34A),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Master Audio',
                              style: TextStyle(
                                color: GameColors.brandNavy,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _sfx.muted
                                  ? 'Global Volume Output (Muted)'
                                  : 'Global Volume Output (Active)',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TactileSwitch3D(
                        value: !_sfx.muted,
                        activeColor: const Color(0xFF059669),
                        activeGlowColor: const Color(0xFF34D399),
                        semanticLabel: 'Master Audio',
                        onChanged: (_) => _toggleMute(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GameColors.panelBorder.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Arcade Difficulty',
                        style: TextStyle(
                          color: GameColors.brandNavy,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _DifficultySelector(
                        selected: _difficulty,
                        onSelected: (DifficultyLevel difficulty) {
                          _sfx.play(GameSfx.swoosh);
                          setState(() => _difficulty = difficulty);
                          _persistProgress(immediate: true);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: GameColors.panelBorder.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Graphics Quality',
                            style: TextStyle(
                              color: GameColors.brandNavy,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _graphicsQuality.hint,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _GraphicsQualitySelector(
                        selected: _graphicsQuality,
                        onSelected: _selectGraphicsQuality,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _TactileButton(
                  label: 'Done',
                  color: GameColors.brandNavy,
                  shadowColor: const Color(0xFF09172B),
                  onPressed: () {
                    _sfx.play(GameSfx.swoosh);
                    setState(() => _showSettingsModal = false);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutlinedText extends StatelessWidget {
  const _OutlinedText({
    required this.text,
    required this.fontSize,
    required this.strokeWidth,
    required this.fillColor,
    required this.strokeColor,
  });

  final String text;
  final double fontSize;
  final double strokeWidth;
  final Color fillColor;
  final Color strokeColor;

  @override
  Widget build(BuildContext context) {
    final TextStyle base = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
      height: 1.05,
    );

    return Stack(
      children: [
        Transform.translate(
          offset: const Offset(0, 4),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: base.copyWith(
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = strokeWidth
                ..strokeJoin = StrokeJoin.round
                ..color = const Color(0xFF0E2544).withValues(alpha: 0.28),
            ),
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = strokeColor,
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: base.copyWith(color: fillColor),
        ),
      ],
    );
  }
}

class _HudIconButton extends StatefulWidget {
  const _HudIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  State<_HudIconButton> createState() => _HudIconButtonState();
}

class _HudIconButtonState extends State<_HudIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.88)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.88, end: 1.14)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 38,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.14, end: 1.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 32,
    ),
  ]).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    _controller.forward(from: 0.0);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Tooltip(
        message: widget.tooltip,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: _handleTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0xFAFFFFFF),
                    Color(0xF0EFF6FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: GameColors.panelBorder.withValues(alpha: 0.22),
                  width: 1.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x280F2744),
                    offset: Offset(0, 3),
                  ),
                  BoxShadow(
                    color: Color(0x180F2744),
                    blurRadius: 10,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                widget.icon,
                color: GameColors.brandNavy,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.selected,
    required this.compact,
    required this.onSelected,
  });

  final GameMode selected;
  final bool compact;
  final ValueChanged<GameMode> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget buildBtn(GameMode mode) {
      final bool active = mode == selected;
      final Color activeColor = mode == GameMode.speedUp
          ? GameColors.accentGold
          : GameColors.accentSky;
      final Color activeTopColor = mode == GameMode.speedUp
          ? const Color(0xFFFBBF24)
          : const Color(0xFF38BDF8);
      final Color lipColor = mode == GameMode.speedUp
          ? const Color(0xFFB45309)
          : const Color(0xFF0369A1);
      return PressDepth3D(
        pressedScale: 0.96,
        pressedOffsetY: 1.5,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: () => onSelected(mode),
            borderRadius: BorderRadius.circular(9),
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                gradient: active
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[activeTopColor, activeColor],
                      )
                    : null,
                borderRadius: BorderRadius.circular(9),
                boxShadow: active
                    ? <BoxShadow>[
                        BoxShadow(
                          color: lipColor,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                mode.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: active ? Colors.white : GameColors.brandNavy,
                  fontSize: compact ? 12 : 12.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final List<GameMode> modes = GameMode.values;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFF6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: GameColors.panelBorder.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < modes.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(child: buildBtn(modes[i])),
          ],
        ],
      ),
    );
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({
    required this.selected,
    required this.onSelected,
  });

  final DifficultyLevel selected;
  final ValueChanged<DifficultyLevel> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFF6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: GameColors.panelBorder.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < DifficultyLevel.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Builder(
                builder: (BuildContext context) {
                  final DifficultyLevel diff = DifficultyLevel.values[i];
                  final bool active = diff == selected;
                  return PressDepth3D(
                    pressedScale: 0.96,
                    pressedOffsetY: 1.5,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        onTap: () => onSelected(diff),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 36),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: active
                                ? LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: <Color>[
                                      diff.accentColor.withValues(alpha: 0.85),
                                      diff.accentColor,
                                    ],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: active
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: diff.accentColor
                                          .withValues(alpha: 0.36),
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            diff.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  active ? Colors.white : GameColors.brandNavy,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GraphicsQualitySelector extends StatelessWidget {
  const _GraphicsQualitySelector({
    required this.selected,
    required this.onSelected,
  });

  final GraphicsQuality selected;
  final ValueChanged<GraphicsQuality> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EFF6),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: GameColors.panelBorder.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < GraphicsQuality.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Builder(
                builder: (BuildContext context) {
                  final GraphicsQuality quality = GraphicsQuality.values[i];
                  final bool active = quality == selected;
                  return PressDepth3D(
                    pressedScale: 0.96,
                    pressedOffsetY: 1.5,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: InkWell(
                        onTap: () => onSelected(quality),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 36),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: active
                                ? const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: <Color>[
                                      Color(0xFF38BDF8),
                                      Color(0xFF0284C7),
                                    ],
                                  )
                                : null,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: active
                                ? const <BoxShadow>[
                                    BoxShadow(
                                      color: Color(0xFF0369A1),
                                      offset: Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            quality.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  active ? Colors.white : GameColors.brandNavy,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Modern3DCard extends StatelessWidget {
  const _Modern3DCard({
    required this.width,
    required this.child,
  });

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return StaggeredEntrance3D(
      durationMs: 200,
      offsetY: 12,
      child: DimensionalCard3D(
        maxWidth: width,
        padding: const EdgeInsets.all(18),
        borderRadius: 22,
        topColor: Colors.white,
        bottomColor: const Color(0xFFF6FAFF),
        elevationOffset: 5,
        glowColor: const Color(0x300F2744),
        child: child,
      ),
    );
  }
}

class _TactileButton extends StatelessWidget {
  const _TactileButton({
    required this.label,
    required this.color,
    required this.shadowColor,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Color shadowColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TactileButton3D(
      label: label,
      color: color,
      shadowColor: shadowColor,
      onPressed: onPressed,
    );
  }
}

class _LevelProgressBadge extends StatelessWidget {
  const _LevelProgressBadge({
    required this.level,
    required this.totalPillars,
    required this.diamonds,
    this.fullWidth = false,
  });

  final int level;
  final int totalPillars;
  final int diamonds;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final int intoLevel = CoinProgression.pillarsIntoCurrentLevel(totalPillars);
    final int span = CoinProgression.pillarsSpanForCurrentLevel(totalPillars);
    final double progress = CoinProgression.progressInCurrentLevel(totalPillars);
    final int remaining = CoinProgression.pillarsRemainingToNextLevel(totalPillars);
    final String rankTitle = CoinProgression.rankTitleForLevel(level);

    return Container(
      width: fullWidth ? double.infinity : null,
      constraints: fullWidth ? null : const BoxConstraints(maxWidth: 380),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: GameColors.panelBorder.withValues(alpha: 0.14),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180F2744),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: GameColors.brandNavy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'LV $level',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rankTitle,
                    style: const TextStyle(
                      color: GameColors.brandNavy,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const DiamondIcon(size: 11),
                      const SizedBox(width: 3),
                      Text(
                        '$diamonds',
                        style: const TextStyle(
                          color: Color(0xFF0369A1),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$intoLevel/${span}p (${remaining}p Left)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(
                GameColors.accentSky,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankProgressButton extends StatelessWidget {
  const _RankProgressButton({
    required this.badge,
    required this.goldenCoins,
    required this.onPressed,
    this.earnedRun = 0,
  });

  final RankBadge badge;
  final int goldenCoins;
  final VoidCallback onPressed;
  final int earnedRun;

  @override
  Widget build(BuildContext context) {
    final RankBadge? next = RankBadge.nextAfter(badge);
    final double progress = RankBadge.progressInRank(goldenCoins);

    return PressDepth3D(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  Colors.white,
                  badge.category.badgeBgColor,
                ],
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: badge.category.primaryColor.withValues(alpha: 0.55),
                width: 1.2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: badge.category.primaryColor.withValues(alpha: 0.2),
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    AnimatedRankBadge3D(
                      badge: badge,
                      size: 28,
                      enableGlow: false,
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              badge.label,
                              style: TextStyle(
                                color: badge.category.darkColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CoinIcon(size: 10),
                                  const SizedBox(width: 3),
                                  Text(
                                    earnedRun > 0
                                        ? '$goldenCoins (+$earnedRun)'
                                        : '$goldenCoins Coins',
                                    style: const TextStyle(
                                      color: Color(0xFF92400E),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Text(
                          next != null
                              ? '${next.requiredGoldenCoins - goldenCoins} Coins To ${next.label} · ${badge.difficultySummary}'
                              : 'Peak Tier · ${badge.difficultySummary}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Ranks',
                    style: TextStyle(
                      color: badge.category.darkColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: badge.category.darkColor,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4.5,
                  backgroundColor: Colors.white,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    badge.category.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _CompactHeaderMilestoneBanner extends StatelessWidget {
  const _CompactHeaderMilestoneBanner({
    required this.event,
    required this.progress,
  });

  final MilestoneBannerEvent event;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final double p = progress.clamp(0.0, 1.0);
    final double fadeIn = (p / 0.14).clamp(0.0, 1.0);
    final double fadeOut = p > 0.82 ? ((1.0 - p) / 0.18).clamp(0.0, 1.0) : 1.0;
    final double opacity = (fadeIn * fadeOut).clamp(0.0, 1.0);
    final double slideY = (1.0 - Curves.easeOutBack.transform(fadeIn)) * -18.0;
    final double popScale = 0.90 + 0.10 * Curves.easeOutBack.transform(fadeIn);

    final bool isRank = event.kind == MilestoneBannerKind.rankUp;
    final bool isPillarDiamond =
        event.kind == MilestoneBannerKind.pillarDiamond;
    final RankBadge rank = event.rankBadge ?? RankBadge.values.first;
    final int level = event.level ?? 1;
    final int awardedDiamonds =
        event.diamondsAwarded ?? CoinProgression.milestoneDiamondReward;
    final int milestonePillars =
        event.milestonePillars ?? CoinProgression.pillarsPerMilestoneDiamond;

    final Color borderColor = isRank
        ? rank.category.highlightColor
        : (isPillarDiamond
            ? const Color(0xFF7DD3FC)
            : const Color(0xFFFACC15));
    final Color glowColor = isRank
        ? rank.category.primaryColor
        : (isPillarDiamond
            ? const Color(0xFF0EA5E9)
            : const Color(0xFFF59E0B));
    final Color darkColor = isRank
        ? rank.category.darkColor
        : (isPillarDiamond
            ? const Color(0xFF0C4A6E)
            : const Color(0xFF1E3A8A));
    final double shine = (p >= 0.25 && p <= 0.72) ? (p - 0.25) / 0.47 : -1.0;

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, slideY),
        child: Transform.scale(
          scale: popScale,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 344),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _HeaderMilestoneGlowPainter(
                      primaryColor: glowColor,
                      highlightColor: borderColor,
                      progress: p,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        const Color(0xF50F172A),
                        darkColor.withValues(alpha: 0.96),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor, width: 1.8),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: glowColor.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isRank)
                        SizedBox(
                          width: 40,
                          height: 40,
                          child: CustomPaint(
                            painter: RankBadgePainter(
                              badge: rank,
                              shineProgress: shine,
                            ),
                          ),
                        )
                      else if (isPillarDiamond)
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                Color(0xFFBAE6FD),
                                Color(0xFF0284C7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x880369A1),
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const DiamondIcon(size: 24),
                        )
                      else
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                Color(0xFFFEF08A),
                                Color(0xFFF59E0B),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: const <BoxShadow>[
                              BoxShadow(
                                color: Color(0x88B45309),
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$level',
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                        ),
                      const SizedBox(width: 11),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isRank
                                      ? 'Rank Up!'
                                      : (isPillarDiamond
                                          ? 'Diamond Milestone!'
                                          : 'Level Up!'),
                                  style: TextStyle(
                                    color: borderColor,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.3,
                                    shadows: const <Shadow>[
                                      Shadow(
                                        color: Color(0xAA0F172A),
                                        offset: Offset(0, 1.5),
                                        blurRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                                if (isRank && event.prevRankBadge != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      '${event.prevRankBadge!.shortLabel} → ${rank.shortLabel}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ] else if (isPillarDiamond) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      '$milestonePillars Pillars',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ] else if (!isRank && event.prevLevel != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      'LV ${event.prevLevel} → LV $level',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              isRank
                                  ? rank.label
                                  : (isPillarDiamond
                                      ? (awardedDiamonds == 1
                                          ? '+1 Diamond Earned!'
                                          : '+$awardedDiamonds Diamonds Earned!')
                                      : 'Level $level Unlocked'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                                shadows: <Shadow>[
                                  Shadow(
                                    color: Color(0x99020617),
                                    offset: Offset(0, 2),
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderMilestoneGlowPainter extends CustomPainter {
  const _HeaderMilestoneGlowPainter({
    required this.primaryColor,
    required this.highlightColor,
    required this.progress,
  });

  final Color primaryColor;
  final Color highlightColor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width * 0.5, size.height * 0.5);
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: size.width * 1.06,
        height: size.height * 1.35,
      ),
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            primaryColor.withValues(alpha: 0.34),
            primaryColor.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCenter(
            center: center,
            width: size.width * 1.1,
            height: size.height * 1.4,
          ),
        ),
    );

    for (int i = 0; i < 6; i++) {
      final double ang = progress * math.pi * 2.8 + i * (math.pi / 3);
      final double sx = center.dx + math.cos(ang) * (size.width * 0.52);
      final double sy = center.dy + math.sin(ang) * (size.height * 0.62);
      final double r = 2.8 + math.sin(progress * math.pi * 6 + i).abs() * 1.6;
      canvas.drawCircle(
        Offset(sx, sy),
        r,
        Paint()
          ..color = (i.isEven ? Colors.white : highlightColor)
              .withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderMilestoneGlowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primaryColor != primaryColor;
}
