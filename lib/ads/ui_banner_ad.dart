import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import 'ad_config.dart';

/// Placement edge for [UiBannerAd].
enum BannerAdPosition { top, bottom }

/// Minimal abstraction over [BannerAd] so unit/widget tests can simulate load,
/// failure, sizing, and disposal without platform channels.
abstract interface class BannerAdHandle {
  double get width;
  double get height;
  Widget buildView();
  void dispose();
}

typedef BannerAdLoadFn = Future<BannerAdHandle?> Function({
  required String adUnitId,
  required int maxWidth,
  required void Function(int? code, String? message) onFailedToLoad,
});

class _GoogleBannerAdHandle implements BannerAdHandle {
  _GoogleBannerAdHandle(this._ad, this._size);

  final BannerAd _ad;
  final AdSize _size;
  bool _disposed = false;

  @override
  double get width => _size.width.toDouble();

  @override
  double get height => _size.height.toDouble();

  @override
  Widget buildView() => AdWidget(ad: _ad);

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _ad.dispose();
  }
}

/// AdMob policy-compliant Anchored Adaptive Banner for non-gameplay UI screens.
///
/// Compliance & stability guarantees:
/// - Only requests/renders when `adsManager.canRequestAds == true`, on Android
///   (or with an injected [adLoader] in tests), when [enabled] is `true`, and
///   never while a full-screen ad is showing.
/// - Disposes and unmounts the `AdWidget` whenever hidden (never renders an
///   invisible/offstage ad that could trigger invalid impressions or
///   `AdWidget is already in the Widget tree` crashes).
/// - Wrapped in `SafeArea(top: false)` with a neutral container background,
///   hairline top divider, and vertical padding so it never touches buttons,
///   scrollable items, or Android gesture bars.
/// - Uses exponential backoff retry (`5s, 10s, 20s, 40s, capped at 60s`) on
///   load failure and throttles reloads via [minReloadCooldown].
class UiBannerAd extends StatefulWidget {
  const UiBannerAd({
    super.key,
    required this.adsManager,
    this.enabled = true,
    this.placementTag = 'UiBanner',
    this.position = BannerAdPosition.bottom,
    this.preferCompactHeight = false,
    this.onVisibilityChanged,
    this.minReloadCooldown = AdConfig.minBannerReloadCooldown,
    this.retryBackoffSchedule = defaultRetryBackoffSchedule,
    this.backgroundColor = const Color(0xFFF1F5F9),
    this.borderColor = const Color(0x260F2744),
    this.adLoader,
    this.now,
  });

  static const List<Duration> defaultRetryBackoffSchedule = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 40),
    Duration(seconds: 60),
  ];

  final AdsCoordinator adsManager;
  final bool enabled;
  final String placementTag;
  final BannerAdPosition position;

  /// When true, requests the compact 50dp `AdSize.banner` height so a top
  /// banner on gameplay screens preserves vertical flying space.
  final bool preferCompactHeight;

  /// Notifies the parent when the banner transitions between visible and hidden
  /// (useful for removing redundant top SafeArea padding under a top banner).
  final ValueChanged<bool>? onVisibilityChanged;
  final Duration minReloadCooldown;
  final List<Duration> retryBackoffSchedule;
  final Color backgroundColor;
  final Color borderColor;
  final BannerAdLoadFn? adLoader;
  final DateTime Function()? now;

  @override
  State<UiBannerAd> createState() => _UiBannerAdState();
}

class _UiBannerAdState extends State<UiBannerAd> {
  BannerAdHandle? _bannerAd;
  Timer? _retryTimer;
  Timer? _cooldownTimer;
  DateTime? _lastLoadAttemptAt;
  int _retryAttempt = 0;
  int _loadedWidth = 0;
  int _currentWidth = 0;
  int _loadGeneration = 0;
  bool _loading = false;
  bool _disposed = false;
  bool _reportedVisible = false;

