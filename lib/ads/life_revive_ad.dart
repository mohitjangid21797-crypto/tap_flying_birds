import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'rewarded_ad_settlement.dart';
import 'rewarded_ads.dart';

class LifeReviveOutcome {
  const LifeReviveOutcome({
    required this.revived,
    required this.message,
  });

  final bool revived;
  final String message;
}

/// Manages the rewarded ad placement for reviving on Game Over (restoring
/// full hearts with a countdown).
class LifeReviveAd extends ChangeNotifier {
  LifeReviveAd(
    this._coordinator, {
    this.graceWindow = AdConfig.rewardSettlementGraceWindow,
    this.adExpiryDuration = AdConfig.adExpiryDuration,
    this.showSafetyTimeout = AdConfig.showSafetyTimeout,
    this.retryBackoffSchedule = defaultRetryBackoffSchedule,
    this.onEvent,
    RewardedAdLoadFn? adLoader,
    DateTime Function()? now,
  })  : _adLoader = adLoader,
        _now = now ?? DateTime.now;

  static const int maxRevivesPerRun = 1;
  static const List<Duration> defaultRetryBackoffSchedule = <Duration>[
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 16),
    Duration(seconds: 32),
    Duration(seconds: 60),
  ];

  final AdsCoordinator _coordinator;
  final Duration graceWindow;
  final Duration adExpiryDuration;
  final Duration showSafetyTimeout;
  final List<Duration> retryBackoffSchedule;
  final void Function(RewardedAdEvent event, [String? detail])? onEvent;
  final RewardedAdLoadFn? _adLoader;
  final DateTime Function() _now;

  RewardedAdHandle? _ad;
  RewardedAdHandle? _pendingLateDisposeAd;
  Timer? _lateDisposeTimer;
  DateTime? _adLoadedAt;
  Timer? _retryTimer;
  int _retryAttempt = 0;
  int _currentRunId = 0;
  FutureOr<void> Function()? _defaultReviveHandler;
  bool Function()? _canApplyRevive;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  int _revivesUsedThisRun = 0;
  String? _statusMessage;
  String? _lastDebugReason;

  static const Duration lateRewardDisposeDelay = Duration(seconds: 30);

  bool get _isAdExpired {
    final DateTime? loadedAt = _adLoadedAt;
    if (_ad == null || loadedAt == null) return false;
    return _now().difference(loadedAt) >= adExpiryDuration;
  }

  bool get isReady =>
      _ad != null && !_isAdExpired && !_showing && canReviveThisRun;
  bool get isLoading => _loading;
  bool get isShowing => _showing;
  bool get hasRevivedThisRun => _revivesUsedThisRun >= maxRevivesPerRun;
  bool get canReviveThisRun => _revivesUsedThisRun < maxRevivesPerRun;
  int get revivesUsedThisRun => _revivesUsedThisRun;
  int get currentRunId => _currentRunId;
  int get retryAttempt => _retryAttempt;
  bool get hasPendingRetry => _retryTimer?.isActive ?? false;
  bool get isUnavailable =>
      !_loading &&
      (_ad == null || _isAdExpired) &&
      !_showing &&
      (!_enabled || _statusMessage != null);
  String? get statusMessage => _statusMessage;

  /// Debug-only diagnostic reason from the most recent failed/skipped revive.