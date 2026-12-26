import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Standard lifecycle events emitted during rewarded ad presentation and settlement.
enum RewardedAdEvent {
  showCalled,
  onAdShowed,
  onUserEarnedReward,
  onAdDismissed,
  onRewardGranted,
  onRewardPersisted,
  onAdFailedToShow,
  graceWindowExpired,
  lateRewardAfterSettle,
  showSafetyTimeout,
}

/// Minimal abstraction over [RewardedAd] so unit tests can simulate exact
/// Android callback ordering without platform channels.
abstract interface class RewardedAdHandle {
  Future<void> show({
    required void Function() onShowed,
    required void Function({String? rewardType, num? rewardAmount})
        onUserEarnedReward,
    required void Function() onDismissed,
    required void Function({int? code, String? message}) onFailedToShow,
  });

  void dispose();
}

/// Production [RewardedAdHandle] wrapping Google Mobile Ads' [RewardedAd].
class GoogleRewardedAdHandle implements RewardedAdHandle {
  GoogleRewardedAdHandle(this._ad);

  final RewardedAd _ad;
  bool _disposed = false;
  int? _diagTxId;
  int? _diagRunId;
  String _diagPrefix = '[AdRewardDiag]';

  void setDiagContext({
    required int transactionId,
    required int runId,
    String prefix = '[ReviveDiag]',
  }) {
    _diagTxId = transactionId;
    _diagRunId = runId;
    _diagPrefix = prefix;
  }

  String _formatResponseInfo(ResponseInfo? info) {
    if (info == null) return 'responseInfo=null';
    final AdapterResponseInfo? loaded = info.loadedAdapterResponseInfo;
    return 'responseId=${info.responseId ?? "null"} '
        'mediation=${info.mediationAdapterClassName ?? "null"} '
        'adapter=${loaded?.adapterClassName ?? "null"} '
        'adSource=${loaded?.adSourceName ?? "null"}';
  }

  @override
  Future<void> show({
    required void Function() onShowed,
    required void Function({String? rewardType, num? rewardAmount})
        onUserEarnedReward,
    required void Function() onDismissed,
    required void Function({int? code, String? message}) onFailedToShow,
  }) async {
    if (_disposed) {
      debugPrint(
        '$_diagPrefix admob_show_skipped_disposed '
        'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
      );
      onFailedToShow(message: 'ad_disposed');
      return;
    }

    debugPrint(
      '$_diagPrefix admob_show_invoked '
      'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"} '
      'adUnitId=${AdConfig.maskAdUnitId(_ad.adUnitId)} '
      '${_formatResponseInfo(_ad.responseInfo)}',
    );

    _ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (RewardedAd _) {
        debugPrint(
          '$_diagPrefix admob_onAdShowedFullScreenContent '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
        );
        onShowed();
      },
      onAdImpression: (RewardedAd _) {
        debugPrint(
          '$_diagPrefix admob_onAdImpression '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
        );
      },
      onAdClicked: (RewardedAd _) {
        debugPrint(
          '$_diagPrefix admob_onAdClicked '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
        );
      },
      onAdDismissedFullScreenContent: (RewardedAd _) {
        debugPrint(
          '$_diagPrefix admob_onAdDismissedFullScreenContent '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
        );
        onDismissed();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd _, AdError error) {
        debugPrint(
          '$_diagPrefix admob_onAdFailedToShowFullScreenContent '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"} '
          'code=${error.code} domain=${error.domain} message=${error.message}',
        );
        onFailedToShow(code: error.code, message: error.message);
      },
    );

    await _ad.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        debugPrint('$_diagPrefix ADMOB_REWARD_CALLBACK_ENTERED');
        debugPrint('$_diagPrefix rewardAmount=${reward.amount}');
        debugPrint('$_diagPrefix rewardType=${reward.type}');
        debugPrint(
          '$_diagPrefix adUnitId=${AdConfig.maskAdUnitId(ad.adUnitId)} '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"} '
          'sameInstance=${identical(ad, _ad)}',
        );
        debugPrint(
          '$_diagPrefix admob_reward_callback_received '
          'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"} '
          'rewardAmount=${reward.amount} rewardType=${reward.type}',
        );