  void _reportVisibility(bool visible) {
    if (_reportedVisible == visible) return;
    _reportedVisible = visible;
    final ValueChanged<bool>? callback = widget.onVisibilityChanged;
    if (callback == null || _disposed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && mounted && _reportedVisible == visible) {
        callback(visible);
      }
    });
  }

  DateTime _now() => (widget.now ?? DateTime.now)();

  Listenable? get _adsListenable =>
      widget.adsManager is Listenable ? widget.adsManager as Listenable : null;

  bool get _canDisplayNow {
    final bool platformOk =
        widget.adLoader != null || AdConfig.isAndroidSupported;
    final bool idOk = widget.adLoader != null || AdConfig.hasBannerId;
    return platformOk &&
        idOk &&
        widget.enabled &&
        widget.adsManager.canRequestAds &&
        !widget.adsManager.isFullScreenAdShowing;
  }

  void _diag(String message) {
    debugPrint('[BannerDiag:${widget.placementTag}] $message');
  }

  @override
  void initState() {
    super.initState();
    _adsListenable?.addListener(_handleCoordinatorChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final int nextWidth = MediaQuery.sizeOf(context).width.truncate();
    if (nextWidth > 0 && nextWidth != _currentWidth) {
      final bool widthChanged = _currentWidth != 0 &&
          (_loadedWidth != 0 && (nextWidth - _loadedWidth).abs() >= 24);
      _currentWidth = nextWidth;
      if (widthChanged) {
        _disposeBannerOnly();
      }
      _scheduleSync();
    }
  }

  @override
  void didUpdateWidget(covariant UiBannerAd oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adsManager != widget.adsManager) {
      if (oldWidget.adsManager is Listenable) {
        (oldWidget.adsManager as Listenable)
            .removeListener(_handleCoordinatorChanged);
      }
      _adsListenable?.addListener(_handleCoordinatorChanged);
    }
    if (oldWidget.enabled != widget.enabled ||
        oldWidget.adsManager != widget.adsManager) {
      _syncAdState(rebuild: false);
    }
  }

  void _handleCoordinatorChanged() {
    if (_disposed || !mounted) return;
    _syncAdState();
  }

  void _scheduleSync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || !mounted) return;
      _syncAdState();
    });
  }

  void _cancelTimers() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  void _disposeBannerOnly() {
    _loadGeneration += 1;
    _loading = false;
    final BannerAdHandle? existing = _bannerAd;
    _bannerAd = null;
    _loadedWidth = 0;
    existing?.dispose();
  }

  void _syncAdState({bool rebuild = true}) {
    if (_disposed || !mounted) return;
    if (!_canDisplayNow) {
      final bool hadBanner = _bannerAd != null;
      _cancelTimers();
      _disposeBannerOnly();
      _reportVisibility(false);
      if (hadBanner && rebuild) {
        setState(() {});
      }
      return;
    }

    if (_bannerAd != null || _loading || _currentWidth <= 0) {
      return;
    }
    if (_retryTimer?.isActive ?? false) {
      return;
    }

    final DateTime? lastAttempt = _lastLoadAttemptAt;
    if (lastAttempt != null && widget.minReloadCooldown > Duration.zero) {
      final Duration elapsed = _now().difference(lastAttempt);
      if (elapsed < widget.minReloadCooldown) {
        final Duration remaining = widget.minReloadCooldown - elapsed;
        if (!(_cooldownTimer?.isActive ?? false)) {
          _diag('loadDeferred cooldown=${remaining.inMilliseconds}ms');
          _cooldownTimer = Timer(remaining, () {
            _cooldownTimer = null;
            _syncAdState();
          });
        }
        return;
      }
    }

    unawaited(_loadBanner(_currentWidth));
  }

  void _scheduleRetry() {
    if (_disposed || !mounted || !_canDisplayNow) return;
    if (_retryTimer?.isActive ?? false) return;
    if (widget.retryBackoffSchedule.isEmpty) return;

    final int idx = _retryAttempt < widget.retryBackoffSchedule.length
        ? _retryAttempt
        : widget.retryBackoffSchedule.length - 1;
    Duration delay = widget.retryBackoffSchedule[idx];
    if (delay > AdConfig.maxLoadRetryDelay) {
      delay = AdConfig.maxLoadRetryDelay;
    }
    _retryAttempt += 1;
    _diag('retryScheduled attempt=$_retryAttempt delay=${delay.inMilliseconds}ms');
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (_disposed || !mounted) return;
      _syncAdState();
    });
  }

  Future<void> _loadBanner(int width) async {
    if (_disposed || !mounted || !_canDisplayNow || width <= 0) return;

    _cancelTimers();
    _loading = true;
    _lastLoadAttemptAt = _now();
    final int gen = ++_loadGeneration;
    final String unitId = AdConfig.bannerAdUnitId;

    _diag(
      'loadStart mode=${AdConfig.buildModeLabel} '
      'unit=${AdConfig.maskAdUnitId(unitId)} width=${width}dp',
    );

    final BannerAdLoadFn? customLoader = widget.adLoader;
    if (customLoader != null) {
      try {
        final BannerAdHandle? handle = await customLoader(
          adUnitId: unitId,
          maxWidth: width,
          onFailedToLoad: (int? code, String? message) {
            _diag('onAdFailedToLoad code=${code ?? "n/a"} message=$message');
          },
        );
        if (_disposed || !mounted || gen != _loadGeneration || !_canDisplayNow) {
          handle?.dispose();
          if (gen == _loadGeneration) _loading = false;
          return;
        }
        _loading = false;
        if (handle == null) {
          _scheduleRetry();
          return;
        }
        _retryAttempt = 0;
        _loadedWidth = width;
        _bannerAd = handle;
        _diag('loadSucceeded customLoader width=${width}dp');
        _reportVisibility(true);
        setState(() {});
      } catch (e) {
        if (gen == _loadGeneration) {
          _loading = false;
          _diag('loadException error=$e');
          _scheduleRetry();
        }
      }
      return;
    }

    try {
      final AdSize size = widget.preferCompactHeight
          ? AdSize.banner
          : (await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width) ??
              AdSize.banner);
      if (_disposed || !mounted || gen != _loadGeneration || !_canDisplayNow) {
        if (gen == _loadGeneration) _loading = false;
        return;
      }

      late final BannerAd bannerAd;
      bannerAd = BannerAd(
        adUnitId: unitId,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad ad) {
            if (_disposed ||
                !mounted ||
                gen != _loadGeneration ||
                !_canDisplayNow) {
              ad.dispose();
              if (gen == _loadGeneration) _loading = false;
              return;
            }
            _loading = false;
            _retryAttempt = 0;
            _loadedWidth = width;
            _bannerAd = _GoogleBannerAdHandle(ad as BannerAd, size);
            _diag(
              'loadSucceeded mode=${AdConfig.buildModeLabel} '
              'unit=${AdConfig.maskAdUnitId(unitId)} '
              'size=${size.width}x${size.height}',
            );
            _reportVisibility(true);
            setState(() {});
          },
          onAdFailedToLoad: (Ad ad, LoadAdError error) {
            ad.dispose();
            if (gen != _loadGeneration) return;
            _loading = false;
            _bannerAd = null;
            _loadedWidth = 0;
            _reportVisibility(false);
            _diag(
              'onAdFailedToLoad code=${error.code} domain=${error.domain} '
              'message=${error.message}',
            );
            if (mounted && _canDisplayNow) {
              _scheduleRetry();
            }
          },
        ),
      );
      await bannerAd.load();
    } catch (e) {
      if (gen == _loadGeneration) {
        _loading = false;
        _diag('loadException error=$e');
        if (mounted && _canDisplayNow) {
          _scheduleRetry();
        }
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _adsListenable?.removeListener(_handleCoordinatorChanged);
    _cancelTimers();
    _disposeBannerOnly();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BannerAdHandle? ad = _bannerAd;
    if (!_canDisplayNow || ad == null) {
      return const SizedBox.shrink();
    }

    final bool isTop = widget.position == BannerAdPosition.top;

    // Clear visual separation from buttons and system bars to comply
    // with AdMob accidental-click and layout policies.
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        border: Border(
          top: isTop
              ? BorderSide.none
              : BorderSide(
                  color: widget.borderColor,
                  width: 1.0,
                ),
          bottom: isTop
              ? BorderSide(
                  color: widget.borderColor,
                  width: 1.0,
                )
              : BorderSide.none,
        ),
      ),
      child: SafeArea(
        top: isTop,
        bottom: !isTop,
        child: Padding(
          padding: EdgeInsets.only(
            top: isTop ? 2 : 6,
            bottom: isTop ? 6 : 2,
          ),
          child: Center(
            heightFactor: 1.0,
            child: SizedBox(
              width: ad.width,
              height: ad.height,
              child: ad.buildView(),
            ),
          ),
        ),
      ),
    );
  }
}
