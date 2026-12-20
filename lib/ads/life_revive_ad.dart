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
///
/// Key guarantees:
/// 1. Structured `[ReviveDiag]` logging with build mode, masked ad unit ID,
///    millisecond timestamps, error codes, and `lastDebugReason` in debug mode.
/// 2. `deferGrantUntilDismissed: true`: never revives while the full-screen ad
///    is still open; always disposes the ad and calls `releaseFullScreenAd()`
///    BEFORE invoking `effectiveRevive()`.
/// 3. 3500ms grace window after `onAdDismissed` PLUS post-settle
///    `onLateRewardEarned` recovery guarded by a per-run `runId`, so a late
///    callback from an old run can NEVER revive a brand-new run.
/// 4. Exponential backoff retry (`2s, 4s, 8s, 16s, 32s, capped at 60s`) on
///    load failure, cancelled cleanly on `dispose()`, `disableAndClear()`, and
///    successful load.
/// 5. 55-minute cached ad expiry check before showing or reporting ready.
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
  ///
  /// When [canApply] is provided, [_applyReviveOnce] verifies it returns `true`
  /// before invoking [handler] and consuming the per-run revive cap.
  void setDefaultReviveHandler(
    FutureOr<void> Function()? handler, {
    bool Function()? canApply,
  }) {
    _defaultReviveHandler = handler;
    _canApplyRevive = handler == null ? null : canApply;
  }

  /// Injects a fake ad handle in unit tests and enables the placement.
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
  /// fresh run so late callbacks from a previous run can never revive the new one.
  void resetRunLimit() {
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

  /// Marks a successful revive in unit tests.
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
              'message=${error.message}',
            );
            _scheduleRetry();
            _safeNotify();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      _ad = null;
      _adLoadedAt = null;
      _diag('loadException error=$e');
      _scheduleRetry();
      _safeNotify();
    }
  }

  Future<bool> _applyReviveOnce({
    required int captureRunId,
    required FutureOr<void> Function() effectiveRevive,
    required String source,
  }) async {
    if (_disposed) {
      _recordDebugReason('reviveSkipped(disposed)');
      return false;
    }
    if (captureRunId != _currentRunId) {
      _diag(
        'reviveSkipped(run_changed capture=$captureRunId current=$_currentRunId source=$source)',
      );
      return false;
    }
    if (!canReviveThisRun) {
      _recordDebugReason('reviveSkipped(already_used_this_run)');
      return false;
    }
    final bool Function()? eligibilityCheck = _canApplyRevive;
    if (eligibilityCheck != null && !eligibilityCheck()) {
      _recordDebugReason('reviveSkipped(game_not_revivable source=$source)');
      return false;
    }

    try {
      await effectiveRevive();
      _revivesUsedThisRun += 1;
      _coordinator.markRewardedAdCompleted();
      _statusMessage = null;
      _lastDebugReason = null;
      _diag('reviveApplied source=$source runId=$captureRunId');
      return true;
    } catch (e, st) {
      _recordDebugReason('reviveSkipped(handler_error:$e)');
      _diag('reviveHandlerError source=$source error=$e\n$st');
      return false;
    }
  }

  /// Shows the revive rewarded ad, defers applying the revive until AFTER the
  /// ad is dismissed and `releaseFullScreenAd()` runs, and supports late
  /// `onUserEarnedReward` delivery both inside the 3500ms grace window and via
  /// the post-settle recovery hook (strictly scoped to [currentRunId]).
  Future<LifeReviveOutcome> showForRevive({
    FutureOr<void> Function()? onReviveEarned,
  }) async {
    if (_disposed) {
      _recordDebugReason('controller_disposed');
      return const LifeReviveOutcome(
        revived: false,
        message: 'Ad Unavailable',
      );
    }

    if (!canReviveThisRun) {
      _recordDebugReason('revive_already_used');
      _statusMessage = 'Revive Already Used This Run.';
      _safeNotify();
      return LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    }

    if (_showing) {
      return const LifeReviveOutcome(
        revived: false,
        message: 'Loading Ad',
      );
    }

    _discardExpiredAdIfNeeded();
    final RewardedAdHandle? ad = _ad;
    if (ad == null) {
      final String reason;
      if (!_coordinator.canRequestAds) {
        reason = 'consent_or_sdk_not_ready';
      } else if (!_enabled) {
        reason = 'placement_disabled';
      } else {
        load();
        reason = 'ad_not_loaded_or_expired';
      }
      _recordDebugReason(reason);
      _statusMessage = _formatUserFailureMessage(
        'Revive Ad Unavailable Right Now. Try Play Again.',
        reason,
      );
      _safeNotify();
      return LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      _recordDebugReason('fullscreen_lock_busy');
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage('Ad Unavailable', 'lock_busy'),
      );
    }

    // Dispose any stale handle retained from a previous attempt so an older
    // ad's callback can never collide with this presentation.
    _disposePendingLateAd();

    final int captureRunId = _currentRunId;
    _ad = null;
    _adLoadedAt = null;
    _showing = true;
    _statusMessage = null;
    _lastDebugReason = null;
    _safeNotify();

    // Always prefer the direct game-level revive handler when registered so
    // unmounting RewardedAdButton mid-ad can never drop a valid revive.
    final FutureOr<void> Function() effectiveRevive =
        _defaultReviveHandler ?? onReviveEarned ?? () {};

    bool attemptHoldsLock = true;
    bool lateReviveApplied = false;
    Future<bool>? lateReviveFuture;

    void releaseAttemptLockIfHeld(int elapsedMs) {
      if (!attemptHoldsLock) return;
      attemptHoldsLock = false;
      _showing = false;
      _coordinator.releaseFullScreenAd();
      _diag('releaseFullScreenAd +${elapsedMs}ms runId=$captureRunId');
    }

    final List<String> attemptEvents = <String>[];
    late final RewardedAdSettlement settlement;
    settlement = RewardedAdSettlement(
      placementTag: 'Revive',
      logPrefix: '[ReviveDiag]',
      deferGrantUntilDismissed: true,
      graceWindow: graceWindow,
      showSafetyTimeout: showSafetyTimeout,
      onEvent: (RewardedAdEvent event, [String? detail]) {
        attemptEvents.add(event.name);
        onEvent?.call(event, detail);
      },
      onGrantReward: () {},
      onLateRewardEarned: (String? rewardType, num? rewardAmount) async {
        _diag(
          'lateRewardAfterSettle type=${rewardType ?? "unknown"} '
          'amount=${rewardAmount ?? "null"} runId=$captureRunId',
        );
        _disposePendingLateAd();
        // If this late callback raced right into the post-settle microtask gap
        // before showForRevive() resumed, release this attempt's lock FIRST so
        // revive never executes while the full-screen ad lock is still held.
        releaseAttemptLockIfHeld(settlement.elapsedMs);
        final Future<bool> run = _applyReviveOnce(
          captureRunId: captureRunId,
          effectiveRevive: effectiveRevive,
          source: 'late_post_settle',
        );
        lateReviveFuture = run;
        final bool applied = await run;
        if (applied) {
          lateReviveApplied = true;
          _safeNotify();
        }
      },
    );

    settlement.markShowCalled(
      'mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(_adUnitId)} '
      'runId=$captureRunId',
    );

    try {
      await ad.show(
        onShowed: settlement.handleAdShowed,
        onUserEarnedReward: settlement.handleUserEarnedReward,
        onDismissed: settlement.handleAdDismissed,
        onFailedToShow: settlement.handleAdFailedToShow,
      );
      _diag('adShowReturned +${settlement.elapsedMs}ms runId=$captureRunId');
    } catch (e) {
      settlement.handleAdFailedToShow(message: e.toString());
    }

    // Settlement resolves only after dismiss + graceWindow (or immediately if
    // onUserEarnedReward already fired before dismiss). Note: reward is NOT
    // applied while the full-screen ad Activity is still open.
    final RewardSettlementResult result = await settlement.future;
    final Future<bool>? inFlightLateRevive = lateReviveFuture;
    if (inFlightLateRevive != null) {
      lateReviveApplied = await inFlightLateRevive || lateReviveApplied;
    }
    _diag(
      'attemptSettled mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(_adUnitId)} '
      'earned=${result.earned} lateApplied=$lateReviveApplied '
      'failedToShow=${result.failedToShow} timedOut=${result.timedOut} '
      'events=${attemptEvents.join(",")}',
    );
    settlement.dispose();

    // On real Android, calling ad.dispose() immediately after a grace-window
    // expiry or safety timeout unregisters the listener from AdInstanceManager
    // and silently drops a delayed onUserEarnedReward callback. Defer disposal
    // briefly unless the reward already settled/applied or the ad failed to show.
    if (result.earned || result.failedToShow || lateReviveApplied) {
      ad.dispose();
    } else {
      _deferDisposeForLateReward(ad);
    }

    releaseAttemptLockIfHeld(settlement.elapsedMs);

    late final LifeReviveOutcome outcome;
    if (result.earned || lateReviveApplied) {
      final bool applied = lateReviveApplied ||
          await _applyReviveOnce(
            captureRunId: captureRunId,
            effectiveRevive: effectiveRevive,
            source: 'settled',
          );
      if (applied) {
        outcome = const LifeReviveOutcome(
          revived: true,
          message: 'Full Life Restored!',
        );
      } else {
        final String reason = _lastDebugReason ?? 'revive_skipped';
        _statusMessage = _formatUserFailureMessage(
          'Could Not Resume Run. Try Play Again.',
          reason,
        );
        outcome = LifeReviveOutcome(
          revived: false,
          message: _statusMessage!,
        );
      }
    } else if (result.failedToShow) {
      final String reason =
          'ad_failed_to_show(${result.errorCode ?? "n/a"}:${result.errorMessage ?? "unknown"})';
      _recordDebugReason(reason);
      _statusMessage = _formatUserFailureMessage('Ad Unavailable', reason);
      outcome = LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    } else if (result.timedOut) {
      _recordDebugReason('show_safety_timeout');
      _statusMessage = _formatUserFailureMessage(
        'Ad Timed Out. Please Try Again.',
        'show_safety_timeout',
      );
      outcome = LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    } else {
      _recordDebugReason('onUserEarnedReward_not_received_before_grace_end');
      _statusMessage = _formatUserFailureMessage(
        'Watch Full Ad To Revive.',
        'reward_not_received',
      );
      outcome = LifeReviveOutcome(
        revived: false,
        message: _statusMessage!,
      );
    }

    _safeNotify();

    if (!_disposed) {
      load();
    }

    return outcome;
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRetry();
    _disposePendingLateAd();
    _ad?.dispose();
    _ad = null;
    _adLoadedAt = null;
    super.dispose();
  }
}