        try {
          onUserEarnedReward(
            rewardType: reward.type,
            rewardAmount: reward.amount,
          );
        } catch (error, stackTrace) {
          debugPrint('$_diagPrefix REWARD_CALLBACK_EXCEPTION: $error');
          debugPrint('$stackTrace');
          rethrow;
        }
      },
    );

    debugPrint(
      '$_diagPrefix admob_show_future_completed '
      'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
    );
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    debugPrint(
      '$_diagPrefix admob_ad_disposed '
      'tx=${_diagTxId ?? "n/a"} runId=${_diagRunId ?? "n/a"}',
    );
    _ad.dispose();
  }
}

class RewardSettlementResult {
  const RewardSettlementResult({
    required this.earned,
    required this.failedToShow,
    this.timedOut = false,
    this.adShowed = false,
    this.rewardType,
    this.rewardAmount,
    this.errorCode,
    this.errorMessage,
    this.error,
  });

  final bool earned;
  final bool failedToShow;
  final bool timedOut;
  final bool adShowed;
  final String? rewardType;
  final num? rewardAmount;
  final int? errorCode;
  final String? errorMessage;
  final Object? error;
}

/// Centralized, race-safe reward settlement helper for all RewardedAd placements.
///
/// Guarantees:
/// 1. Rewards are granted AT MOST ONCE per ad instance (idempotent guard).
/// 2. Supports [deferGrantUntilDismissed] so critical transitions (like revive)
///    never execute while the full-screen ad Activity is still open.
/// 3. If `onAdDismissedFullScreenContent` arrives before `onUserEarnedReward`,
///    waits [graceWindow] (default 3500ms) for a late callback before settling.
/// 4. If `onUserEarnedReward` arrives even AFTER [_settled] (past grace window
///    or after `dispose()` when the ad handle is kept alive), invokes
///    [onLateRewardEarned] once so valid rewards are never permanently lost.
/// 5. Enforces [showSafetyTimeout] starting at `markShowCalled()` (and restarted
///    at `onAdShowed`) so `_fullScreenAdShowing` cannot stay locked forever if
///    AdMob drops `onAdShowed`, dismiss, or fail callbacks.
/// 6. Tracks [hasAdShowed] and completes [future] cleanly if `dispose()` runs
///    before settlement completes.
/// 7. Logs every lifecycle event with millisecond timestamps since `show()`.
class RewardedAdSettlement {
  RewardedAdSettlement({
    required this.placementTag,
    required this.onGrantReward,
    this.logPrefix,
    this.deferGrantUntilDismissed = false,
    this.graceWindow = AdConfig.rewardSettlementGraceWindow,
    this.showSafetyTimeout = AdConfig.showSafetyTimeout,
    this.onEvent,
    this.onBeforeSettle,
    this.onLateRewardEarned,
  });

  final String placementTag;
  final String? logPrefix;
  final FutureOr<void> Function() onGrantReward;
  final bool deferGrantUntilDismissed;
  final Duration graceWindow;
  final Duration showSafetyTimeout;
  final void Function(RewardedAdEvent event, [String? detail])? onEvent;
  final void Function(RewardSettlementResult result)? onBeforeSettle;
  final FutureOr<void> Function(String? rewardType, num? rewardAmount)?
      onLateRewardEarned;

  final Completer<RewardSettlementResult> _completer =
      Completer<RewardSettlementResult>();
  final Stopwatch _stopwatch = Stopwatch();

  Timer? _graceTimer;
  Timer? _safetyTimer;
  Future<void>? _grantFuture;
  bool _adShowed = false;
  bool _rewardEarned = false;
  bool _rewardGranted = false;
  bool _rewardPersisted = false;
  bool _lateRewardDispatched = false;
  bool _dismissed = false;
  bool _failedToShow = false;
  bool _timedOut = false;
  bool _settling = false;
  bool _resultFinalized = false;
  bool _settled = false;
  String? _rewardType;
  num? _rewardAmount;
  int? _errorCode;
  String? _errorMessage;
  Object? _grantError;
  int? _showedAtMs;
  int? _dismissedAtMs;

