import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'rewarded_ad_settlement.dart';
import 'rewarded_ads.dart';

/// Explicit state machine for a single Life Revive ad transaction.
enum ReviveTransactionState {
  idle,
  showingAd,
  rewardReceived,
  waitingForDismissal,
  applyingRevive,
  revived,
  failed,
}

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
/// Guarantees:
/// 1. At most one successful revive per run (`runId`), committed ONLY after
///    the game-level revive handler finishes and passes optional state
///    verification (`verifyApplied`).
/// 2. Explicit [ReviveTransactionState] prevents overlapping revive executions
///    and duplicate commits across normal and late reward callbacks.
/// 3. Post-await guards re-verify `_disposed` and `captureRunId == _currentRunId`
///    after awaiting the revive handler so a restart or dispose mid-await can
///    never consume a new run's revive cap.
/// 4. Full-screen ad lock is always released in a `finally` block BEFORE the
///    revive handler executes.
/// 5. Deferred disposal preserves the ad handle after grace-window expiry or
///    `showSafetyTimeout` so delayed `onUserEarnedReward` callbacks on Android
///    can still revive the same run cleanly.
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
  int _transactionSeq = 0;
  int? _activeTransactionRunId;
  final Set<int> _appliedTransactionIds = <int>{};
  ReviveTransactionState _transactionState = ReviveTransactionState.idle;
  FutureOr<void> Function()? _defaultReviveHandler;
  bool Function()? _canApplyRevive;
  bool Function()? _verifyReviveApplied;
  bool _enabled = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  int _revivesUsedThisRun = 0;
  String? _statusMessage;
  String? _lastDebugReason;
  RewardedAdSettlement? _activeSettlement;
  bool _pendingReviveRejected = false;

  static const Duration lateRewardDisposeDelay = Duration(seconds: 30);

  bool get _isAdExpired {
    final DateTime? loadedAt = _adLoadedAt;
    if (_ad == null || loadedAt == null) return false;
    return _now().difference(loadedAt) >= adExpiryDuration;
  }

  ReviveTransactionState get transactionState => _transactionState;
  int? get activeTransactionRunId => _activeTransactionRunId;
  bool get isApplyingRevive =>
      _transactionState == ReviveTransactionState.applyingRevive;
  bool get isTransactionActive => _showing || isApplyingRevive;

  bool get isReady =>
      _ad != null &&
      !_isAdExpired &&
      !isTransactionActive &&
      canReviveThisRun;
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
      !isTransactionActive &&
      (!_enabled || _statusMessage != null);
  String? get statusMessage => _statusMessage;

  /// Debug-only diagnostic reason from the most recent failed/skipped revive.
  String? get lastDebugReason => _lastDebugReason;

  String get _adUnitId => AdConfig.reviveRewardedAdUnitId;

  void _diag(String message) {
    debugPrint('[ReviveDiag] $message');
  }

  void _setTransactionState(ReviveTransactionState next, [String? detail]) {
    if (_transactionState == next) return;
    final ReviveTransactionState prev = _transactionState;
    _transactionState = next;
    final String suffix =
        detail == null || detail.isEmpty ? '' : ' ($detail)';
    _diag(
      'txState ${prev.name}->${next.name} '
      'runId=${_activeTransactionRunId ?? _currentRunId}$suffix',
    );
  }

  void _recordDebugReason(String reason) {
    _lastDebugReason = reason;
    _diag(
      'lastDebugReason=$reason '
      'runId=$_currentRunId state=${_transactionState.name}',
    );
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
  /// Optionally accepts:
  /// - [canApply]: pre-check confirming the game is in a revivable state.
  /// - [verifyApplied]: post-check confirming the game state actually transitioned
  ///   to playing with full hearts, valid position/velocity, invulnerability, and
  ///   countdown before committing the per-run revive cap.
  void setDefaultReviveHandler(
    FutureOr<void> Function()? handler, {
    bool Function()? canApply,
    bool Function()? verifyApplied,
  }) {
    _defaultReviveHandler = handler;
    _canApplyRevive = handler == null ? null : canApply;
    _verifyReviveApplied = handler == null ? null : verifyApplied;
    _diag(
      'revive_handler_registered registered=${handler != null} '
      'hasCanApply=${_canApplyRevive != null} '
      'hasVerify=${_verifyReviveApplied != null} '
      'runId=$_currentRunId',
    );
  }

  /// Signals that the active game-level revive callback skipped applying
  /// (e.g., after a post-frame deferral when the game phase changed) so the
  /// per-run revive cap is not consumed and success is not reported.
  void rejectPendingReviveAttempt() {
    _pendingReviveRejected = true;
    _diag(
      'rejectPendingReviveAttempt flagged '
      'runId=$_currentRunId state=${_transactionState.name}',
    );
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
    if (_disposed) {
      handle.dispose();
      return;
    }
    _pendingLateDisposeAd = handle;
    _lateDisposeTimer = Timer(lateRewardDisposeDelay, _disposePendingLateAd);
    _diag(
      'deferredDisposeForLateReward delay=${lateRewardDisposeDelay.inSeconds}s '
      'runId=$_currentRunId',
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
    _diag(
      'loadRetryScheduled attempt=$_retryAttempt delay=${delay.inMilliseconds}ms',
    );
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      load(force: true);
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
  /// fresh run. Ignored only while a full-screen ad is actively showing.
  void resetRunLimit() {
    if (_showing) {
      _diag('resetRunLimit ignored because ad is currently showing');
      return;
    }
    _currentRunId += 1;
    _activeTransactionRunId = null;
    _appliedTransactionIds.clear();
    _pendingReviveRejected = false;
    _disposePendingLateAd();
    final bool changed = _revivesUsedThisRun != 0 ||
        _statusMessage != null ||
        _lastDebugReason != null ||
        _transactionState != ReviveTransactionState.idle;
    _revivesUsedThisRun = 0;
    _statusMessage = null;
    _lastDebugReason = null;
    _setTransactionState(ReviveTransactionState.idle, 'resetRunLimit');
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
      _setTransactionState(ReviveTransactionState.revived, 'testing');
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

  void load({bool force = false}) {
    if (_disposed || !_enabled || !_coordinator.canRequestAds) {
      return;
    }
    _discardExpiredAdIfNeeded();
    if (_loading ||
        isTransactionActive ||
        _ad != null ||
        (_adLoader == null && _adUnitId.isEmpty)) {
      return;
    }
    if (!force && (_retryTimer?.isActive ?? false)) {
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
              _statusMessage = 'Ad Failed To Load. Retrying...';
              _diag('loadFailed customLoader returned null');
              _scheduleRetry();
            } else {
              _cancelRetry();
              _retryAttempt = 0;
              _ad = handle;
              _adLoadedAt = _now();
              _statusMessage = null;
              _diag('loadSucceeded customLoader');
            }
            _safeNotify();
          },
          onError: (Object error) {
            _loading = false;
            _ad = null;
            _adLoadedAt = null;
            _statusMessage = 'Ad Failed To Load. Retrying...';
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
            _statusMessage = null;
            final ResponseInfo? info = ad.responseInfo;
            final AdapterResponseInfo? loadedAdapter =
                info?.loadedAdapterResponseInfo;
            _diag(
              'loadSucceeded mode=${AdConfig.buildModeLabel} '
              'unit=${AdConfig.maskAdUnitId(_adUnitId)} '
              'responseId=${info?.responseId ?? "null"} '
              'mediation=${info?.mediationAdapterClassName ?? "null"} '
              'adapter=${loadedAdapter?.adapterClassName ?? "null"} '
              'adSource=${loadedAdapter?.adSourceName ?? "null"}',
            );
            _safeNotify();
          },
          onAdFailedToLoad: (LoadAdError error) {
            _loading = false;
            _ad = null;
            _adLoadedAt = null;
            _statusMessage = 'Ad Failed To Load. Retrying...';
            _diag(
              'onAdFailedToLoad code=${error.code} domain=${error.domain} '
              'responseId=${error.responseInfo?.responseId ?? "null"} '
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
      _statusMessage = 'Ad Failed To Load. Retrying...';
      _diag('loadException error=$e');
      _scheduleRetry();
      _safeNotify();
    }
  }

  Future<bool> _applyReviveOnce({
    required int captureRunId,
    required int transactionId,
    required FutureOr<void> Function() effectiveRevive,
    required String source,
  }) async {
    if (_appliedTransactionIds.contains(transactionId) ||
        _transactionState == ReviveTransactionState.applyingRevive) {
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source '
        'reason=duplicate_or_in_flight',
      );
      return false;
    }
    if (_disposed) {
      _recordDebugReason('disposed_$source');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} reason=disposed_$source',
      );
      return false;
    }
    if (captureRunId != _currentRunId) {
      _recordDebugReason('stale_run');
      _diag(
        'revive_failed runId=$captureRunId currentRun=$_currentRunId '
        'tx=$transactionId state=${_transactionState.name} '
        'source=$source reason=stale_run',
      );
      return false;
    }
    if (!canReviveThisRun) {
      _recordDebugReason('cap_reached');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source '
        'reason=cap_reached used=$_revivesUsedThisRun max=$maxRevivesPerRun',
      );
      return false;
    }
    if (_canApplyRevive != null && !_canApplyRevive!()) {
      _setTransactionState(ReviveTransactionState.failed, 'game_not_revivable');
      _recordDebugReason('game_not_revivable');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source '
        'reason=game_not_revivable',
      );
      return false;
    }

    _activeTransactionRunId = captureRunId;
    _setTransactionState(
      ReviveTransactionState.applyingRevive,
      'source=$source tx=$transactionId',
    );
    _diag(
      'revive_validation_passed runId=$captureRunId tx=$transactionId '
      'state=${_transactionState.name} source=$source',
    );
    _pendingReviveRejected = false;

    try {
      _diag(
        'revive_handler_called runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source',
      );
      await effectiveRevive();
    } catch (e, st) {
      _pendingReviveRejected = false;
      _setTransactionState(ReviveTransactionState.failed, 'handler_error');
      _recordDebugReason('handler_error_$e');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source '
        'reason=handler_error error=$e\n$st',
      );
      return false;
    }

    // Re-check lifecycle invariants AFTER awaiting the revive handler so a
    // dispose or run restart occurring mid-await never corrupts a new run.
    if (_disposed) {
      _pendingReviveRejected = false;
      _setTransactionState(
        ReviveTransactionState.failed,
        'disposed_during_apply',
      );
      _recordDebugReason('disposed_$source');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} reason=disposed_during_apply',
      );
      return false;
    }
    if (captureRunId != _currentRunId) {
      _pendingReviveRejected = false;
      _recordDebugReason('stale_run');
      _diag(
        'revive_failed runId=$captureRunId currentRun=$_currentRunId '
        'tx=$transactionId state=${_transactionState.name} '
        'reason=stale_run_after_apply',
      );
      return false;
    }
    if (_pendingReviveRejected) {
      _pendingReviveRejected = false;
      _setTransactionState(
        ReviveTransactionState.failed,
        'game_not_revivable_deferred',
      );
      _recordDebugReason('game_not_revivable');
      _diag(
        'revive_failed runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} source=$source '
        'reason=game_not_revivable_deferred',
      );
      return false;
    }

    _diag(
      'revive_state_applied runId=$captureRunId tx=$transactionId '
      'state=${_transactionState.name} source=$source',
    );

    if (_verifyReviveApplied != null) {
      bool verified = false;
      try {
        verified = _verifyReviveApplied!();
      } catch (e, st) {
        _setTransactionState(ReviveTransactionState.failed, 'verify_error');
        _recordDebugReason('verify_error');
        _diag(
          'revive_failed runId=$captureRunId tx=$transactionId '
          'state=${_transactionState.name} reason=verify_error error=$e\n$st',
        );
        return false;
      }
      if (!verified) {
        _setTransactionState(
          ReviveTransactionState.failed,
          'bird_state_verification_failed',
        );
        _recordDebugReason('bird_state_verification_failed');
        _diag(
          'revive_failed runId=$captureRunId tx=$transactionId '
          'state=${_transactionState.name} '
          'reason=bird_state_verification_failed',
        );
        return false;
      }
      _diag(
        'bird_state_verified runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} verified=true',
      );
    } else {
      _diag(
        'bird_state_verified runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} verified=handler_completed',
      );
    }

    if (_appliedTransactionIds.length > 32) {
      _appliedTransactionIds.clear();
    }
    _appliedTransactionIds.add(transactionId);
    _revivesUsedThisRun += 1;
    _coordinator.markRewardedAdCompleted();
    _statusMessage = null;
    _lastDebugReason = null;
    _setTransactionState(
      ReviveTransactionState.revived,
      'source=$source tx=$transactionId',
    );
    _diag(
      'revive_completed runId=$captureRunId tx=$transactionId '
      'state=${_transactionState.name} source=$source '
      'used=$_revivesUsedThisRun/$maxRevivesPerRun',
    );
    return true;
  }

  /// Displays the preloaded revive rewarded ad and only applies the revive
  /// after the ad closes and the full-screen lock is released.
  Future<LifeReviveOutcome> showForRevive({
    FutureOr<void> Function()? onReviveEarned,
  }) async {
    if (_disposed) {
      _recordDebugReason('disposed');
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage('Ad Unavailable', 'disposed'),
      );
    }
    if (!canReviveThisRun) {
      _recordDebugReason('cap_reached');
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(
          'Revive Already Used This Run',
          'cap_reached',
        ),
      );
    }
    if (isTransactionActive) {
      _recordDebugReason('already_showing');
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(
          'Ad Already In Progress',
          'already_showing',
        ),
      );
    }

    _discardExpiredAdIfNeeded();
    final RewardedAdHandle? ad = _ad;
    if (ad == null) {
      _statusMessage = 'Ad Not Ready Yet. Retrying...';
      _recordDebugReason('ad_not_ready');
      load();
      _safeNotify();
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(
          'Ad Not Ready Yet. Retrying...',
          'ad_not_ready',
        ),
      );
    }

    if (!_coordinator.tryAcquireFullScreenAd()) {
      _recordDebugReason('coordinator_busy');
      _diag(
        'revive_failed runId=$_currentRunId state=${_transactionState.name} '
        'reason=coordinator_busy',
      );
      return LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(
          'Another Ad Is Showing',
          'coordinator_busy',
        ),
      );
    }

    // Discard any prior deferred ad before presenting a new revive ad so a
    // stale late callback cannot fire behind the newly opened ad.
    _disposePendingLateAd();
    _ad = null;
    _adLoadedAt = null;
    _showing = true;
    _statusMessage = null;
    _lastDebugReason = null;

    final int captureRunId = _currentRunId;
    final int transactionId = ++_transactionSeq;
    bool adDismissed = false;
    _activeTransactionRunId = captureRunId;
    _setTransactionState(ReviveTransactionState.showingAd, 'tx=$transactionId');
    _safeNotify();

    final FutureOr<void> Function() effectiveRevive =
        _defaultReviveHandler ?? onReviveEarned ?? () {};

    final RewardedAdSettlement settlement = RewardedAdSettlement(
      placementTag: 'Revive',
      logPrefix: '[ReviveDiag]',
      deferGrantUntilDismissed: true,
      graceWindow: graceWindow,
      showSafetyTimeout: showSafetyTimeout,
      onEvent: (RewardedAdEvent event, [String? detail]) {
        switch (event) {
          case RewardedAdEvent.showCalled:
            _diag(
              'ad_show_started runId=$captureRunId tx=$transactionId '
              'state=${_transactionState.name} ${detail ?? ""}',
            );
          case RewardedAdEvent.onAdShowed:
            _diag(
              'ad_showed runId=$captureRunId tx=$transactionId '
              'state=${_transactionState.name}',
            );
          case RewardedAdEvent.onUserEarnedReward:
            _diag(
              'reward_callback_received runId=$captureRunId tx=$transactionId '
              'state=${_transactionState.name} ${detail ?? ""}',
            );
            if (_showing) {
              _setTransactionState(
                ReviveTransactionState.rewardReceived,
                'tx=$transactionId',
              );
              if (!adDismissed) {
                _setTransactionState(
                  ReviveTransactionState.waitingForDismissal,
                  'tx=$transactionId',
                );
              }
            }
          case RewardedAdEvent.onAdDismissed:
            adDismissed = true;
            _diag(
              'ad_dismissed runId=$captureRunId tx=$transactionId '
              'state=${_transactionState.name}',
            );
          case RewardedAdEvent.onAdFailedToShow:
            _diag(
              'revive_failed runId=$captureRunId tx=$transactionId '
              'state=${_transactionState.name} reason=onAdFailedToShow '
              '${detail ?? ""}',
            );
          case RewardedAdEvent.onRewardGranted:
          case RewardedAdEvent.onRewardPersisted:
          case RewardedAdEvent.graceWindowExpired:
          case RewardedAdEvent.lateRewardAfterSettle:
          case RewardedAdEvent.showSafetyTimeout:
            break;
        }
        onEvent?.call(event, detail);
      },
      // Settlement confirms the ad reward before releasing the full-screen
      // lock. The actual revive transaction is executed and committed strictly
      // AFTER releaseFullScreenAd() inside _applyReviveOnce().
      onGrantReward: () {},
      onLateRewardEarned: (String? rewardType, num? rewardAmount) async {
        _diag(
          'reward_callback_received runId=$captureRunId tx=$transactionId '
          'state=${_transactionState.name} late=true '
          'type=${rewardType ?? "unknown"} amount=${rewardAmount ?? "null"}',
        );
        if (isTransactionActive) {
          _diag(
            'revive_failed runId=$captureRunId tx=$transactionId '
            'state=${_transactionState.name} '
            'reason=late_reward_while_transaction_active',
          );
          return;
        }
        _disposePendingLateAd();
        final bool applied = await _applyReviveOnce(
          captureRunId: captureRunId,
          transactionId: transactionId,
          effectiveRevive: effectiveRevive,
          source: 'late_post_settle',
        );
        if (!applied && captureRunId == _currentRunId && !_disposed) {
          _statusMessage = 'Could Not Revive Right Now. Please Try Again.';
        }
        _safeNotify();
      },
    );
    _activeSettlement = settlement;

    settlement.markShowCalled(
      'mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(_adUnitId)} '
      'runId=$captureRunId tx=$transactionId',
    );

    if (ad is GoogleRewardedAdHandle) {
      ad.setDiagContext(
        transactionId: transactionId,
        runId: captureRunId,
        prefix: '[ReviveDiag]',
      );
    }

    try {
      await ad.show(
        onShowed: settlement.handleAdShowed,
        onUserEarnedReward: settlement.handleUserEarnedReward,
        onDismissed: settlement.handleAdDismissed,
        onFailedToShow: settlement.handleAdFailedToShow,
      );
    } catch (e) {
      settlement.handleAdFailedToShow(message: e.toString());
    }

    final RewardSettlementResult result = await settlement.future;
    _diag(
      'settlement_completed runId=$captureRunId tx=$transactionId '
      'state=${_transactionState.name} earned=${result.earned} '
      'failedToShow=${result.failedToShow} timedOut=${result.timedOut} '
      'adShowed=${result.adShowed} '
      'watchDurationMs=${settlement.watchDurationMs ?? "n/a"}',
    );

    // Defer ad disposal when neither reward nor show-failure occurred (covers
    // both grace-window expiry and showSafetyTimeout) so Android's
    // AdInstanceManager stays registered for a late onUserEarnedReward callback.
    // Always release the full-screen lock in finally BEFORE running revive.
    try {
      if (result.earned || result.failedToShow || _disposed) {
        ad.dispose();
      } else {
        _deferDisposeForLateReward(ad);
      }
    } catch (e, st) {
      _diag(
        'adDisposeError runId=$captureRunId tx=$transactionId error=$e\n$st',
      );
    } finally {
      _showing = false;
      _coordinator.releaseFullScreenAd();
      _diag(
        'fullscreen_lock_released runId=$captureRunId tx=$transactionId '
        'state=${_transactionState.name} earned=${result.earned} '
        'failedToShow=${result.failedToShow} timedOut=${result.timedOut} '
        'adShowed=${result.adShowed}',
      );
    }

    late final LifeReviveOutcome outcome;
    if (result.earned) {
      final bool applied = await _applyReviveOnce(
        captureRunId: captureRunId,
        transactionId: transactionId,
        effectiveRevive: effectiveRevive,
        source: 'settled',
      );
      if (applied) {
        outcome = const LifeReviveOutcome(
          revived: true,
          message: 'Full Life Restored!',
        );
      } else {
        final String reason = _lastDebugReason ?? 'apply_rejected';
        const String baseMsg = 'Could Not Revive Right Now. Please Try Again.';
        if (captureRunId == _currentRunId) {
          _statusMessage = baseMsg;
        }
        outcome = LifeReviveOutcome(
          revived: false,
          message: _formatUserFailureMessage(baseMsg, reason),
        );
      }
    } else if (result.failedToShow) {
      _setTransactionState(ReviveTransactionState.failed, 'failed_to_show');
      final String reason =
          'failed_to_show_${result.errorCode ?? "na"}_${result.errorMessage ?? "unknown"}';
      _recordDebugReason(reason);
      const String baseMsg = 'Ad Could Not Be Shown. Please Try Again.';
      _statusMessage = baseMsg;
      outcome = LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(baseMsg, reason),
      );
    } else if (result.timedOut) {
      _setTransactionState(
        ReviveTransactionState.failed,
        'show_safety_timeout',
      );
      _recordDebugReason('show_safety_timeout');
      const String baseMsg = 'Ad Timed Out. Please Try Again.';
      _statusMessage = baseMsg;
      outcome = LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(baseMsg, 'show_safety_timeout'),
      );
    } else {
      _setTransactionState(
        ReviveTransactionState.failed,
        'dismissed_without_reward',
      );
      _recordDebugReason('dismissed_without_reward');
      const String baseMsg = 'Watch Full Ad To Revive.';
      _statusMessage = baseMsg;
      outcome = LifeReviveOutcome(
        revived: false,
        message: _formatUserFailureMessage(baseMsg, 'dismissed_without_reward'),
      );
    }

    if (identical(_activeSettlement, settlement)) {
      _activeSettlement = null;
    }
    settlement.dispose();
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
    _activeSettlement?.dispose();
    _activeSettlement = null;
    _ad?.dispose();
    _ad = null;
    _adLoadedAt = null;
    super.dispose();
  }
}