import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../ads/ad_config.dart';
import '../ads/ads_manager.dart';
import '../ads/life_revive_ad.dart';
import '../ads/rewarded_ad_button.dart';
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