  bool get hasAdShowed => _adShowed;
  bool get isDismissed => _dismissed;
  bool get isTimedOut => _timedOut;
  bool get rewardEarned => _rewardEarned;
  bool get rewardGranted => _rewardGranted;
  bool get rewardPersisted => _rewardPersisted;
  bool get isSettled => _settled;
  int get elapsedMs => _stopwatch.elapsedMilliseconds;
  int? get watchDurationMs {
    final int? showed = _showedAtMs;
    final int? dismissed = _dismissedAtMs;
    if (showed == null || dismissed == null || dismissed < showed) return null;
    return dismissed - showed;
  }

  Future<RewardSettlementResult> get future => _completer.future;

  String get _tag => logPrefix ?? '[AdReward:$placementTag]';

  void _emit(RewardedAdEvent event, [String? detail]) {
    final String suffix =
        detail == null || detail.isEmpty ? '' : ' ($detail)';
    debugPrint('$_tag +${_stopwatch.elapsedMilliseconds}ms ${event.name}$suffix');
    onEvent?.call(event, detail);
  }

  void _startSafetyTimer() {
    _safetyTimer?.cancel();
    _safetyTimer = null;
    if (showSafetyTimeout > Duration.zero && !_settled && !_dismissed) {
      _safetyTimer = Timer(showSafetyTimeout, () {
        _safetyTimer = null;
        if (!_settled && !_dismissed && !_failedToShow) {
          _timedOut = true;
          _emit(
            RewardedAdEvent.showSafetyTimeout,
            'timeout=${showSafetyTimeout.inSeconds}s, adShowed=$_adShowed',
          );
          unawaited(_settleNow());
        }
      });
    }
  }

