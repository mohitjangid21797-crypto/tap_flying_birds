import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flappy_birds_game/ads/ad_config.dart';
import 'package:flappy_birds_game/ads/ui_banner_ad.dart';

class _FakeAdsCoordinator extends ChangeNotifier implements AdsCoordinator {
  bool _canRequestAds = false;
  bool _isFullScreenAdShowing = false;

  @override
  bool get canRequestAds => _canRequestAds;

  @override
  bool get isFullScreenAdShowing => _isFullScreenAdShowing;

  void setCanRequestAds(bool value) {
    if (_canRequestAds == value) return;
    _canRequestAds = value;
    notifyListeners();
  }

  void setFullScreenAdShowing(bool value) {
    if (_isFullScreenAdShowing == value) return;
    _isFullScreenAdShowing = value;
    notifyListeners();
  }

  @override
  bool tryAcquireFullScreenAd() {
    if (_isFullScreenAdShowing) return false;
    _isFullScreenAdShowing = true;
    notifyListeners();
    return true;
  }

  @override
  void releaseFullScreenAd() {
    if (!_isFullScreenAdShowing) return;
    _isFullScreenAdShowing = false;
    notifyListeners();
  }

  @override
  void markRewardedAdCompleted() {}

  @override
  bool wasRewardedRecentlyShown([Duration? window]) => false;
}

class _FakeBannerHandle implements BannerAdHandle {
  _FakeBannerHandle();

  @override
  final double width = 320;

  @override
  final double height = 50;

  bool disposed = false;

  @override
  Widget buildView() => const ColoredBox(
        color: Color(0xFFE2E8F0),
        child: Center(
          child: Text('FAKE_BANNER', key: ValueKey<String>('fake-banner')),
        ),
      );

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  test('AdConfig uses test banner ID in non-release and masks it safely', () {
    expect(AdConfig.bannerAdUnitId, AdConfig.testBannerAdUnitId);
    expect(AdConfig.hasBannerId, isTrue);
    expect(
      AdConfig.maskAdUnitId(AdConfig.testBannerAdUnitId),
      'TEST_BANNER(...89741)',
    );
    expect(
      AdConfig.maskAdUnitId('ca-app-pub-9835196661871352/2812566718'),
      'PROD(.../6718)',
    );
  });

  testWidgets('1. Banner does not load or render before UMP consent',
      (WidgetTester tester) async {
    final _FakeAdsCoordinator coordinator = _FakeAdsCoordinator();
    int loads = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: UiBannerAd(
            adsManager: coordinator,
            enabled: true,
            adLoader: ({
              required String adUnitId,
              required int maxWidth,
              required void Function(int? code, String? message) onFailedToLoad,
            }) async {
              loads += 1;
              return _FakeBannerHandle();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loads, 0);
    expect(find.byKey(const ValueKey<String>('fake-banner')), findsNothing);
  });

  testWidgets(
      '2. Banner renders when consented & enabled, hides and disposes during gameplay',
      (WidgetTester tester) async {
    final _FakeAdsCoordinator coordinator = _FakeAdsCoordinator()
      ..setCanRequestAds(true);
    final _FakeBannerHandle handle = _FakeBannerHandle();
    bool enabled = true;
    late StateSetter setHostState;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            setHostState = setState;
            return Scaffold(
              bottomNavigationBar: UiBannerAd(
                adsManager: coordinator,
                enabled: enabled,
                minReloadCooldown: Duration.zero,
                adLoader: ({
                  required String adUnitId,
                  required int maxWidth,
                  required void Function(int? code, String? message)
                      onFailedToLoad,
                }) async {
                  return handle;
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('fake-banner')), findsOneWidget);
    expect(handle.disposed, isFalse);

    // Simulate entering active gameplay (enabled = false).
    setHostState(() => enabled = false);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('fake-banner')), findsNothing);
    expect(handle.disposed, isTrue);
  });

  testWidgets('3. Banner hides and disposes while a full-screen ad is showing',
      (WidgetTester tester) async {
    final _FakeAdsCoordinator coordinator = _FakeAdsCoordinator()
      ..setCanRequestAds(true);
    final _FakeBannerHandle handle = _FakeBannerHandle();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: UiBannerAd(
            adsManager: coordinator,
            enabled: true,
            minReloadCooldown: Duration.zero,
            adLoader: ({
              required String adUnitId,
              required int maxWidth,
              required void Function(int? code, String? message) onFailedToLoad,
            }) async {
              return handle;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('fake-banner')), findsOneWidget);

    coordinator.setFullScreenAdShowing(true);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('fake-banner')), findsNothing);
    expect(handle.disposed, isTrue);
  });

  testWidgets('4. Load failure retries with backoff and cancels on dispose',
      (WidgetTester tester) async {
    final _FakeAdsCoordinator coordinator = _FakeAdsCoordinator()
      ..setCanRequestAds(true);
    int loads = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: UiBannerAd(
            adsManager: coordinator,
            enabled: true,
            minReloadCooldown: Duration.zero,
            retryBackoffSchedule: const <Duration>[
              Duration(seconds: 5),
              Duration(seconds: 10),
            ],
            adLoader: ({
              required String adUnitId,
              required int maxWidth,
              required void Function(int? code, String? message) onFailedToLoad,
            }) async {
              loads += 1;
              onFailedToLoad(3, 'no_fill');
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(loads, 1);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(loads, 2);

    // Unmount cancels pending 10s retry timer cleanly.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(seconds: 15));
    expect(loads, 2);
  });

  testWidgets(
      '5. Top banner uses SafeArea(bottom: false) and notifies onVisibilityChanged',
      (WidgetTester tester) async {
    final _FakeAdsCoordinator coordinator = _FakeAdsCoordinator()
      ..setCanRequestAds(true);
    final List<bool> visibilityEvents = <bool>[];
    bool enabled = true;
    late StateSetter setHostState;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            setHostState = setState;
            return Scaffold(
              body: Column(
                children: [
                  UiBannerAd(
                    adsManager: coordinator,
                    enabled: enabled,
                    position: BannerAdPosition.top,
                    preferCompactHeight: true,
                    minReloadCooldown: Duration.zero,
                    onVisibilityChanged: visibilityEvents.add,
                    adLoader: ({
                      required String adUnitId,
                      required int maxWidth,
                      required void Function(int? code, String? message)
                          onFailedToLoad,
                    }) async {
                      return _FakeBannerHandle();
                    },
                  ),
                  const Expanded(child: Text('GAME_AREA')),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('fake-banner')), findsOneWidget);
    expect(find.text('GAME_AREA'), findsOneWidget);
    final SafeArea safeArea = tester.widget<SafeArea>(find.byType(SafeArea));
    expect(safeArea.top, isTrue);
    expect(safeArea.bottom, isFalse);
    expect(visibilityEvents, <bool>[true]);

    setHostState(() => enabled = false);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('fake-banner')), findsNothing);
    expect(visibilityEvents, <bool>[true, false]);
  });
}
