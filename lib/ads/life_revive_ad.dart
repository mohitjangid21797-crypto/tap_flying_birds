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
  String? get lastDebugReason => _lastDebugReason;

  String get _adUnitId => AdConfig.reviveRewardedAdUnitId;

  void _diag(String message) {
    debugPrint('[ReviveDiag] $message');
  }

  void _recordDebugReason(String reason) {
    _lastDebugReason = reason;
    _diag('lastDebugReason=$reason');
  }

  String _formatUserFailureMessage(String baseMessage, String debugReason) {
    if (kDebugMode) {
      return '$baseMessage [$debugReason]';
    }
    return baseMessage;
  }

  /// Registers a direct game-level revive callback from FlappyGameScreen so
  /// rebuilding/unmounting [RewardedAdButton] mid-ad never drops a valid revive.
  void setDefaultReviveHandler(
    FutureOr<void> Function()? handler, {
    bool Function()? canApply,
  }) {
    _defaultReviveHandler = handler;
    _canApplyRevive = handler == null ? null : canApply;
    _diag('setDefaultReviveHandler registered=${handler != null}');
  }

  @visibleForTesting
  void setPreloadedAdForTesting(
    RewardedAdHandle handle, {
    DateTime? loadedAt,
  }) {
    _cancelRetry();
    _ad?.dispose();
    _ad = handle;
    _adLoadedAt = loadedAt ?? _now();
    _enabled = true;
    _loading = false;
    _retryAttempt = 0;
    _statusMessage = null;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _disposePendingLateAd() {
    _lateDisposeTimer?.cancel();
    _lateDisposeTimer = null;
    final RewardedAdHandle? pending = _pendingLateDisposeAd;
    _pendingLateDisposeAd = null;
    pending?.dispose();
  }

  void _deferDisposeForLateReward(RewardedAdHandle handle) {
    _disposePendingLateAd();
    _pendingLateDisposeAd = handle;
    _lateDisposeTimer = Timer(lateRewardDisposeDelay, _disposePendingLateAd);
    _diag(
      'deferredDisposeForLateReward delay=${lateRewardDisposeDelay.inSeconds}s',
    );
  }

  void _scheduleRetry() {
    if (_disposed || !_enabled || !_coordinator.canRequestAds) return;
    if (_retryTimer?.isActive ?? false) return;
    if (retryBackoffSchedule.isEmpty) return;

    final int idx = _retryAttempt < retryBackoffSchedule.length
        ? _retryAttempt
        : retryBackoffSchedule.length - 1;
    Duration delay = retryBackoffSchedule[idx];
    if (delay > AdConfig.maxLoadRetryDelay) {
      delay = AdConfig.maxLoadRetryDelay;
    }
    _retryAttempt += 1;
    _diag('loadRetryScheduled attempt=$_retryAttempt delay=${delay.inMilliseconds}ms');
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      load();
    });
  }

  void _discardExpiredAdIfNeeded() {
    if (_ad != null && _isAdExpired) {
      _diag(
        'discardingExpiredAd age=${_now().difference(_adLoadedAt!).inMinutes}m '
        'limit=${adExpiryDuration.inMinutes}m',
      );
      _ad?.dispose();
      _ad = null;
      _adLoadedAt = null;
    }
  }

  /// Resets the per-run revive cap and advances [currentRunId] when starting a
  /// fresh run. Avoid calling this while an ad is currently showing.
  void resetRunLimit() {
    if (_showing) {
      _diag('resetRunLimit ignored because ad is currently showing');
      return;
    }
    _currentRunId += 1;
    _disposePendingLateAd();
    final bool changed = _revivesUsedThisRun != 0 ||
        _statusMessage != null ||
        _lastDebugReason != null;
    _revivesUsedThisRun = 0;
    _statusMessage = null;
    _lastDebugReason = null;
    if (changed) {
      _safeNotify();
    }
    _discardExpiredAdIfNeeded();
    if (_enabled && _coordinator.canRequestAds && _ad == null) {
      load();
    }
  }

  @visibleForTesting
  void markReviveUsedForTesting() {
    if (_revivesUsedThisRun < maxRevivesPerRun) {
      _revivesUsedThisRun += 1;
      _safeNotify();
    }
  }

  void enableAndPreload() {
    if (_disposed) return;
    if (_adLoader == null && !AdConfig.isAndroidSupported) {
      _enabled = false;
      _statusMessage = 'Ad Unavailable';
      _safeNotify();
      return;
    }
    if (_adLoader == null && _adUnitId.isEmpty) {
      _enabled = false;
      _statusMessage = 'Ad Unavailable';
      _recordDebugReason('missing_prod_unit_id');
      _safeNotify();
      return;
    }
    _enabled = true;
    _statusMessage = null;
    load();
  }

  void disableAndClear() {
    _enabled = false;
    _loading = false;
    _cancelRetry();
    _disposePendingLateAd();
    _retryAttempt = 0;
    _ad?.dispose();
    _ad = null;
    _adLoadedAt = null;
    _safeNotify();
  }

  void load() {
    if (_disposed || !_enabled || !_coordinator.canRequestAds) {
      return;
    }
    _discardExpiredAdIfNeeded();
    if (_loading ||
        _showing ||
        _ad != null ||
        (_adLoader == null && _adUnitId.isEmpty)) {
      return;
    }

    _cancelRetry();
    _loading = true;
    _safeNotify();

    _diag(
      'loadStart mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(_adUnitId)}',
    );

    final RewardedAdLoadFn? customLoader = _adLoader;
    if (customLoader != null) {
      unawaited(
        customLoader(_adUnitId).then(
          (RewardedAdHandle? handle) {
            _loading = false;
            if (_disposed) {
              handle?.dispose();
              return;
            }
            if (handle == null) {
              _ad = null;
              _adLoadedAt = null;
              _diag('loadFailed customLoader returned null');
              _scheduleRetry();
            } else {
              _cancelRetry();
              _retryAttempt = 0;
              _ad = handle;
              _adLoadedAt = _now();
              _diag('loadSucceeded customLoader');
            }
            _safeNotify();
          },
          onError: (Object error) {
            _loading = false;
            _ad = null;
            _adLoadedAt = null;
            _diag('loadFailed customLoader error=$error');
            _scheduleRetry();
            _safeNotify();
          },
        ),
      );
      return;
    }

    try {
      RewardedAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _loading = false;
            if (_disposed) {
              ad.dispose();
              return;
            }
            _cancelRetry();
            _retryAttempt = 0;
            _ad = GoogleRewardedAdHandle(ad);
            _adLoadedAt = _now();
            _diag(
              'loadSucceeded mode=${AdConfig.buildModeLabel} '
              'unit=${AdConfig.maskAdUnitId(_adUnitId)}',
            );
            _safeNotify();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
            _ad = null;
            _adLoadedAt = null;
            _diag(
              'onAdFailedToLoad code=${error.code} domain=${error.domain} '