  void markShowCalled([String? detail]) {
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
    }
    _emit(RewardedAdEvent.showCalled, detail);
    // Start the safety timeout immediately so even if AdMob drops
    // onAdShowedFullScreenContent, onAdDismissed, and onAdFailedToShow,
    // the full-screen ad lock cannot stay stuck forever.
    _startSafetyTimer();
  }

  void handleAdShowed() {
    if (_settled) return;
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
    }
    _adShowed = true;
    _showedAtMs ??= _stopwatch.elapsedMilliseconds;
    _emit(RewardedAdEvent.onAdShowed);
    // Restart the safety timer once the ad actually renders on screen so a
    // slow load/present phase does not shorten the video watch window.
    _startSafetyTimer();
  }

  void handleUserEarnedReward({String? rewardType, num? rewardAmount}) {
    if (_rewardEarned) {
      debugPrint(
        '$_tag +${_stopwatch.elapsedMilliseconds}ms duplicate onUserEarnedReward ignored',
      );
      return;
    }
    _rewardEarned = true;
    _rewardType = rewardType;
    _rewardAmount = rewardAmount;
    _graceTimer?.cancel();
    _graceTimer = null;

    final String rewardDetail =
        'type=${rewardType ?? "unknown"}, amount=${rewardAmount ?? "null"}';
    debugPrint('$_tag +${_stopwatch.elapsedMilliseconds}ms reward_recorded ($rewardDetail)');
    _emit(RewardedAdEvent.onUserEarnedReward, rewardDetail);

    // If settlement has already finalized (or passed its final grant check),
    // route to the late-reward recovery hook so valid rewards are never dropped.
    // Note: intentionally allowed even after dispose() so deferred ad handles
    // kept alive for late callbacks can still deliver the reward once.
    if (_settled || _resultFinalized) {
      if (!_lateRewardDispatched && onLateRewardEarned != null) {
        _lateRewardDispatched = true;
        _emit(RewardedAdEvent.lateRewardAfterSettle, rewardDetail);
        unawaited(
          Future<void>.sync(() async {
            try {
              await onLateRewardEarned!(rewardType, rewardAmount);
            } catch (e, st) {
              debugPrint(
                '$_tag +${_stopwatch.elapsedMilliseconds}ms late reward error: $e\n$st',
              );
            }
          }),
        );
      }
      return;
    }

    if (!deferGrantUntilDismissed) {
      _startGrantOnce();
    }

    if (_dismissed || _settling) {
      unawaited(_settleNow());
    }
  }

  void handleAdDismissed() {
    if (_dismissed || _settled) return;
    _dismissed = true;
    _dismissedAtMs = _stopwatch.elapsedMilliseconds;
    _safetyTimer?.cancel();
    _safetyTimer = null;
    final int? watchedMs = watchDurationMs;
    _emit(
      RewardedAdEvent.onAdDismissed,
      watchedMs == null ? null : 'watchDurationMs=$watchedMs',
    );

    if (_rewardEarned) {
      unawaited(_settleNow());
      return;
    }

    if (graceWindow <= Duration.zero) {
      _emit(RewardedAdEvent.graceWindowExpired, 'grace=0ms');
      unawaited(_settleNow());
      return;
    }

    _graceTimer?.cancel();
    _graceTimer = Timer(graceWindow, () {
      _graceTimer = null;
      if (!_settled && !_rewardEarned) {
        _emit(
          RewardedAdEvent.graceWindowExpired,
          'grace=${graceWindow.inMilliseconds}ms',
        );
        unawaited(_settleNow());
      }
    });
  }

  void handleAdFailedToShow({int? code, String? message}) {
    if (_settled || _settling) return;
    _failedToShow = true;
    _errorCode = code;
    _errorMessage = message;
    _graceTimer?.cancel();
    _graceTimer = null;
    _safetyTimer?.cancel();
    _safetyTimer = null;
    _emit(
      RewardedAdEvent.onAdFailedToShow,
      'code=${code ?? "n/a"}, message=${message ?? "unknown"}',
    );
    unawaited(_settleNow());
  }

  void _startGrantOnce() {
    if (_rewardGranted || _grantFuture != null) return;
    _rewardGranted = true;
    _emit(RewardedAdEvent.onRewardGranted);
    _grantFuture = Future<void>.sync(() async {
      try {
        await onGrantReward();
        _rewardPersisted = true;
        debugPrint('$_tag +${_stopwatch.elapsedMilliseconds}ms reward_persisted');
        _emit(RewardedAdEvent.onRewardPersisted);
      } catch (e, st) {
        _grantError = e;
        _rewardPersisted = false;
        debugPrint(
          '$_tag +${_stopwatch.elapsedMilliseconds}ms reward grant error: $e\n$st',
        );
      }
    });
  }

  Future<void> _settleNow() async {
    if (_settled || _settling) return;
    _settling = true;
    debugPrint(
      '$_tag +${_stopwatch.elapsedMilliseconds}ms settlement_started '
      '(rewardEarned=$_rewardEarned, dismissed=$_dismissed, '
      'failedToShow=$_failedToShow, timedOut=$_timedOut, '
      'watchDurationMs=${watchDurationMs ?? "n/a"})',
    );
    _graceTimer?.cancel();
    _graceTimer = null;
    _safetyTimer?.cancel();
    _safetyTimer = null;

    if (_rewardEarned && _grantFuture == null) {
      _startGrantOnce();
    }

    if (_grantFuture != null) {
      await _grantFuture;
    }

    // Re-check in case onUserEarnedReward arrived while awaiting _grantFuture.
    if (_rewardEarned && _grantFuture == null) {
      _startGrantOnce();
      if (_grantFuture != null) {
        await _grantFuture;
      }
    }

    if (_settled) return;
    _resultFinalized = true;
    _settled = true;

    final RewardSettlementResult result = RewardSettlementResult(
      earned: _rewardEarned && _rewardPersisted && _grantError == null,
      failedToShow: _failedToShow && !_rewardEarned,
      timedOut: _timedOut && !_rewardEarned,
      adShowed: _adShowed,
      rewardType: _rewardType,
      rewardAmount: _rewardAmount,
      errorCode: _errorCode,
      errorMessage: _errorMessage,
      error: _grantError,
    );

    onBeforeSettle?.call(result);

    if (!_completer.isCompleted) {
      _completer.complete(result);
    }
  }

  void dispose() {
    _graceTimer?.cancel();
    _graceTimer = null;
    _safetyTimer?.cancel();
    _safetyTimer = null;
    _stopwatch.stop();
    if (!_settled) {
      _resultFinalized = true;
      _settled = true;
      final RewardSettlementResult result = RewardSettlementResult(
        earned: _rewardEarned && _rewardPersisted && _grantError == null,
        failedToShow: _failedToShow && !_rewardEarned,
        timedOut: _timedOut && !_rewardEarned,
        adShowed: _adShowed,
        rewardType: _rewardType,
        rewardAmount: _rewardAmount,
        errorCode: _errorCode,
        errorMessage: _errorMessage,
        error: _grantError,
      );
      if (!_completer.isCompleted) {
        _completer.complete(result);
      }
    }
  }
}