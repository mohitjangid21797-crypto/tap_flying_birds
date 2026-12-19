import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'game_config.dart';
import 'progress_storage.dart';
import 'sfx.dart';

class SplashBootPayload {
  const SplashBootPayload({
    required this.sfx,
    required this.progressStorage,
    required this.snapshot,
  });

  final SoundController sfx;
  final ProgressStorageService progressStorage;
  final PlayerProgressSnapshot snapshot;
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onComplete,
    this.soundController,
    this.progressStorage,
    this.minDisplaySeconds = 1.45,
  });

  final void Function(SplashBootPayload payload) onComplete;
  final SoundController? soundController;
  final ProgressStorageService? progressStorage;
  final double minDisplaySeconds;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late final SoundController _sfx =
      widget.soundController ?? SoundController();
  late final ProgressStorageService _storage =
      widget.progressStorage ?? ProgressStorageService(_sfx);

  Duration? _lastTick;
  double _elapsed = 0.0;
  double _displayProgress = 0.0;
  double _targetProgress = 0.14;
  String _statusLabel = 'Initializing Engine...';

  bool _bootStarted = false;
  bool _initDone = false;
  bool _exiting = false;
  double _exitProgress = 0.0;
  bool _completed = false;
  bool _startupSoundTriggered = false;
  double _qualityScale = 1.0;
  SplashBootPayload? _payload;

  @override
  void initState() {
    super.initState();
    try {
      final String? savedQuality = _sfx.loadGraphicsQuality();
      if (savedQuality == GraphicsQuality.low.name) {
        _qualityScale = GraphicsQuality.low.particleScale;
      } else if (savedQuality == GraphicsQuality.medium.name) {
        _qualityScale = GraphicsQuality.medium.particleScale;
      }
    } catch (_) {
      _qualityScale = 1.0;
    }
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bootStarted) {
      _bootStarted = true;
      _runInitialization();
    }
  }

  Future<void> _runInitialization() async {
    PlayerProgressSnapshot snapshot;
    try {
      snapshot = _storage.load();
    } catch (_) {
      snapshot = PlayerProgressSnapshot.defaults();
    }

    _sfx.muted = snapshot.muted;
    _sfx.sfxEnabled = snapshot.sfxEnabled;
    _sfx.bgmEnabled = snapshot.bgmEnabled;
    _qualityScale = GraphicsQuality.values
        .firstWhere(
          (GraphicsQuality q) => q.name == snapshot.graphicsQuality,
          orElse: () => GraphicsQuality.high,
        )
        .particleScale;
    _targetProgress = 0.44;
    _statusLabel = 'Loading Audio & 3D Assets...';
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    setState(() {});

    try {
      await _sfx.init().timeout(const Duration(milliseconds: 900));
    } catch (_) {
      // Proceed smoothly on unsupported hosts or headless tests.
    }

    if (!mounted) return;
    try {
      await precacheImage(
        const AssetImage('assets/images/app_logo.png'),
        context,
      ).timeout(const Duration(milliseconds: 800));
    } catch (_) {
      // Fallback icon handles missing/slow asset gracefully.
    }

    if (!mounted) return;
    if (!_startupSoundTriggered) {
      _startupSoundTriggered = true;
      _sfx.playStartupOnce();
    }

    setState(() {
      _targetProgress = 0.82;
      _statusLabel = (snapshot.bestScore > 0 || snapshot.highestLevel > 1)
          ? 'Restoring LV ${snapshot.highestLevel} Progress...'
          : 'Preparing Flight Deck...';
    });

    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;

    _payload = SplashBootPayload(
      sfx: _sfx,
      progressStorage: _storage,
      snapshot: snapshot,
    );
    _initDone = true;
    setState(() {
      _targetProgress = 1.0;
      _statusLabel = 'Ready For Takeoff';
    });
  }

  void _onTick(Duration elapsed) {
    final Duration? prev = _lastTick;
    _lastTick = elapsed;
    final double dt = prev == null
        ? 0.016
        : ((elapsed - prev).inMicroseconds / 1000000.0).clamp(0.0, 0.05);

    _elapsed += dt;

    if (!_startupSoundTriggered && _elapsed >= 0.16 && _initDone) {
      _startupSoundTriggered = true;
      _sfx.playStartupOnce();
    }

    if (_displayProgress < _targetProgress) {
      final double step =
          math.max(0.45 * dt, (_targetProgress - _displayProgress) * math.min(1.0, dt * 8.5));
      _displayProgress = math.min(_targetProgress, _displayProgress + step);
    }

    if (!_exiting &&
        _initDone &&
        _payload != null &&
        _displayProgress >= 0.992 &&
        _elapsed >= widget.minDisplaySeconds) {
      _displayProgress = 1.0;
      _exiting = true;
    }

    if (_exiting && !_completed) {
      _exitProgress = math.min(1.0, _exitProgress + dt / 0.34);
      if (_exitProgress >= 1.0) {
        _completed = true;
        _ticker.stop();
        final SplashBootPayload? donePayload = _payload;
        if (donePayload != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            widget.onComplete(donePayload);
          });
        }
        return;
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final double reveal = reduceMotion
        ? 1.0
        : Curves.easeOutCubic.transform((_elapsed / 0.85).clamp(0.0, 1.0));
    final double floatY =
        reduceMotion ? 0.0 : math.sin(_elapsed * 2.2) * 6.5 * reveal;
    final double rotY = reduceMotion
        ? 0.0
        : (1.0 - reveal) * -0.52 + math.sin(_elapsed * 1.45) * 0.14 * reveal;
    final double rotX = reduceMotion
        ? 0.0
        : (1.0 - reveal) * 0.26 + math.cos(_elapsed * 1.7) * 0.08 * reveal;
    final double crestScale = reduceMotion ? 1.0 : 0.72 + 0.28 * reveal;
    final double exitCurve = Curves.easeOutCubic.transform(_exitProgress);
    final double screenOpacity = (1.0 - exitCurve).clamp(0.0, 1.0);
    final double screenScale = 1.0 + exitCurve * 0.05;
    final int percent = (_displayProgress * 100).round().clamp(0, 100);
    final double shadowScale = (0.92 - (floatY / 6.5) * 0.09).clamp(0.75, 1.05);
    final double shadowAlpha =
        ((0.36 - (floatY / 6.5) * 0.08) * reveal).clamp(0.12, 0.45);
    final double sheenProgress =
        reduceMotion ? -1.0 : ((_elapsed * 0.55) % 1.6) - 0.3;

    return Opacity(
      opacity: screenOpacity,
      child: Transform.scale(
        scale: screenScale,
        child: Scaffold(
          backgroundColor: const Color(0xFF0B2545),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final bool compact = constraints.maxWidth < 520;
              final double logoSize = compact ? 128 : 156;

              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _Splash3DScenePainter(
                      elapsed: _elapsed,
                      reduceMotion: reduceMotion,
                      qualityScale: _qualityScale,
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(height: 12),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: logoSize * 1.55,
                                    height: logoSize * 1.55,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          const Color(0xFF38BDF8)
                                              .withValues(alpha: 0.34),
                                          const Color(0xFF38BDF8)
                                              .withValues(alpha: 0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Opacity(
                                    opacity: (reveal * 1.25).clamp(0.0, 1.0),
                                    child: Transform.translate(
                                      offset: Offset(0, floatY),
                                      child: Transform.scale(
                                        scale: crestScale,
                                        child: Transform(
                                          alignment: Alignment.center,
                                          transform: Matrix4.identity()
                                            ..setEntry(3, 2, 0.0020)
                                            ..rotateY(rotY)
                                            ..rotateX(rotX),
                                          child: _Splash3DCrest(
                                            size: logoSize,
                                            sheenProgress: sheenProgress,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Transform.scale(
                                scale: shadowScale,
                                child: Container(
                                  width: logoSize * 0.84,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF061529)
                                            .withValues(alpha: shadowAlpha),
                                        blurRadius: 12,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Opacity(
                                opacity: reveal,
                                child: _SplashOutlinedTitle(
                                  text: 'Tap Flying Bird',
                                  fontSize: compact ? 30 : 42,
                                  strokeWidth: compact ? 6 : 7,
                                ),
                              ),
                            ],
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _statusLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFE0F2FE),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$percent%',
                                      style: const TextStyle(
                                        color: Color(0xFFFDE047),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  height: 10,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF061529)
                                        .withValues(alpha: 0.62),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.26),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor:
                                            _displayProgress.clamp(0.0, 1.0),
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Color(0xFF38BDF8),
                                                Color(0xFFBAE6FD),
                                                Color(0xFFFACC15),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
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
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Splash3DCrest extends StatelessWidget {
  const _Splash3DCrest({
    required this.size,
    required this.sheenProgress,
  });

  final double size;
  final double sheenProgress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFEF08A),
            Color(0xFFF59E0B),
            Color(0xFFB45309),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFBAE6FD).withValues(alpha: 0.85),
          width: 2.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66061529),
            blurRadius: 24,
            offset: Offset(0, 14),
          ),
          BoxShadow(
            color: Color(0x5538BDF8),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF1D6FA5),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.82),
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Image.asset(
                'assets/images/app_logo.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Icon(
                    Icons.flutter_dash,
                    color: Colors.white,
                    size: 56,
                  ),
                ),
              ),
            ),
            if (sheenProgress >= 0.0 && sheenProgress <= 1.0)
              Positioned.fill(
                child: IgnorePointer(
                  child: FractionallySizedBox(
                    alignment: Alignment(-1.6 + sheenProgress * 3.2, 0),
                    widthFactor: 0.48,
                    child: Transform(
                      transform: Matrix4.skewX(-0.32),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.42),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SplashOutlinedTitle extends StatelessWidget {
  const _SplashOutlinedTitle({
    required this.text,
    required this.fontSize,
    required this.strokeWidth,
  });

  final String text;
  final double fontSize;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            height: 1.05,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white,
            shadows: const [
              Shadow(
                color: Color(0x55061529),
                offset: Offset(0, 4),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            height: 1.05,
            color: GameColors.scoreRed,
          ),
        ),
      ],
    );
  }
}

class _Splash3DScenePainter extends CustomPainter {
  const _Splash3DScenePainter({
    required this.elapsed,
    required this.reduceMotion,
    this.qualityScale = 1.0,
  });

  final double elapsed;
  final bool reduceMotion;
  final double qualityScale;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final double w = size.width;
    final double h = size.height;
    final double cx = w * 0.5;
    final double cy = h * 0.41;

    // 1. Deep sapphire-to-daylight sky gradient matching game universe
    final Paint skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0B2545),
          Color(0xFF154C84),
          Color(0xFF2D8FD5),
          Color(0xFF7CD4FD),
        ],
        stops: [0.0, 0.38, 0.76, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Radial sunlit studio halo & subtle volumetric beams
    final double glowR = math.min(w, h) * 0.52;
    final Paint haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFBAE6FD).withValues(alpha: 0.42),
          const Color(0xFF38BDF8).withValues(alpha: 0.14),
          const Color(0xFF0B2545).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: glowR));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), haloPaint);

    if (!reduceMotion) {
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(elapsed * 0.08);
      final int rayCount = math.max(3, (8 * qualityScale).round());
      for (int i = 0; i < rayCount; i++) {
        canvas.rotate((math.pi * 2) / rayCount);
        final Path rayPath = Path()
          ..moveTo(0, 0)
          ..lineTo(glowR * 1.15, -24)
          ..lineTo(glowR * 1.15, 24)
          ..close();
        final Paint rayPaint = Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.075),
              Colors.white.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, -24, glowR * 1.15, 48));
        canvas.drawPath(rayPath, rayPaint);
      }
      canvas.restore();
    }

    // 3. Perspective 3D starfield gliding toward viewer
    final Paint starPaint = Paint();
    final int starCount = math.max(10, (32 * qualityScale).round());
    for (int i = 0; i < starCount; i++) {
      final double sx = ((i * 73) % 100) / 100.0 - 0.5;
      final double sy = ((i * 41) % 100) / 100.0 - 0.5;
      final double baseZ = 0.25 + ((i * 19) % 100) / 100.0;
      double depth =
          reduceMotion ? baseZ : ((baseZ - elapsed * 0.065) % 1.0 + 1.0) % 1.0;
      depth = math.max(0.08, depth);
      final double px = cx + (sx * w * 0.72) / depth;
      final double py = cy + (sy * h * 0.72) / depth;
      if (px < -10 || px > w + 10 || py < -10 || py > h + 10) continue;
      final double twinkle =
          0.45 + 0.55 * math.sin(elapsed * 2.4 + i * 0.85);
      final double r = math.max(0.8, (1.4 + (i % 3) * 0.7) * (1.25 - depth * 0.75));
      starPaint.color = const Color(0xFFE0F2FE)
          .withValues(alpha: ((1.0 - depth) * 0.65 * twinkle).clamp(0.08, 0.85));
      canvas.drawCircle(Offset(px, py), r, starPaint);
    }

    // 4. Layered drifting volumetric clouds
    const List<({double x, double yFrac, double scale, double speed, double alpha})>
        clouds = [
      (x: 0.14, yFrac: 0.22, scale: 1.05, speed: 0.012, alpha: 0.22),
      (x: 0.68, yFrac: 0.17, scale: 0.85, speed: 0.009, alpha: 0.18),
      (x: 0.38, yFrac: 0.76, scale: 1.25, speed: 0.016, alpha: 0.20),
      (x: 0.85, yFrac: 0.68, scale: 0.95, speed: 0.011, alpha: 0.16),
    ];
    for (final c in clouds) {
      final double xf =
          reduceMotion ? c.x : ((c.x + elapsed * c.speed) % 1.24) - 0.12;
      _drawSoftCloud(canvas, xf * w, c.yFrac * h, c.scale, c.alpha);
    }

    // 5. Perspective 3D orbiting diamond & sparkle particles
    final double ringScale = math.min(1.0, w / 420.0);
    final int orbitCount = math.max(5, (14 * qualityScale).round());
    for (int i = 0; i < orbitCount; i++) {
      final double speed = 0.65 + (i % 4) * 0.14;
      final double angle =
          (i / orbitCount) * math.pi * 2 + (reduceMotion ? 0.0 : elapsed * speed);
      final double rx = (112.0 + (i % 3) * 26.0) * ringScale;
      final double ry = (42.0 + (i % 3) * 10.0) * ringScale;
      final double tilt = -0.22 + (i % 2) * 0.44;
      final double ox = math.cos(angle) * rx;
      final double oz = math.sin(angle);
      final double oy = oz * ry + ox * math.sin(tilt) * 0.25;
      final double alpha = (0.28 + 0.58 * ((oz + 1.0) * 0.5)).clamp(0.15, 0.92);
      final double pScale = 0.70 + 0.45 * ((oz + 1.0) * 0.5);
      final double pSize = (3.2 + (i % 3) * 1.4) * pScale;
      final Color pColor = i % 3 == 0
          ? const Color(0xFF38BDF8)
          : (i % 3 == 1 ? const Color(0xFFFDE047) : Colors.white);
      final Paint pPaint = Paint()..color = pColor.withValues(alpha: alpha);

      if (i % 2 == 0) {
        final Path diamond = Path()
          ..moveTo(cx + ox, cy + oy - pSize)
          ..lineTo(cx + ox + pSize * 0.82, cy + oy)
          ..lineTo(cx + ox, cy + oy + pSize)
          ..lineTo(cx + ox - pSize * 0.82, cy + oy)
          ..close();
        canvas.drawPath(diamond, pPaint);
      } else {
        canvas.drawCircle(Offset(cx + ox, cy + oy), pSize * 0.55, pPaint);
      }
    }

    // 6. Subtle pastel emerald horizon silhouette
    final double hillBase = h * 0.90;
    final Path hillPath = Path()..moveTo(0, h);
    for (double x = 0; x <= w + 24; x += 24) {
      final double y = hillBase +
          math.sin(x * 0.008 + (reduceMotion ? 0.0 : elapsed * 0.35)) * 16.0;
      hillPath.lineTo(x, y);
    }
    hillPath
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      hillPath,
      Paint()..color = const Color(0xFF166534).withValues(alpha: 0.26),
    );
  }

  void _drawSoftCloud(
    Canvas canvas,
    double cx,
    double cy,
    double scale,
    double alpha,
  ) {
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(scale, scale);
    final Paint paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: alpha),
          const Color(0xFFBAE6FD).withValues(alpha: alpha),
        ],
      ).createShader(const Rect.fromLTWH(-60, -35, 130, 65));
    canvas.drawCircle(const Offset(-34, 6), 22, paint);
    canvas.drawCircle(const Offset(-8, -8), 30, paint);
    canvas.drawCircle(const Offset(24, -2), 25, paint);
    canvas.drawCircle(const Offset(46, 8), 18, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Splash3DScenePainter oldDelegate) => true;
}
