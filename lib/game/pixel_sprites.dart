import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'game_config.dart';
import 'game_state.dart';
import 'starfield.dart';

class FlappyScenePainter extends CustomPainter {
  FlappyScenePainter({
    required this.elapsedTime,
    required this.worldScroll,
    required this.birdX,
    required this.birdY,
    required this.birdAngle,
    required this.wingPhase,
    required this.flapSquash,
    required this.hatBounce,
    required this.birdSkin,
    required this.pipes,
    required this.coins,
    this.diamonds = const <DiamondPickup>[],
    required this.clouds,
    required this.particles,
    required this.feedbacks,
    required this.flashAlpha,
    required this.shakeOffset,
    this.premiumSkin,
    GameMap? gameMap,
    this.bokehAlpha = 0.0,
    this.sessionDuration = 0.0,
    this.graphicsQuality = GraphicsQuality.high,
    this.invulnTimer = 0.0,
  }) : gameMap = gameMap ?? GameMap.skyPastel;

  final double elapsedTime;
  final double worldScroll;
  final double birdX;
  final double birdY;
  final double birdAngle;
  final double wingPhase;
  final double flapSquash;
  final double hatBounce;
  final BirdSkin birdSkin;
  final PremiumBirdSkin? premiumSkin;
  final List<PipePair> pipes;
  final List<CoinPickup> coins;
  final List<DiamondPickup> diamonds;
  final List<SkyCloud> clouds;
  final List<FlapParticle> particles;
  final List<FloatingFeedback> feedbacks;
  final double flashAlpha;
  final Offset shakeOffset;
  final GameMap gameMap;
  final double bokehAlpha;
  final double sessionDuration;
  final GraphicsQuality graphicsQuality;
  final double invulnTimer;

  static final Starfield _starfield = Starfield();

  double get _nightProgress {
    if (gameMap.id != 'skyPastel') return 0.0;
    final double raw = (sessionDuration / 60.0).clamp(0.0, 1.0);
    return raw * raw * (3.0 - 2.0 * raw);
  }

  static Color _lerpThreeStage(Color day, Color dusk, Color night, double t) {
    if (t <= 0.45) {
      return Color.lerp(day, dusk, (t / 0.45).clamp(0.0, 1.0)) ?? day;
    }
    return Color.lerp(dusk, night, ((t - 0.45) / 0.55).clamp(0.0, 1.0)) ??
        night;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (shakeOffset != Offset.zero) {
      canvas.translate(shakeOffset.dx, shakeOffset.dy);
    }

    final double groundTop = size.height - GamePhysics.groundHeight;
    final double nightProgress = _nightProgress;
    final double starIntensity = gameMap.id == 'skyPastel'
        ? (0.22 + 0.78 * nightProgress)
        : gameMap.baseStarIntensity;

    _drawMapSkyAndCelestials(canvas, size, groundTop, nightProgress);
    _starfield.paint(
      canvas,
      size,
      groundTop,
      elapsedTime,
      worldScroll,
      intensity: starIntensity,
    );
    if (gameMap.hasAurora) {
      _drawAuroraRibbons(canvas, size, groundTop);
    }
    if (gameMap.hasRainbow) {
      _drawRainbowArch(canvas, size, groundTop);
    }
    if (gameMap.hasRingedPlanet &&
        gameMap.celestialTheme != CelestialTheme.cosmicNebula) {
      _drawCompanionRingedPlanet(canvas, size, groundTop);
    }
    _drawClouds(canvas, nightProgress);
    _drawGroupSkyWatermark(canvas, size, groundTop);
    _drawSkyBokehAndSparkles(canvas, size, groundTop);
    _drawMapAtmosphere(canvas, size, groundTop);
    _drawPastelHills(canvas, size, groundTop, nightProgress);
    _drawPipes3D(canvas, groundTop);
    _drawCoins3D(canvas);
    _drawDiamonds3D(canvas);
    _drawGroundTiles(canvas, size, groundTop);
    _drawParticles(canvas);
    _drawBird3D(canvas);
    _drawFloatingFeedbacks(canvas);

    if (flashAlpha > 0.001) {
      final Paint flashPaint = Paint()
        ..color = Colors.white.withValues(alpha: flashAlpha.clamp(0.0, 0.8));
      canvas.drawRect(Offset.zero & size, flashPaint);
    }

    canvas.restore();
  }

  void _drawMapSkyAndCelestials(
    Canvas canvas,
    Size size,
    double groundTop,
    double nightProgress,
  ) {
    final Rect skyRect = Rect.fromLTWH(0, 0, size.width, groundTop);
    final List<Color> skyColors = gameMap.id == 'skyPastel'
        ? [
            _lerpThreeStage(
              const Color(0xFF56C8FA),
              const Color(0xFF304C9E),
              const Color(0xFF0D1137),
              nightProgress,
            ),
            _lerpThreeStage(
              const Color(0xFF86DAFC),
              const Color(0xFF4C4B9E),
              const Color(0xFF1E1B4B),
              nightProgress,
            ),
            _lerpThreeStage(
              const Color(0xFFBCEDFF),
              const Color(0xFF7A4FA3),
              const Color(0xFF331859),
              nightProgress,
            ),
            _lerpThreeStage(
              const Color(0xFFE5F8FF),
              const Color(0xFFB97FC9),
              const Color(0xFF4C1D6E),
              nightProgress,
            ),
          ]
        : gameMap.skyBaseColors;

    final Paint skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: skyColors,
        stops: const [0.0, 0.38, 0.72, 1.0],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyPaint);

    canvas.save();
    canvas.clipRect(skyRect);

    final Offset celestialPos = Offset(
      size.width * gameMap.celestialX,
      math.max(66.0, groundTop * gameMap.celestialY),
    );
    final double cScale = gameMap.celestialScale;

    void withCelestialTransform(void Function() drawFn) {
      canvas.save();
      canvas.translate(celestialPos.dx, celestialPos.dy);
      canvas.scale(cScale);
      drawFn();
      canvas.restore();
    }

    switch (gameMap.celestialTheme) {
      case CelestialTheme.dayNightCycle:
        if (gameMap.id == 'skyPastel') {
          final double sunAlpha =
              (1.0 - nightProgress / 0.52).clamp(0.0, 1.0);
          if (sunAlpha > 0.01) {
            _drawSunOrb(
              canvas,
              Offset(size.width * 0.14, 78.0 + (1.0 - sunAlpha) * 150.0),
              sunAlpha,
              GameColors.sunCore,
              GameColors.sunGlow,
            );
          }
          final double moonT =
              ((nightProgress - 0.34) / 0.44).clamp(0.0, 1.0);
          final double moonRise = moonT * moonT * (3.0 - 2.0 * moonT);
          if (moonRise > 0.01) {
            _drawCrescentMoon(
              canvas,
              Offset(size.width * 0.14, 78.0 + (1.0 - moonRise) * 140.0),
              moonRise,
            );
          }
        } else {
          withCelestialTransform(() {
            _drawSunOrb(
              canvas,
              Offset.zero,
              0.96,
              GameColors.sunCore,
              gameMap.swatchSecondary,
            );
          });
        }
      case CelestialTheme.goldenSunset:
        withCelestialTransform(() {
          _drawSunOrb(
            canvas,
            Offset.zero,
            0.96,
            const Color(0xFFFFF3B0),
            const Color(0xFFFB923C),
          );
        });
      case CelestialTheme.mintDaylight:
        withCelestialTransform(() {
          _drawSunOrb(
            canvas,
            Offset.zero,
            1.0,
            const Color(0xFFECFDF5),
            const Color(0xFF6EE7B7),
          );
        });
      case CelestialTheme.auroraNight:
        withCelestialTransform(() {
          _drawCrescentMoon(canvas, Offset.zero, 1.0);
        });
      case CelestialTheme.volcanicEclipse:
        withCelestialTransform(() {
          _drawVolcanicEclipse(canvas, Offset.zero);
        });
      case CelestialTheme.glacierSun:
        withCelestialTransform(() {
          _drawGlacierSun(canvas, Offset.zero);
        });
      case CelestialTheme.desertMirage:
        withCelestialTransform(() {
          _drawSunOrb(
            canvas,
            Offset.zero,
            0.95,
            const Color(0xFFFEF08A),
            const Color(0xFFF59E0B),
          );
        });
      case CelestialTheme.abyssGlow:
        _drawAbyssGlow(canvas, size, groundTop);
      case CelestialTheme.neonGridMoon:
        _drawNeonSynthMoon(canvas, celestialPos, size, groundTop);
      case CelestialTheme.cosmicNebula:
        _drawCosmicNebula(canvas, size, groundTop);
    }

    canvas.restore();
  }

  void _drawRainbowArch(Canvas canvas, Size size, double groundTop) {
    if (groundTop <= 120) return;
    final Offset center = Offset(size.width * 0.54, groundTop + 20);
    final double baseR = math.min(size.width * 0.56, groundTop * 0.92);
    const List<Color> bands = <Color>[
      Color(0x28F43F5E),
      Color(0x26FB923C),
      Color(0x26FACC15),
      Color(0x2434D399),
      Color(0x2638BDF8),
      Color(0x24A855F7),
    ];
    for (int i = 0; i < bands.length; i++) {
      final double r = baseR - i * 6.5;
      if (r <= 10) continue;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        math.pi * 1.08,
        math.pi * 0.84,
        false,
        Paint()
          ..color = bands[i]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5,
      );
    }
  }

  void _drawCompanionRingedPlanet(
    Canvas canvas,
    Size size,
    double groundTop,
  ) {
    final double px = size.width * (gameMap.celestialX > 0.5 ? 0.22 : 0.78);
    final double py = math.max(68.0, groundTop * 0.22);
    final double r = 15.0 * gameMap.celestialScale;
    final Offset center = Offset(px, py);

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: <Color>[
            Colors.white.withValues(alpha: 0.82),
            gameMap.swatchSecondary.withValues(alpha: 0.76),
            gameMap.hillFront.withValues(alpha: 0.76),
          ],
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(-0.34);
    canvas.drawOval(
      Rect.fromLTRB(-r * 1.75, -r * 0.34, r * 1.75, r * 0.34),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.restore();
  }

  void _drawSunOrb(
    Canvas canvas,
    Offset sunCenter,
    double alpha,
    Color coreColor,
    Color glowColor,
  ) {
    canvas.save();
    canvas.translate(sunCenter.dx, sunCenter.dy);
    canvas.rotate(elapsedTime * 0.14);
    final Paint rayPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.18 * alpha);
    final int rayCount =
        math.max(3, (8 * graphicsQuality.particleScale).round());
    for (int i = 0; i < rayCount; i++) {
      canvas.save();
      canvas.rotate(((math.pi * 2) / rayCount) * i);
      final Path ray = Path()
        ..moveTo(-10, 0)
        ..lineTo(-24, -145)
        ..lineTo(24, -145)
        ..lineTo(10, 0)
        ..close();
      canvas.drawPath(ray, rayPaint);
      canvas.restore();
    }
    canvas.restore();

    final double pulse = 1.0 + 0.06 * math.sin(elapsedTime * 2.2);
    canvas.drawCircle(
      sunCenter,
      48 * pulse,
      Paint()..color = glowColor.withValues(alpha: 0.30 * alpha),
    );
    canvas.drawCircle(
      sunCenter,
      28,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Colors.white.withValues(alpha: alpha),
            coreColor.withValues(alpha: alpha),
            glowColor.withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromCircle(center: sunCenter, radius: 28)),
    );
  }

  void _drawCrescentMoon(
    Canvas canvas,
    Offset moonCenter,
    double moonRise,
  ) {
    const double radius = 28.0;
    const Offset cutOffset = Offset(11.0, -6.0);
    const double cutRadius = 23.5;

    final double moonPulse = 1.0 + 0.05 * math.sin(elapsedTime * 1.8);
    final Rect glowRect =
        Rect.fromCircle(center: moonCenter, radius: 58.0 * moonPulse);
    canvas.drawCircle(
      moonCenter,
      58.0 * moonPulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFE0E7FF).withValues(alpha: 0.34 * moonRise),
            const Color(0xFFA78BFA).withValues(alpha: 0.14 * moonRise),
            const Color(0x00A78BFA),
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(glowRect),
    );

    canvas.drawCircle(
      moonCenter,
      radius - 0.5,
      Paint()
        ..color = const Color(0xFF312E81).withValues(alpha: 0.34 * moonRise),
    );

    final Path fullMoon = Path()
      ..addOval(Rect.fromCircle(center: moonCenter, radius: radius));
    final Path shadowCut = Path()
      ..addOval(
        Rect.fromCircle(center: moonCenter + cutOffset, radius: cutRadius),
      );
    final Path crescentPath =
        Path.combine(PathOperation.difference, fullMoon, shadowCut);

    canvas.drawPath(
      crescentPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.3),
          colors: [
            Colors.white.withValues(alpha: moonRise),
            const Color(0xFFEEF2FF).withValues(alpha: moonRise),
            const Color(0xFFC7D2FE).withValues(alpha: moonRise),
          ],
          stops: const [0.0, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: moonCenter, radius: radius)),
    );

    canvas.save();
    canvas.clipPath(crescentPath);
    final Paint craterPaint = Paint()
      ..color = const Color(0xFF818CF8).withValues(alpha: 0.24 * moonRise);
    canvas.drawCircle(moonCenter + const Offset(-16, -4), 4.2, craterPaint);
    canvas.drawCircle(moonCenter + const Offset(-11, 12), 3.0, craterPaint);
    canvas.drawCircle(moonCenter + const Offset(-21, 8), 2.1, craterPaint);
    canvas.restore();
  }

  void _drawVolcanicEclipse(Canvas canvas, Offset center) {
    final double pulse = 1.0 + 0.08 * math.sin(elapsedTime * 2.5);
    canvas.drawCircle(
      center,
      54 * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x88FB923C),
            Color(0x44EF4444),
            Color(0x00EF4444),
          ],
          stops: const [0.25, 0.62, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: 54 * pulse)),
    );
    canvas.drawCircle(
      center,
      27,
      Paint()
        ..color = const Color(0xFFFDBA74)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawCircle(
      center,
      24.5,
      Paint()..color = const Color(0xFF1C0A12),
    );
  }

  void _drawGlacierSun(Canvas canvas, Offset center) {
    _drawSunOrb(
      canvas,
      center,
      0.92,
      const Color(0xFFF0F9FF),
      const Color(0xFF38BDF8),
    );
    // Crisp hexagonal ice halo ring
    final double pulse = 1.0 + 0.04 * math.sin(elapsedTime * 2.0);
    canvas.drawCircle(
      center,
      44 * pulse,
      Paint()
        ..color = const Color(0x66BAE6FD)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawAbyssGlow(Canvas canvas, Size size, double groundTop) {
    for (int i = 0; i < 6; i++) {
      final double fx = size.width * (0.12 + i * 0.16);
      final double drift = math.sin(elapsedTime * 1.1 + i * 1.7) * 18.0;
      final double fy = groundTop * (0.28 + (i % 3) * 0.18) + drift;
      final double r = 24.0 + (i % 3) * 10.0;
      canvas.drawCircle(
        Offset(fx, fy),
        r,
        Paint()
          ..shader = RadialGradient(
            colors: const [
              Color(0x665EEAD4),
              Color(0x222DD4BF),
              Color(0x002DD4BF),
            ],
          ).createShader(Rect.fromCircle(center: Offset(fx, fy), radius: r)),
      );
    }
  }

  void _drawNeonSynthMoon(
    Canvas canvas,
    Offset center,
    Size size,
    double groundTop,
  ) {
    final double r = 34.0;
    canvas.drawCircle(
      center,
      54.0,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x55F472B6),
            Color(0x2222D3EE),
            Color(0x0022D3EE),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 54.0)),
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawRect(
      Rect.fromCircle(center: center, radius: r),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFDE047),
            Color(0xFFF43F5E),
            Color(0xFFA855F7),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    for (int s = 0; s < 4; s++) {
      final double sy = center.dy + 4 + s * 7.0;
      canvas.drawRect(
        Rect.fromLTWH(center.dx - r, sy, r * 2, 2.2 + s * 0.5),
        Paint()..color = const Color(0xFF1E1B4B),
      );
    }
    canvas.restore();
    // Subtle horizon cyber glow line
    canvas.drawLine(
      Offset(0, groundTop - 2),
      Offset(size.width, groundTop - 2),
      Paint()
        ..color = const Color(0x8822D3EE)
        ..strokeWidth = 2.0,
    );
  }

  void _drawCosmicNebula(Canvas canvas, Size size, double groundTop) {
    final Offset p1 = Offset(size.width * 0.25, math.max(90, groundTop * 0.30));
    final Offset p2 = Offset(size.width * 0.78, math.max(82, groundTop * 0.25));
    canvas.drawCircle(
      p1,
      86,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0x44C084FC),
            Color(0x18F472B6),
            Color(0x00000000),
          ],
        ).createShader(Rect.fromCircle(center: p1, radius: 86)),
    );
    canvas.drawCircle(
      p2,
      22,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFEF08A), Color(0xFFA855F7), Color(0xFF3B0764)],
        ).createShader(Rect.fromCircle(center: p2, radius: 22)),
    );
    // Tilted planetary ring
    canvas.save();
    canvas.translate(p2.dx, p2.dy);
    canvas.rotate(-0.35);
    canvas.drawOval(
      const Rect.fromLTRB(-36, -7, 36, 7),
      Paint()
        ..color = const Color(0xAAFDE047)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.restore();
  }

  void _drawAuroraRibbons(Canvas canvas, Size size, double groundTop) {
    if (groundTop <= 100) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, groundTop));
    for (int band = 0; band < 2; band++) {
      final Path ribbon = Path();
      final double baseY = groundTop * (band == 0 ? 0.24 : 0.34);
      ribbon.moveTo(-20, baseY);
      for (double x = -20; x <= size.width + 20; x += 24) {
        final double wave = math.sin(x * 0.012 + elapsedTime * 0.8 + band * 1.9) *
            (18.0 + band * 8.0);
        ribbon.lineTo(x, baseY + wave);
      }
      for (double x = size.width + 20; x >= -20; x -= 24) {
        final double wave = math.sin(x * 0.012 + elapsedTime * 0.8 + band * 1.9) *
            (18.0 + band * 8.0);
        ribbon.lineTo(x, baseY + wave + 38.0);
      }
      ribbon.close();

      final Color auroraColor = band == 0
          ? const Color(0xFF2DD4BF).withValues(alpha: 0.22)
          : const Color(0xFFA78BFA).withValues(alpha: 0.18);
      canvas.drawPath(ribbon, Paint()..color = auroraColor);
    }
    canvas.restore();
  }

  void _drawClouds(Canvas canvas, double nightProgress) {
    final Color haloColor = gameMap.id == 'skyPastel'
        ? _lerpThreeStage(
            GameColors.cloudHalo,
            const Color(0xFF796EB8),
            const Color(0xFF3B3478),
            nightProgress,
          )
        : gameMap.cloudHalo;
    final Color fillColor = gameMap.id == 'skyPastel'
        ? _lerpThreeStage(
            GameColors.cloudFill,
            const Color(0xFFE5E0FA),
            const Color(0xFFC9C8F0),
            nightProgress,
          )
        : gameMap.cloudFill;

    for (final SkyCloud cloud in clouds) {
      _drawSingleCloud(
        canvas,
        cloud.x,
        cloud.y,
        cloud.scale,
        haloColor,
        fillColor,
      );
    }
  }

  void _drawSingleCloud(
    Canvas canvas,
    double x,
    double y,
    double scale,
    Color haloColor,
    Color fillColor,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);

    final Paint haloPaint = Paint()..color = haloColor;
    final Paint fillPaint = Paint()..color = fillColor;

    const List<List<double>> puffs = [
      [-62, 16, 20],
      [-32, 4, 28],
      [8, -10, 38],
      [48, 2, 26],
      [76, 16, 18],
    ];
    for (final List<double> p in puffs) {
      canvas.drawCircle(Offset(p[0], p[1]), p[2] + 8, haloPaint);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-88, 12, 190, 26),
        const Radius.circular(13),
      ),
      haloPaint,
    );

    for (final List<double> p in puffs) {
      canvas.drawCircle(Offset(p[0], p[1]), p[2], fillPaint);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-82, 16, 178, 18),
        const Radius.circular(9),
      ),
      fillPaint,
    );

    canvas.restore();
  }

  void _drawGroupSkyWatermark(Canvas canvas, Size size, double groundTop) {
    final double fontSize = (size.width * 0.044).clamp(15.5, 28.0);
    const String prefixText = "Let's Play With ";
    const String brandText = '2130 Group';

    final TextStyle prefixBase = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    );
    final TextStyle brandBase = TextStyle(
      fontSize: fontSize * 1.06,
      fontWeight: FontWeight.w900,
      letterSpacing: 0.8,
    );

    final TextPainter prefixMeasure = TextPainter(
      text: TextSpan(text: prefixText, style: prefixBase),
      textDirection: TextDirection.ltr,
    )..layout();
    final TextPainter brandMeasure = TextPainter(
      text: TextSpan(text: brandText, style: brandBase),
      textDirection: TextDirection.ltr,
    )..layout();

    final double totalTextWidth = prefixMeasure.width + brandMeasure.width;
    final double blockWidth = totalTextWidth + 32.0;
    final double span = size.width + blockWidth + 120.0;
    final double progress =
        (elapsedTime * 24.0 + worldScroll * 0.035 + span * 0.5) % span;
    final double driftX = size.width + blockWidth * 0.5 + 60.0 - progress;

    final double baseSkyY =
        math.max(122.0, math.min(groundTop * 0.36, groundTop - 185.0));
    final double floatY = math.sin(elapsedTime * 1.2) * 7.5;
    final double breathScale = 1.0 + 0.014 * math.sin(elapsedTime * 1.5);

    const double edgePad = 70.0;
    final double leftFade =
        ((driftX + totalTextWidth * 0.4) / edgePad).clamp(0.0, 1.0);
    final double rightFade =
        ((size.width - driftX + totalTextWidth * 0.4) / edgePad).clamp(0.0, 1.0);
    final double fadeAlpha =
        (0.78 + 0.1 * math.sin(elapsedTime * 1.4)) * math.min(leftFade, rightFade);
    if (fadeAlpha <= 0.01) return;

    final Paint haloStrokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.82 * fadeAlpha);
    final List<Shadow> softShadow = [
      Shadow(
        color: const Color(0xFF0F2744).withValues(alpha: 0.18 * fadeAlpha),
        blurRadius: 9,
        offset: const Offset(0, 2.5),
      ),
    ];

    final TextPainter lineHalo = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: prefixText,
            style: prefixBase.copyWith(
              foreground: haloStrokePaint,
              shadows: softShadow,
            ),
          ),
          TextSpan(
            text: brandText,
            style: brandBase.copyWith(
              foreground: haloStrokePaint,
              shadows: softShadow,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final double sweep = (math.sin(elapsedTime * 1.25) * 0.5 + 0.5) * 0.5;
    final Shader brandShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF1E3A8A).withValues(alpha: fadeAlpha),
        const Color(0xFF0284C7).withValues(alpha: fadeAlpha),
        const Color(0xFF0D9488).withValues(alpha: fadeAlpha),
        const Color(0xFFF59E0B).withValues(alpha: fadeAlpha),
        const Color(0xFF1D4ED8).withValues(alpha: fadeAlpha),
      ],
      stops: [
        0.0,
        math.max(0.08, 0.25 + sweep * 0.35),
        math.min(0.86, 0.52 + sweep * 0.42),
        math.min(0.96, 0.76 + sweep * 0.3),
        1.0,
      ],
    ).createShader(
      Rect.fromLTWH(0, 0, brandMeasure.width, fontSize * 1.1),
    );

    final TextPainter lineFill = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: prefixText,
            style: prefixBase.copyWith(
              color: const Color(0xFF0F3A66).withValues(alpha: fadeAlpha),
            ),
          ),
          TextSpan(
            text: brandText,
            style: brandBase.copyWith(
              foreground: Paint()..shader = brandShader,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(driftX, baseSkyY + floatY);
    canvas.scale(breathScale);

    final Offset topLeft = Offset(-lineFill.width / 2, -lineFill.height / 2);
    lineHalo.paint(canvas, topLeft);
    lineFill.paint(canvas, topLeft);

    final double glintCenter = ((elapsedTime * 0.42) % 1.8) - 0.4;
    if (glintCenter >= -0.2 && glintCenter <= 1.2) {
      final Shader sheenShader = LinearGradient(
        colors: [
          const Color(0x00FFFFFF),
          Colors.white.withValues(alpha: 0.52 * fadeAlpha),
          const Color(0x00FFFFFF),
        ],
        stops: [
          (glintCenter - 0.14).clamp(0.0, 1.0),
          glintCenter.clamp(0.0, 1.0),
          (glintCenter + 0.14).clamp(0.0, 1.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, lineFill.width, lineFill.height));

      final Paint sheenPaint = Paint()..shader = sheenShader;
      final TextPainter lineSheen = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: prefixText,
              style: prefixBase.copyWith(foreground: sheenPaint),
            ),
            TextSpan(
              text: brandText,
              style: brandBase.copyWith(foreground: sheenPaint),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lineSheen.paint(canvas, topLeft);
    }

    final double ruleY = fontSize * 0.78;
    final double lineHalf = math.min(size.width * 0.36, totalTextWidth * 0.52);
    final Rect lineRect = Rect.fromLTWH(-lineHalf, ruleY - 1.0, lineHalf * 2, 2.0);
    final Paint linePaint = Paint()
      ..strokeWidth = 2.0
      ..shader = LinearGradient(
        colors: [
          const Color(0x000284C7),
          const Color(0xFF0284C7).withValues(alpha: 0.55 * fadeAlpha),
          const Color(0xFFF59E0B).withValues(alpha: 0.78 * fadeAlpha),
          const Color(0xFF0D9488).withValues(alpha: 0.55 * fadeAlpha),
          const Color(0x000284C7),
        ],
        stops: const [0.0, 0.28, 0.5, 0.72, 1.0],
      ).createShader(lineRect);
    canvas.drawLine(Offset(-lineHalf, ruleY), Offset(lineHalf, ruleY), linePaint);

    final double orbX = math.sin(elapsedTime * 1.45) * (lineHalf * 0.65);
    canvas.drawCircle(
      Offset(orbX, ruleY),
      2.5,
      Paint()..color = Colors.white.withValues(alpha: 0.92 * fadeAlpha),
    );

    canvas.restore();
  }

  void _drawSkyBokehAndSparkles(Canvas canvas, Size size, double groundTop) {
    if (bokehAlpha <= 0.005 || groundTop <= 60.0) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, groundTop));

    final double span = size.width + 110.0;
    final double usableHeight = math.max(80.0, groundTop - 36.0);
    final double qScale = graphicsQuality.particleScale;
    final int bokehCount = math.max(3, (12 * qScale).round());

    // Soft sunlit bokeh orbs drifting slowly in the background sky
    for (int i = 0; i < bokehCount; i++) {
      final double seedA = (i * 0.6180339887) % 1.0;
      final double seedB = ((i * 0.3819660113) + 0.17) % 1.0;
      final double radius = 10.0 + (i % 4) * 5.2 + seedB * 3.0;
      final double driftSpeed = 6.5 + (i % 5) * 2.1;
      final double rawX =
          seedA * span - (elapsedTime * driftSpeed + worldScroll * 0.048);
      final double x = (((rawX % span) + span) % span) - 55.0;
      final double baseY = 26.0 + seedB * (usableHeight * 0.82);
      final double y = baseY +
          math.sin(elapsedTime * (0.38 + (i % 3) * 0.12) + i * 1.37) * 14.0;
      final double breathe =
          0.68 + 0.32 * math.sin(elapsedTime * 1.15 + i * 2.1);
      final double alpha = bokehAlpha * breathe * (i % 3 == 0 ? 0.22 : 0.16);

      final Rect orbRect = Rect.fromCircle(center: Offset(x, y), radius: radius);
      final List<Color> colors = i % 3 == 0
          ? [
              const Color(0xFFFFFAD6).withValues(alpha: (alpha * 1.15).clamp(0.0, 1.0)),
              const Color(0xFFFFF4B2).withValues(alpha: (alpha * 0.55).clamp(0.0, 1.0)),
              const Color(0x00FFF4B2),
            ]
          : [
              Colors.white.withValues(alpha: (alpha * 1.2).clamp(0.0, 1.0)),
              const Color(0xFFE0F7FF).withValues(alpha: (alpha * 0.52).clamp(0.0, 1.0)),
              const Color(0x00E0F7FF),
            ];

      final Paint orbPaint = Paint()
        ..shader = RadialGradient(
          colors: colors,
          stops: const [0.0, 0.65, 1.0],
        ).createShader(orbRect);
      canvas.drawCircle(Offset(x, y), radius, orbPaint);

      if (radius >= 16.0) {
        canvas.drawCircle(
          Offset(x, y),
          radius * 0.86,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = Colors.white.withValues(alpha: (alpha * 0.42).clamp(0.0, 1.0)),
        );
      }
    }

    // Delicate 4-point star sparkles twinkling slowly across the sky
    final int sparkleCount = math.max(3, (10 * qScale).round());
    for (int i = 0; i < sparkleCount; i++) {
      final double seedA = ((i * 0.7548776662) + 0.31) % 1.0;
      final double seedB = ((i * 0.569840291) + 0.09) % 1.0;
      final double driftSpeed = 9.0 + (i % 4) * 2.6;
      final double rawX =
          seedA * span - (elapsedTime * driftSpeed + worldScroll * 0.072);
      final double x = (((rawX % span) + span) % span) - 55.0;
      final double baseY = 22.0 + seedB * (usableHeight * 0.78);
      final double y = baseY +
          math.cos(elapsedTime * (0.55 + (i % 3) * 0.14) + i * 1.9) * 10.0;

      final double pulseRaw =
          0.5 + 0.5 * math.sin(elapsedTime * (1.8 + (i % 3) * 0.5) + i * 2.4);
      final double twinkle = pulseRaw * pulseRaw;
      final double alpha = bokehAlpha * (0.12 + twinkle * 0.42);
      final double arm = (3.4 + (i % 3) * 1.45) * (0.78 + twinkle * 0.34);

      final Rect glowRect =
          Rect.fromCircle(center: Offset(x, y), radius: arm * 1.9);
      canvas.drawCircle(
        Offset(x, y),
        arm * 1.9,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.white.withValues(alpha: (alpha * 0.55).clamp(0.0, 1.0)),
              const Color(0x00FFFFFF),
            ],
          ).createShader(glowRect),
      );

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(elapsedTime * 0.25 + i * 0.4);
      final double inner = arm * 0.26 * 0.65;
      final Path star = Path()
        ..moveTo(0, -arm)
        ..quadraticBezierTo(inner, -inner, arm, 0)
        ..quadraticBezierTo(inner, inner, 0, arm)
        ..quadraticBezierTo(-inner, inner, -arm, 0)
        ..quadraticBezierTo(-inner, -inner, 0, -arm)
        ..close();

      final Color starColor = i.isEven ? Colors.white : const Color(0xFFFFF6BD);
      canvas.drawPath(
        star,
        Paint()..color = starColor.withValues(alpha: alpha.clamp(0.0, 1.0)),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawMapAtmosphere(Canvas canvas, Size size, double groundTop) {
    if (groundTop <= 70.0) return;
    final AtmosphereKind kind = gameMap.atmosphereKind;
    if (kind == AtmosphereKind.sunlitSparkles) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, groundTop));

    final double span = size.width + 120.0;
    final int baseCount = (kind == AtmosphereKind.rainShowers ||
            kind == AtmosphereKind.neonDataRain)
        ? 24
        : 18;
    final int count = math.max(5, (baseCount * graphicsQuality.particleScale).round());

    for (int i = 0; i < count; i++) {
      final double seedA =
          ((i * 0.6180339887) + gameMap.stageNumber * 0.031) % 1.0;
      final double seedB = ((i * 0.3819660113) + 0.13) % 1.0;

      if (kind == AtmosphereKind.rainShowers) {
        final double rx = (((seedA * span -
                        elapsedTime * 190.0 -
                        worldScroll * 0.35) %
                    span) +
                span) %
            span -
            40.0;
        final double ry = (seedB * groundTop + elapsedTime * 460.0) % groundTop;
        canvas.drawLine(
          Offset(rx, ry),
          Offset(rx - 6.0, ry + 16.0),
          Paint()
            ..color = const Color(0x60E0F2FE)
            ..strokeWidth = 1.4,
        );
      } else if (kind == AtmosphereKind.snowfall) {
        final double sx = (((seedA * span -
                        worldScroll * 0.14 +
                        math.sin(elapsedTime * 1.4 + i) * 22.0) %
                    span) +
                span) %
            span -
            30.0;
        final double sy =
            (seedB * groundTop + elapsedTime * (42.0 + (i % 4) * 14.0)) %
                groundTop;
        canvas.drawCircle(
          Offset(sx, sy),
          2.0 + (i % 3) * 1.2,
          Paint()
            ..color =
                Colors.white.withValues(alpha: 0.5 + (i % 3) * 0.16),
        );
      } else if (kind == AtmosphereKind.driftingPetals) {
        final double px = (((seedA * span -
                        elapsedTime * (48.0 + (i % 4) * 12.0) -
                        worldScroll * 0.18) %
                    span) +
                span) %
            span -
            30.0;
        final double py =
            (seedB * groundTop + elapsedTime * (34.0 + (i % 3) * 10.0)) %
                groundTop;
        canvas.save();
        canvas.translate(px, py);
        canvas.rotate(elapsedTime * 1.8 + i);
        canvas.drawOval(
          const Rect.fromLTWH(-5.2, -2.5, 10.4, 5.0),
          Paint()
            ..color = i.isEven
                ? const Color(0xCCFBCFE8)
                : const Color(0xC7FFF1F2),
        );
        canvas.restore();
      } else if (kind == AtmosphereKind.volcanicEmbers) {
        final double ex = (((seedA * span -
                        worldScroll * 0.22 +
                        math.sin(elapsedTime * 2.2 + i) * 18.0) %
                    span) +
                span) %
            span -
            30.0;
        final double rawY =
            seedB * groundTop - elapsedTime * (68.0 + (i % 4) * 18.0);
        final double ey = ((rawY % groundTop) + groundTop) % groundTop;
        final double flicker =
            0.55 + 0.45 * math.sin(elapsedTime * 8.0 + i);
        canvas.drawCircle(
          Offset(ex, ey),
          1.8 + (i % 3) * 1.1,
          Paint()
            ..color = (i.isEven
                    ? const Color(0xFFFB923C)
                    : const Color(0xFFFEF08A))
                .withValues(alpha: 0.8 * flicker),
        );
      } else if (kind == AtmosphereKind.fireflies) {
        final double fx = (((seedA * span -
                        worldScroll * 0.12 +
                        math.sin(elapsedTime * 1.1 + i * 2) * 28.0) %
                    span) +
                span) %
            span -
            20.0;
        final double fy = groundTop * 0.42 +
            seedB * (groundTop * 0.52) +
            math.cos(elapsedTime * 1.3 + i) * 14.0;
        final double glow = 0.35 +
            0.65 * math.max(0.0, math.sin(elapsedTime * 2.6 + i * 1.7));
        canvas.drawCircle(
          Offset(fx, fy),
          8.0,
          Paint()
            ..color = const Color(0xFFFDE047).withValues(alpha: 0.24 * glow),
        );
        canvas.drawCircle(
          Offset(fx, fy),
          2.3,
          Paint()
            ..color = const Color(0xFFFEF9C3).withValues(alpha: 0.92 * glow),
        );
      } else if (kind == AtmosphereKind.abyssBubbles) {
        final double bx = (((seedA * span -
                        worldScroll * 0.16 +
                        math.sin(elapsedTime * 1.9 + i) * 10.0) %
                    span) +
                span) %
            span -
            20.0;
        final double rawY =
            seedB * groundTop - elapsedTime * (42.0 + (i % 4) * 12.0);
        final double by = ((rawY % groundTop) + groundTop) % groundTop;
        final double br = 3.0 + (i % 4) * 1.8;
        canvas.drawCircle(
          Offset(bx, by),
          br,
          Paint()
            ..color = const Color(0x94CFFAFE)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
        canvas.drawCircle(
          Offset(bx - br * 0.32, by - br * 0.32),
          math.max(1.0, br * 0.25),
          Paint()..color = const Color(0x8CFFFFFF),
        );
      } else if (kind == AtmosphereKind.sandHaze) {
        final double dx = (((seedA * span -
                        elapsedTime * 220.0 -
                        worldScroll * 0.4) %
                    span) +
                span) %
            span -
            40.0;
        final double dy = groundTop * (0.28 + seedB * 0.68);
        canvas.drawLine(
          Offset(dx, dy),
          Offset(dx + 32.0 + (i % 3) * 14.0, dy + 2.0),
          Paint()
            ..color = const Color(0x42FEF3C7)
            ..strokeWidth = 2.0,
        );
      } else if (kind == AtmosphereKind.neonDataRain) {
        final double nx =
            (((seedA * size.width * 1.1 - worldScroll * 0.2) % size.width) +
                    size.width) %
                size.width;
        final double ny =
            (seedB * groundTop + elapsedTime * (150.0 + (i % 5) * 35.0)) %
                groundTop;
        canvas.drawLine(
          Offset(nx, ny),
          Offset(nx, ny + 15.0),
          Paint()
            ..color = i.isEven
                ? const Color(0x7A22D3EE)
                : const Color(0x6BE879F9)
            ..strokeWidth = 2.0,
        );
      } else if (kind == AtmosphereKind.meteorShower) {
        final double cycle = (elapsedTime * 0.45 + seedA * 4.5) % 4.5;
        if (cycle < 1.1) {
          final double mx =
              size.width * (0.2 + seedB * 0.85) - cycle * 260.0;
          final double my = 20.0 + seedA * (groundTop * 0.35) + cycle * 115.0;
          canvas.drawLine(
            Offset(mx, my),
            Offset(mx + 28.0, my - 12.0),
            Paint()
              ..color = Colors.white
                  .withValues(alpha: (0.75 * (1.0 - cycle / 1.1)).clamp(0.0, 1.0))
              ..strokeWidth = 2.2,
          );
        }
      }
    }

    canvas.restore();
  }

  void _drawPastelHills(
    Canvas canvas,
    Size size,
    double groundTop,
    double nightProgress,
  ) {
    final Color backColor = gameMap.id == 'skyPastel'
        ? _lerpThreeStage(
            GameColors.hillBack,
            const Color(0xFF8A639E),
            const Color(0xFF3B215C),
            nightProgress,
          )
        : gameMap.hillBack;
    final Color frontColor = gameMap.id == 'skyPastel'
        ? _lerpThreeStage(
            GameColors.hillFront,
            const Color(0xFF6B4387),
            const Color(0xFF291347),
            nightProgress,
          )
        : gameMap.hillFront;

    _drawTerrainLayer(
      canvas: canvas,
      width: size.width,
      groundTop: groundTop,
      baseHeight: 152,
      amplitude: 52,
      wavelength: 480,
      scroll: worldScroll * 0.16,
      color: backColor,
      style: gameMap.terrainStyle,
      isBack: true,
    );

    _drawTerrainLayer(
      canvas: canvas,
      width: size.width,
      groundTop: groundTop,
      baseHeight: 84,
      amplitude: 34,
      wavelength: 390,
      scroll: worldScroll * 0.28 + 140,
      color: frontColor,
      style: gameMap.terrainStyle,
      isBack: false,
    );
  }

  void _drawTerrainLayer({
    required Canvas canvas,
    required double width,
    required double groundTop,
    required double baseHeight,
    required double amplitude,
    required double wavelength,
    required double scroll,
    required Color color,
    required TerrainStyle style,
    required bool isBack,
  }) {
    if (style == TerrainStyle.rollingHills) {
      _drawHillWave(
        canvas: canvas,
        width: width,
        groundTop: groundTop,
        baseHeight: baseHeight,
        amplitude: amplitude,
        wavelength: wavelength,
        scroll: scroll,
        color: color,
      );
      return;
    }

    if (style == TerrainStyle.floatingIslands) {
      final double islandSpan = isBack ? 240.0 : 210.0;
      final double offset = scroll % islandSpan;
      final Paint fillPaint = Paint()..color = color;
      final Paint capPaint = Paint()
        ..color = (isBack ? gameMap.cloudFill : gameMap.grassBright)
            .withValues(alpha: 0.55);

      for (double x = -offset - islandSpan;
          x < width + islandSpan;
          x += islandSpan) {
        final double iw = isBack ? 116.0 : 94.0;
        final double ih = isBack ? 36.0 : 28.0;
        final double iy = groundTop -
            (isBack ? 158.0 : 96.0) +
            math.sin((x + scroll) * 0.014) * 18.0;
        final Path island = Path()
          ..moveTo(x, iy)
          ..quadraticBezierTo(x + iw * 0.5, iy - 12, x + iw, iy)
          ..lineTo(x + iw * 0.72, iy + ih)
          ..lineTo(x + iw * 0.45, iy + ih + 10)
          ..lineTo(x + iw * 0.2, iy + ih * 0.85)
          ..close();
        canvas.drawPath(island, fillPaint);
        canvas.drawRect(Rect.fromLTWH(x + 8, iy - 4, iw - 16, 5), capPaint);
      }

      _drawHillWave(
        canvas: canvas,
        width: width,
        groundTop: groundTop,
        baseHeight: isBack ? 56 : 34,
        amplitude: 16,
        wavelength: 360,
        scroll: scroll * 0.8,
        color: color,
      );
      return;
    }

    final Path path = Path()..moveTo(-24, groundTop);

    switch (style) {
      case TerrainStyle.alpinePeaks:
        final double step = isBack ? 92.0 : 76.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          final int hash = (((x + scroll) / step).round().abs() * 37) % 5;
          final double peakH = baseHeight + (hash / 4.0) * amplitude;
          path.lineTo(x, groundTop - baseHeight * 0.45);
          path.lineTo(x + step * 0.52, groundTop - peakH);
        }
      case TerrainStyle.canyonMesas:
        final double step = isBack ? 140.0 : 112.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          final double mesaH = baseHeight + (isBack ? 24.0 : 14.0);
          path.lineTo(x, groundTop - baseHeight * 0.52);
          path.lineTo(x + step * 0.14, groundTop - mesaH);
          path.lineTo(x + step * 0.62, groundTop - mesaH);
          path.lineTo(x + step * 0.78, groundTop - baseHeight * 0.52);
        }
      case TerrainStyle.pineRidges:
        final double step = isBack ? 34.0 : 28.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          final double hillY = groundTop -
              baseHeight * 0.8 -
              math.sin(((x + scroll) / wavelength) * math.pi * 2) *
                  (amplitude * 0.55);
          path.lineTo(x, hillY);
          path.lineTo(x + step * 0.5, hillY - (isBack ? 26.0 : 32.0));
        }
      case TerrainStyle.sandDunes:
        final double step = isBack ? 150.0 : 120.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          final double peakY = groundTop - baseHeight - amplitude * 0.65;
          final double valleyY = groundTop - baseHeight * 0.55;
          path.quadraticBezierTo(x + step * 0.45, peakY - 14, x + step * 0.68, peakY);
          path.quadraticBezierTo(x + step * 0.84, valleyY, x + step, valleyY);
        }
      case TerrainStyle.volcanicCaldera:
        final double step = isBack ? 130.0 : 104.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          path.lineTo(x, groundTop - baseHeight * 0.55);
          path.lineTo(x + step * 0.25, groundTop - baseHeight - amplitude * 0.8);
          path.lineTo(x + step * 0.48, groundTop - baseHeight - amplitude * 0.35);
          path.lineTo(x + step * 0.72, groundTop - baseHeight - amplitude * 0.82);
        }
      case TerrainStyle.coralArches:
        final double step = isBack ? 118.0 : 96.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          final double h = baseHeight + amplitude * 0.45;
          path.quadraticBezierTo(
            x + step * 0.25,
            groundTop - h * 1.18,
            x + step * 0.5,
            groundTop - h * 0.72,
          );
          path.quadraticBezierTo(
            x + step * 0.76,
            groundTop - h * 1.24,
            x + step,
            groundTop - baseHeight * 0.55,
          );
        }
      case TerrainStyle.cyberSkyline:
        final double step = isBack ? 76.0 : 62.0;
        final double offset = scroll % step;
        final int maxIdx = (width / step).ceil() + 2;
        for (int i = -2; i <= maxIdx; i++) {
          final double x = i * step - offset;
          final int idx = ((x + scroll) / step).floor();
          final double hFactor =
              0.55 + (((idx * 7 + (isBack ? 3 : 1)).abs() % 5) / 4.0) * 0.85;
          final double topY = groundTop - baseHeight * hFactor - 12.0;
          path.lineTo(x, topY);
          path.lineTo(x + step * 0.86, topY);
          path.lineTo(x + step * 0.86, groundTop - baseHeight * 0.35);
          path.lineTo(x + step, groundTop - baseHeight * 0.35);
        }
      case TerrainStyle.pyramidMonoliths:
        final double step = isBack ? 136.0 : 108.0;
        final double offset = scroll % step;
        for (double x = -offset - step; x <= width + step * 2; x += step) {
          path.lineTo(x, groundTop - baseHeight * 0.42);
          path.lineTo(x + step * 0.42, groundTop - baseHeight - amplitude * 0.85);
          path.lineTo(x + step * 0.84, groundTop - baseHeight * 0.42);
        }
      case TerrainStyle.rollingHills:
      case TerrainStyle.floatingIslands:
        break;
    }

    path.lineTo(width + 24, groundTop);
    path.close();
    canvas.drawPath(path, Paint()..color = color);

    if (style == TerrainStyle.cyberSkyline && !isBack) {
      const double step = 62.0;
      final double offset = scroll % step;
      final int maxIdx = (width / step).ceil() + 2;
      final Paint winPaint = Paint()
        ..color = gameMap.grassBright.withValues(alpha: 0.34);
      for (int i = -2; i <= maxIdx; i++) {
        final double x = i * step - offset;
        final int idx = ((x + scroll) / step).floor();
        final double hFactor = 0.55 + (((idx * 7 + 1).abs() % 5) / 4.0) * 0.85;
        final double topY = groundTop - baseHeight * hFactor - 12.0;
        for (double wy = topY + 8.0; wy < groundTop - 22.0; wy += 14.0) {
          canvas.drawRect(Rect.fromLTWH(x + 8, wy, 8, 6), winPaint);
          canvas.drawRect(Rect.fromLTWH(x + 24, wy, 8, 6), winPaint);
        }
      }
    }
  }

  void _drawHillWave({
    required Canvas canvas,
    required double width,
    required double groundTop,
    required double baseHeight,
    required double amplitude,
    required double wavelength,
    required double scroll,
    required Color color,
  }) {
    final Path path = Path()..moveTo(-20, groundTop);
    final double phase = (scroll / wavelength) * math.pi * 2;
    for (double x = -20; x <= width + 20; x += 16) {
      final double y = groundTop -
          baseHeight -
          math.sin((x / wavelength) * math.pi * 2 + phase) * amplitude;
      path.lineTo(x, y);
    }
    path.lineTo(width + 20, groundTop);
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawPipes3D(Canvas canvas, double groundTop) {
    for (final PipePair pipe in pipes) {
      if (pipe.kind == ObstacleKind.skyDrone) {
        _drawSkyDrone3D(
          canvas: canvas,
          center: Offset(
            pipe.x + GamePhysics.pipeWidth / 2,
            pipe.currentGapCenterY(elapsedTime),
          ),
          phase: pipe.phase,
        );
        continue;
      }

      final double topBottom = pipe.topPipeBottomAt(elapsedTime);
      final double bottomTop = pipe.bottomPipeTopAt(elapsedTime);

      if (topBottom > 0) {
        if (pipe.kind == ObstacleKind.crystalSpire) {
          _drawCrystalSpire3D(
            canvas: canvas,
            x: pipe.x,
            top: -12,
            bottom: topBottom,
            tipAtBottom: true,
            phase: pipe.phase,
          );
        } else {
          _drawSingle3DObstacle(
            canvas: canvas,
            x: pipe.x,
            top: -12,
            bottom: topBottom,
            capAtBottom: true,
            kind: pipe.kind,
            phase: pipe.phase,
          );
        }
      }

      if (bottomTop < groundTop) {
        if (pipe.kind == ObstacleKind.crystalSpire) {
          _drawCrystalSpire3D(
            canvas: canvas,
            x: pipe.x,
            top: bottomTop,
            bottom: groundTop,
            tipAtBottom: false,
            phase: pipe.phase,
          );
        } else {
          _drawSingle3DObstacle(
            canvas: canvas,
            x: pipe.x,
            top: bottomTop,
            bottom: groundTop,
            capAtBottom: false,
            kind: pipe.kind,
            phase: pipe.phase,
          );
        }
      }
    }
  }

  void _drawSingle3DObstacle({
    required Canvas canvas,
    required double x,
    required double top,
    required double bottom,
    required bool capAtBottom,
    required ObstacleKind kind,
    required double phase,
  }) {
    const double w = GamePhysics.pipeWidth;
    const double capOverhang = GamePhysics.pipeCapOverhang;
    const double capH = GamePhysics.pipeCapHeight;
    const double depth = GamePhysics.obstacle3dDepth;
    const double skewY = 6.0;

    final List<Color> gradientColors;
    final Color sideShadowColor;
    final Color rimAccentColor;
    final Color borderColor;

    switch (kind) {
      case ObstacleKind.emeraldCylinder:
        gradientColors = gameMap.primaryPillarGradient;
        sideShadowColor = gameMap.primaryPillarSideShadow;
        rimAccentColor = gameMap.primaryPillarRim;
        borderColor = gameMap.primaryPillarBorder;
      case ObstacleKind.hoverPropellerGate:
        gradientColors = const [
          GameColors.gateBlueDark,
          GameColors.gateBlueMid,
          GameColors.gateBlueLight,
          GameColors.gateBlueMid,
          GameColors.gateBlueDark,
        ];
        sideShadowColor = const Color(0xFF172554);
        rimAccentColor = GameColors.gateGold;
        borderColor = const Color(0xFF0F172A);
      case ObstacleKind.beaconTower:
        gradientColors = const [
          GameColors.towerCoralDark,
          GameColors.towerCoralMid,
          GameColors.towerCoralLight,
          GameColors.towerCoralMid,
          GameColors.towerCoralDark,
        ];
        sideShadowColor = const Color(0xFF4C0519);
        rimAccentColor = GameColors.gateGold;
        borderColor = const Color(0xFF2D0612);
      case ObstacleKind.teslaCoil:
        gradientColors = const [
          GameColors.teslaDark,
          GameColors.teslaMid,
          GameColors.teslaLight,
          GameColors.teslaMid,
          GameColors.teslaDark,
        ];
        sideShadowColor = const Color(0xFF0F172A);
        rimAccentColor = GameColors.teslaArc;
        borderColor = const Color(0xFF020617);
      case ObstacleKind.crystalSpire:
      case ObstacleKind.skyDrone:
        gradientColors = gameMap.primaryPillarGradient;
        sideShadowColor = gameMap.primaryPillarSideShadow;
        rimAccentColor = gameMap.primaryPillarRim;
        borderColor = gameMap.primaryPillarBorder;
    }

    final Rect shaftRect = Rect.fromLTWH(x, top, w, bottom - top);
    final double capY = capAtBottom ? bottom - capH : top;
    final Rect capRect = Rect.fromLTWH(
      x - capOverhang,
      capY,
      w + capOverhang * 2,
      capH,
    );

    // Soft cast shadow behind 3D column
    canvas.drawRect(
      shaftRect.translate(depth + 4, 2),
      Paint()..color = const Color(0x180F172A),
    );

    // 3D Extruded right-side face on shaft
    final Path shaftSide = Path()
      ..moveTo(shaftRect.right, shaftRect.top)
      ..lineTo(shaftRect.right + depth, shaftRect.top - skewY)
      ..lineTo(shaftRect.right + depth, shaftRect.bottom - skewY)
      ..lineTo(shaftRect.right, shaftRect.bottom)
      ..close();
    canvas.drawPath(shaftSide, Paint()..color = sideShadowColor);

    // Front cylindrical face on shaft
    _paintCylinderRect(canvas, shaftRect, gradientColors);

    // Animated diagonal shine / energy sweep inside shaft
    canvas.save();
    canvas.clipRect(shaftRect);
    final double sweepPos =
        ((elapsedTime * 90 + phase * 60) % (shaftRect.height + 120)) - 60;
    final double bandY = shaftRect.top + sweepPos;
    canvas.drawRect(
      Rect.fromLTWH(shaftRect.left, bandY, shaftRect.width, 18),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    if (kind == ObstacleKind.beaconTower) {
      // Gold horizontal structural rings on tower
      for (double ry = shaftRect.top + 38;
          ry < shaftRect.bottom - 38;
          ry += 56) {
        canvas.drawRect(
          Rect.fromLTWH(shaftRect.left + 2, ry, shaftRect.width - 4, 5),
          Paint()..color = GameColors.gateGold.withValues(alpha: 0.75),
        );
      }
    } else if (kind == ObstacleKind.teslaCoil) {
      // Glowing cyan induction coils along the shaft
      final double pulse = 0.55 + 0.45 * math.sin(elapsedTime * 7.5 + phase);
      for (double ry = shaftRect.top + 30;
          ry < shaftRect.bottom - 30;
          ry += 38) {
        canvas.drawRect(
          Rect.fromLTWH(shaftRect.left + 2, ry, shaftRect.width - 4, 6),
          Paint()..color = GameColors.teslaArc.withValues(alpha: 0.35 + 0.55 * pulse),
        );
        canvas.drawRect(
          Rect.fromLTWH(shaftRect.left + 2, ry + 1.5, shaftRect.width - 4, 2),
          Paint()..color = Colors.white.withValues(alpha: 0.65 * pulse),
        );
      }
    }
    canvas.restore();

    // 3D Extruded right-side face on cap
    final Path capSide = Path()
      ..moveTo(capRect.right, capRect.top)
      ..lineTo(capRect.right + depth, capRect.top - skewY)
      ..lineTo(capRect.right + depth, capRect.bottom - skewY)
      ..lineTo(capRect.right, capRect.bottom)
      ..close();
    canvas.drawPath(capSide, Paint()..color = sideShadowColor);

    // Front cylindrical face on cap
    _paintCylinderRect(canvas, capRect, gradientColors);

    // 3D Elliptical hollow rim at pipe mouth!
    final double mouthY = capAtBottom ? capRect.bottom : capRect.top;
    final Rect mouthOuter = Rect.fromCenter(
      center: Offset(capRect.center.dx + 2, mouthY),
      width: capRect.width - 4,
      height: 11,
    );
    canvas.drawOval(
      mouthOuter,
      Paint()..color = rimAccentColor.withValues(alpha: 0.85),
    );
    canvas.drawOval(
      mouthOuter.deflate(3.0),
      Paint()..color = const Color(0xFF0B1910),
    );
    canvas.drawOval(
      mouthOuter,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Crisp borders on 3D geometry
    final Paint borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRect(shaftRect, borderPaint);
    canvas.drawPath(shaftSide, borderPaint);
    canvas.drawRect(capRect, borderPaint);
    canvas.drawPath(capSide, borderPaint);

    // Kind-specific animated 3D attachments
    if (kind == ObstacleKind.hoverPropellerGate) {
      // Spinning 3D golden propeller blades mounted on the cap mouth!
      final double propY = capAtBottom ? capRect.top + 8 : capRect.bottom - 8;
      _drawSpinningPropeller3D(
        canvas,
        Offset(capRect.center.dx, propY),
        elapsedTime * 11.0 + phase,
      );
    } else if (kind == ObstacleKind.beaconTower) {
      // Glowing pulsing amber beacon orb on cap center
      final double orbY = capAtBottom ? capRect.top + 10 : capRect.bottom - 10;
      final double glow = 0.55 + 0.45 * math.sin(elapsedTime * 6.5 + phase);
      final Offset orbCenter = Offset(capRect.center.dx, orbY);
      canvas.drawCircle(
        orbCenter,
        11,
        Paint()..color = GameColors.gateGold.withValues(alpha: 0.35 * glow),
      );
      canvas.drawCircle(
        orbCenter,
        6,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: [
              Colors.white,
              GameColors.gateGold,
              GameColors.gateGoldDark,
            ],
          ).createShader(Rect.fromCircle(center: orbCenter, radius: 6)),
      );
    } else if (kind == ObstacleKind.teslaCoil) {
      _drawTeslaEmitterArcs(
        canvas: canvas,
        capRect: capRect,
        capAtBottom: capAtBottom,
        phase: phase,
      );
    }
  }

  void _drawCrystalSpire3D({
    required Canvas canvas,
    required double x,
    required double top,
    required double bottom,
    required bool tipAtBottom,
    required double phase,
  }) {
    const double w = GamePhysics.pipeWidth;
    const double depth = GamePhysics.obstacle3dDepth;
    const double skewY = 6.0;
    final double totalH = bottom - top;
    if (totalH <= 8) return;

    final double tipH = math.min(34.0, totalH * 0.45);
    final double shaftTop = tipAtBottom ? top : top + tipH;
    final double shaftBottom = tipAtBottom ? bottom - tipH : bottom;
    final Rect shaftRect = Rect.fromLTWH(x, shaftTop, w, shaftBottom - shaftTop);

    // Soft cast shadow
    canvas.drawRect(
      Rect.fromLTWH(x + depth + 4, top + 2, w, totalH),
      Paint()..color = const Color(0x160F172A),
    );

    // 3D extruded right side on shaft
    if (shaftRect.height > 0) {
      final Path shaftSide = Path()
        ..moveTo(shaftRect.right, shaftRect.top)
        ..lineTo(shaftRect.right + depth, shaftRect.top - skewY)
        ..lineTo(shaftRect.right + depth, shaftRect.bottom - skewY)
        ..lineTo(shaftRect.right, shaftRect.bottom)
        ..close();
      canvas.drawPath(shaftSide, Paint()..color = const Color(0xFF2E1065));

      // Three faceted vertical crystal planes
      canvas.drawRect(
        Rect.fromLTWH(x, shaftRect.top, w * 0.28, shaftRect.height),
        Paint()..color = GameColors.crystalEdge.withValues(alpha: 0.9),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + w * 0.28, shaftRect.top, w * 0.42, shaftRect.height),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              GameColors.crystalBright,
              GameColors.crystalMid,
              GameColors.crystalBright,
            ],
          ).createShader(shaftRect),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + w * 0.70, shaftRect.top, w * 0.30, shaftRect.height),
        Paint()..color = GameColors.crystalDeep,
      );

      // Shimmering diagonal crystal glint band
      canvas.save();
      canvas.clipRect(shaftRect);
      final double sweepY = shaftRect.top +
          (((elapsedTime * 78 + phase * 48) % (shaftRect.height + 100)) - 50);
      final Path sheen = Path()
        ..moveTo(x, sweepY)
        ..lineTo(x + w, sweepY - 22)
        ..lineTo(x + w, sweepY - 6)
        ..lineTo(x, sweepY + 16)
        ..close();
      canvas.drawPath(
        sheen,
        Paint()..color = Colors.white.withValues(alpha: 0.32),
      );
      canvas.restore();

      final Paint borderPaint = Paint()
        ..color = const Color(0xFF1E1B4B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round;
      canvas.drawRect(shaftRect, borderPaint);
      canvas.drawPath(shaftSide, borderPaint);
      canvas.drawLine(
        Offset(x + w * 0.28, shaftRect.top),
        Offset(x + w * 0.28, shaftRect.bottom),
        borderPaint..strokeWidth = 1.4,
      );
      canvas.drawLine(
        Offset(x + w * 0.70, shaftRect.top),
        Offset(x + w * 0.70, shaftRect.bottom),
        borderPaint,
      );
    }

    // Pointed faceted 3D crystal spire tip
    final double collarY = tipAtBottom ? shaftBottom : shaftTop;
    final double apexY = tipAtBottom ? bottom : top;
    final double apexX = x + w * 0.5;
    final double leftCollarX = x - 4;
    final double rightCollarX = x + w + 4;
    final double midLeftX = x + w * 0.28;
    final double midRightX = x + w * 0.70;

    final Path leftFacet = Path()
      ..moveTo(leftCollarX, collarY)
      ..lineTo(midLeftX, collarY)
      ..lineTo(apexX, apexY)
      ..close();
    final Path centerFacet = Path()
      ..moveTo(midLeftX, collarY)
      ..lineTo(midRightX, collarY)
      ..lineTo(apexX, apexY)
      ..close();
    final Path rightFacet = Path()
      ..moveTo(midRightX, collarY)
      ..lineTo(rightCollarX, collarY)
      ..lineTo(apexX, apexY)
      ..close();
    final Path sideDepthFacet = Path()
      ..moveTo(rightCollarX, collarY)
      ..lineTo(rightCollarX + depth * 0.85, collarY - skewY)
      ..lineTo(apexX, apexY)
      ..close();

    canvas.drawPath(sideDepthFacet, Paint()..color = const Color(0xFF2E1065));
    canvas.drawPath(leftFacet, Paint()..color = GameColors.crystalEdge);
    canvas.drawPath(centerFacet, Paint()..color = GameColors.crystalBright);
    canvas.drawPath(rightFacet, Paint()..color = GameColors.crystalMid);

    final Paint tipStroke = Paint()
      ..color = const Color(0xFF1E1B4B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(leftFacet, tipStroke);
    canvas.drawPath(centerFacet, tipStroke);
    canvas.drawPath(rightFacet, tipStroke);
    canvas.drawPath(sideDepthFacet, tipStroke);

    // Sparkling glint star near crystal tip
    final double glint = 0.45 + 0.55 * math.sin(elapsedTime * 5.0 + phase).abs();
    final Offset glintPos = Offset(
      x + w * 0.36,
      collarY + (apexY - collarY) * 0.45,
    );
    canvas.drawCircle(
      glintPos,
      4.5 * glint,
      Paint()..color = Colors.white.withValues(alpha: 0.75 * glint),
    );
  }

  void _drawTeslaEmitterArcs({
    required Canvas canvas,
    required Rect capRect,
    required bool capAtBottom,
    required double phase,
  }) {
    final double mouthY = capAtBottom ? capRect.bottom : capRect.top;
    final double prongY = capAtBottom ? mouthY - 5 : mouthY + 5;
    final double leftX = capRect.left + 14;
    final double rightX = capRect.right - 14;

    final Paint prongPaint = Paint()..color = GameColors.teslaArc;
    canvas.drawCircle(Offset(leftX, prongY), 4.2, prongPaint);
    canvas.drawCircle(Offset(rightX, prongY), 4.2, prongPaint);
    canvas.drawCircle(Offset(leftX, prongY), 2.0, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(rightX, prongY), 2.0, Paint()..color = Colors.white);

    // Crackling animated plasma arc jumping between emitter prongs
    final double flicker = 0.55 + 0.45 * math.sin(elapsedTime * 18.0 + phase);
    final Path arc = Path()..moveTo(leftX, prongY);
    const int segments = 5;
    for (int i = 1; i < segments; i++) {
      final double t = i / segments;
      final double ax = leftX + (rightX - leftX) * t;
      final double jitter =
          math.sin(elapsedTime * 28.0 + i * 2.7 + phase) * 5.5;
      final double ay = prongY + jitter;
      arc.lineTo(ax, ay);
    }
    arc.lineTo(rightX, prongY);

    canvas.drawPath(
      arc,
      Paint()
        ..color = GameColors.teslaArc.withValues(alpha: 0.45 * flicker)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      arc,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.92 * flicker)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _drawSkyDrone3D({
    required Canvas canvas,
    required Offset center,
    required double phase,
  }) {
    final double pulse = 0.75 + 0.25 * math.sin(elapsedTime * 7.0 + phase);
    final double spin = elapsedTime * 3.8 + phase;

    // Soft cast shadow & danger aura
    canvas.drawCircle(
      center + const Offset(5, 6),
      28,
      Paint()..color = const Color(0x280F172A),
    );
    canvas.drawCircle(
      center,
      36,
      Paint()
        ..color = GameColors.droneCoreGlow.withValues(alpha: 0.16 * pulse),
    );

    // Rotating 4-blade armored rotor spikes
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(spin);
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.rotate((math.pi / 2) * i);
      final Path blade = Path()
        ..moveTo(-5, -16)
        ..lineTo(0, -33)
        ..lineTo(5, -16)
        ..close();
      canvas.drawPath(blade, Paint()..color = GameColors.teslaMid);
      canvas.drawPath(
        blade,
        Paint()
          ..color = const Color(0xFF0F172A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(
        const Offset(0, -29),
        2.6,
        Paint()..color = GameColors.droneCoreGlow,
      );
      canvas.restore();
    }
    canvas.restore();

    // Volumetric 3D armored sphere hull
    const double hullR = 21.0;
    final Rect hullRect = Rect.fromCircle(center: center, radius: hullR);
    canvas.drawCircle(
      center,
      hullR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [
            Colors.white,
            GameColors.droneHullLight,
            GameColors.droneHullMid,
            GameColors.droneHullDark,
          ],
          stops: [0.0, 0.2, 0.65, 1.0],
        ).createShader(hullRect),
    );

    // Equatorial metallic armor band
    canvas.drawRect(
      Rect.fromCenter(center: center, width: hullR * 1.9, height: 6),
      Paint()..color = const Color(0xFF1E1B4B),
    );

    // Outer hull stroke
    canvas.drawCircle(
      center,
      hullR,
      Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Glowing scanner core eye
    canvas.drawCircle(
      center,
      8.5,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      center,
      6.5,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [
            Colors.white,
            GameColors.droneCoreGlow,
            const Color(0xFFBE123C),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: 6.5)),
    );
  }

  void _paintCylinderRect(
      Canvas canvas, Rect rect, List<Color> gradientColors) {
    final Paint paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: gradientColors,
        stops: const [0.0, 0.20, 0.36, 0.68, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _drawSpinningPropeller3D(Canvas canvas, Offset center, double angle) {
    final double bladeWidth = math.cos(angle).abs() * 24.0 + 4.0;
    final Paint bladePaint = Paint()
      ..shader = const LinearGradient(
        colors: [GameColors.gateGoldDark, GameColors.gateGold, Colors.white],
      ).createShader(
        Rect.fromCenter(center: center, width: bladeWidth * 2, height: 8),
      );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - bladeWidth * 0.55, center.dy),
        width: bladeWidth,
        height: 7,
      ),
      bladePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + bladeWidth * 0.55, center.dy),
        width: bladeWidth,
        height: 7,
      ),
      bladePaint,
    );
    canvas.drawCircle(
      center,
      5,
      Paint()..color = const Color(0xFF0F172A),
    );
    canvas.drawCircle(
      Offset(center.dx - 1.2, center.dy - 1.2),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  void _drawCoins3D(Canvas canvas) {
    for (final CoinPickup coin in coins) {
      if (coin.collected) continue;
      final double y = coin.baseY +
          math.sin(elapsedTime * coin.bobSpeed + coin.phase) *
              coin.bobAmplitude;
      final double pulse =
          1.0 + 0.06 * math.sin(elapsedTime * 5.8 + coin.phase);
      final double spinCos = math.cos(elapsedTime * 3.8 + coin.phase);
      final double spinX = math.max(0.24, spinCos.abs());
      final double rimDepth = (1.0 - spinX) * 5.5;
      final double rimShift = spinCos >= 0 ? -rimDepth : rimDepth;

      canvas.save();
      canvas.translate(coin.x, y);

      final double glowPulse =
          0.84 + 0.16 * math.sin(elapsedTime * 7.2 + coin.phase);
      canvas.drawCircle(
        Offset.zero,
        26 * glowPulse,
        Paint()..color = GameColors.coinBright.withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        Offset.zero,
        21 * glowPulse,
        Paint()
          ..color = const Color(0xFFFEF08A).withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      for (int g = 0; g < 4; g++) {
        final double ang = elapsedTime * 2.2 + coin.phase + g * (math.pi / 2);
        final double gx = math.cos(ang) * 20.5;
        final double gy = math.sin(ang) * 18.5;
        final Path sparkle = Path()
          ..moveTo(gx, gy - 3.6)
          ..lineTo(gx + 1.3, gy - 1.3)
          ..lineTo(gx + 3.6, gy)
          ..lineTo(gx + 1.3, gy + 1.3)
          ..lineTo(gx, gy + 3.6)
          ..lineTo(gx - 1.3, gy + 1.3)
          ..lineTo(gx - 3.6, gy)
          ..lineTo(gx - 1.3, gy - 1.3)
          ..close();
        canvas.drawPath(
          sparkle,
          Paint()..color = Colors.white.withValues(alpha: 0.94),
        );
      }

      final double r = 15.5 * pulse;
      final double rx = r * spinX;

      if (rimDepth > 0.3) {
        final Rect rimRect =
            Rect.fromCenter(center: Offset(rimShift, 0), width: rx * 2, height: r * 2);
        canvas.drawOval(rimRect, Paint()..color = GameColors.coinDeep);
        canvas.drawOval(
          rimRect,
          Paint()
            ..color = GameColors.coinRim
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      final Rect faceRect =
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: r * 2);
      canvas.drawOval(
        faceRect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.38),
            radius: 1.0,
            colors: <Color>[
              Colors.white,
              GameColors.coinBright,
              GameColors.coinGold,
              GameColors.coinDeep,
            ],
            stops: <double>[0.0, 0.24, 0.64, 1.0],
          ).createShader(faceRect),
      );
      canvas.drawOval(
        faceRect,
        Paint()
          ..color = GameColors.coinRim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9,
      );

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: rx * 1.48,
          height: r * 1.48,
        ),
        Paint()
          ..color = const Color(0xFFFEF9C3).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );

      if (rx > 4.2) {
        final Path outerStar = Path();
        final Path innerStar = Path();
        for (int s = 0; s < 8; s++) {
          final double srOuter = s.isEven ? 6.2 : 2.6;
          final double srInner = s.isEven ? 4.4 : 1.9;
          final double sa = -math.pi / 2 + s * (math.pi / 4);
          final double osx = math.cos(sa) * srOuter * spinX;
          final double osy = math.sin(sa) * srOuter;
          final double isx = math.cos(sa) * srInner * spinX;
          final double isy = math.sin(sa) * srInner;
          if (s == 0) {
            outerStar.moveTo(osx, osy);
            innerStar.moveTo(isx, isy);
          } else {
            outerStar.lineTo(osx, osy);
            innerStar.lineTo(isx, isy);
          }
        }
        outerStar.close();
        innerStar.close();
        canvas.drawPath(outerStar, Paint()..color = const Color(0xFF92400E));
        canvas.drawPath(innerStar, Paint()..color = const Color(0xFFFEF9C3));
      }

      canvas.restore();
    }
  }

  void _drawDiamonds3D(Canvas canvas) {
    for (final DiamondPickup d in diamonds) {
      if (d.collected) continue;
      final double y = d.baseY +
          math.sin(elapsedTime * d.bobSpeed + d.phase) * d.bobAmplitude;
      final double pulse =
          1.0 + 0.09 * math.sin(elapsedTime * 6.5 + d.phase);
      final double spinX =
          0.72 + 0.28 * math.cos(elapsedTime * 3.8 + d.phase);
      final bool isJackpot = d.value > 1;

      canvas.save();
      canvas.translate(d.x, y);

      final double auraPulse =
          0.85 + 0.15 * math.sin(elapsedTime * 8.0 + d.phase);
      canvas.drawCircle(
        Offset.zero,
        (isJackpot ? 27.0 : 22.0) * auraPulse,
        Paint()
          ..color = (isJackpot
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFF0EA5E9))
              .withValues(alpha: isJackpot ? 0.36 : 0.26),
      );
      if (isJackpot) {
        canvas.drawCircle(
          Offset.zero,
          21.0 * auraPulse,
          Paint()
            ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.82)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }

      final int twinkleCount = isJackpot ? 4 : 2;
      for (int g = 0; g < twinkleCount; g++) {
        final double ang =
            elapsedTime * 2.8 + d.phase + g * ((math.pi * 2) / twinkleCount);
        final double gx = math.cos(ang) * 19.0;
        final double gy = math.sin(ang) * 16.0;
        final Path sparkle = Path()
          ..moveTo(gx, gy - 3.6)
          ..lineTo(gx + 1.2, gy - 1.2)
          ..lineTo(gx + 3.6, gy)
          ..lineTo(gx + 1.2, gy + 1.2)
          ..lineTo(gx, gy + 3.6)
          ..lineTo(gx - 1.2, gy + 1.2)
          ..lineTo(gx - 3.6, gy)
          ..lineTo(gx - 1.2, gy - 1.2)
          ..close();
        canvas.drawPath(
          sparkle,
          Paint()..color = Colors.white.withValues(alpha: 0.94),
        );
      }

      canvas.scale(pulse * spinX, pulse);
      if (isJackpot) {
        canvas.scale(1.18, 1.18);
      }

      // Crown left bevel
      final Path crownL = Path()
        ..moveTo(-7.5, -11)
        ..lineTo(-4.5, -3)
        ..lineTo(-14, -3)
        ..close();
      canvas.drawPath(crownL, Paint()..color = const Color(0xFFBAE6FD));

      // Crown center-left bright facet
      final Path crownCL = Path()
        ..moveTo(-7.5, -11)
        ..lineTo(0, -11)
        ..lineTo(-4.5, -3)
        ..close();
      canvas.drawPath(crownCL, Paint()..color = Colors.white);

      // Crown table
      final Path table = Path()
        ..moveTo(0, -11)
        ..lineTo(7.5, -11)
        ..lineTo(4.5, -3)
        ..lineTo(-4.5, -3)
        ..close();
      canvas.drawPath(
        table,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Colors.white,
              Color(0xFFBAE6FD),
              Color(0xFF38BDF8),
            ],
          ).createShader(const Rect.fromLTRB(-5, -11, 7.5, -3)),
      );

      // Crown right bevel
      final Path crownR = Path()
        ..moveTo(7.5, -11)
        ..lineTo(14, -3)
        ..lineTo(4.5, -3)
        ..close();
      canvas.drawPath(crownR, Paint()..color = const Color(0xFF38BDF8));

      // Pavilion left
      final Path pavL = Path()
        ..moveTo(-14, -3)
        ..lineTo(-4.5, -3)
        ..lineTo(0, 14)
        ..close();
      canvas.drawPath(
        pavL,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF38BDF8), Color(0xFF0369A1)],
          ).createShader(const Rect.fromLTRB(-14, -3, 0, 14)),
      );

      // Pavilion center
      final Path pavC = Path()
        ..moveTo(-4.5, -3)
        ..lineTo(4.5, -3)
        ..lineTo(0, 14)
        ..close();
      canvas.drawPath(
        pavC,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF7DD3FC),
              Color(0xFF0EA5E9),
              Color(0xFF075985),
            ],
          ).createShader(const Rect.fromLTRB(-4.5, -3, 4.5, 14)),
      );

      // Pavilion right
      final Path pavR = Path()
        ..moveTo(4.5, -3)
        ..lineTo(14, -3)
        ..lineTo(0, 14)
        ..close();
      canvas.drawPath(
        pavR,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF0284C7), Color(0xFF0C4A6E)],
          ).createShader(const Rect.fromLTRB(4.5, -3, 14, 14)),
      );

      // Internal facet lines
      final Paint facetStroke = Paint()
        ..color = const Color(0xC7E0F2FE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..strokeJoin = StrokeJoin.round;
      canvas.drawLine(const Offset(-14, -3), const Offset(14, -3), facetStroke);
      canvas.drawLine(const Offset(-7.5, -11), const Offset(-4.5, -3), facetStroke);
      canvas.drawLine(const Offset(-4.5, -3), const Offset(0, 14), facetStroke);
      canvas.drawLine(const Offset(4.5, -3), const Offset(0, 14), facetStroke);
      canvas.drawLine(const Offset(7.5, -11), const Offset(4.5, -3), facetStroke);
      canvas.drawLine(const Offset(0, -11), const Offset(-4.5, -3), facetStroke);
      canvas.drawLine(const Offset(0, -11), const Offset(4.5, -3), facetStroke);

      // Outer sapphire rim
      final Path outer = Path()
        ..moveTo(-7.5, -11)
        ..lineTo(7.5, -11)
        ..lineTo(14, -3)
        ..lineTo(0, 14)
        ..lineTo(-14, -3)
        ..close();
      canvas.drawPath(
        outer,
        Paint()
          ..color = const Color(0xFF0C4A6E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round,
      );

      canvas.restore();
    }
  }

  void _drawGroundTiles(Canvas canvas, Size size, double groundTop) {
    const double tileWidth = 64.0;
    final double offset = worldScroll % tileWidth;
    final GroundPattern pat = gameMap.groundPattern;

    final Paint grassPaint = Paint()..color = gameMap.grassBright;
    final Paint grassDarkPaint = Paint()..color = gameMap.grassShadow;
    final Paint soilTopPaint = Paint()..color = gameMap.soilTop;
    final Paint soilMidPaint = Paint()..color = gameMap.soilMid;
    final Paint soilBottomPaint = Paint()..color = gameMap.soilBottom;
    final Paint pebblePaint = Paint()..color = gameMap.soilPebble;
    final Paint dividerPaint = Paint()..color = GameColors.groundDivider;

    canvas.drawRect(
      Rect.fromLTWH(0, groundTop + 18, size.width, 16),
      soilTopPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, groundTop + 34, size.width, 24),
      soilMidPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        groundTop + 58,
        size.width,
        GamePhysics.groundHeight - 58,
      ),
      soilBottomPaint,
    );

    for (double x = -offset - tileWidth;
        x < size.width + tileWidth;
        x += tileWidth) {
      if (pat == GroundPattern.canyonBricks ||
          pat == GroundPattern.cyberCircuit ||
          pat == GroundPattern.frostedIce) {
        canvas.drawRect(
          Rect.fromLTWH(x, groundTop + 3, tileWidth, 18),
          Paint()..color = const Color(0x38000000),
        );
        canvas.drawRect(
          Rect.fromLTWH(x, groundTop, tileWidth, 18),
          grassPaint,
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 2, groundTop + 12, tileWidth - 4, 6),
          grassDarkPaint,
        );
      } else if (pat == GroundPattern.mossCobble ||
          pat == GroundPattern.coralBed) {
        final Path scallop = Path()
          ..moveTo(x, groundTop)
          ..lineTo(x + tileWidth, groundTop)
          ..lineTo(x + tileWidth, groundTop + 18)
          ..quadraticBezierTo(
            x + tileWidth * 0.75,
            groundTop + 26,
            x + tileWidth * 0.5,
            groundTop + 18,
          )
          ..quadraticBezierTo(
            x + tileWidth * 0.25,
            groundTop + 26,
            x,
            groundTop + 18,
          )
          ..close();
        canvas.drawPath(scallop, grassPaint);
        canvas.drawRect(
          Rect.fromLTWH(x + 2, groundTop + 2, tileWidth - 4, 4),
          grassDarkPaint,
        );
      } else if (pat == GroundPattern.duneRipples) {
        final Path sandCap = Path()
          ..moveTo(x, groundTop)
          ..lineTo(x + tileWidth, groundTop)
          ..lineTo(x + tileWidth, groundTop + 16)
          ..quadraticBezierTo(
            x + tileWidth * 0.5,
            groundTop + 24,
            x,
            groundTop + 16,
          )
          ..close();
        canvas.drawPath(sandCap, grassPaint);
        final Path ripple = Path()
          ..moveTo(x + 6, groundTop + 42)
          ..quadraticBezierTo(
            x + tileWidth * 0.5,
            groundTop + 36,
            x + tileWidth - 6,
            groundTop + 42,
          );
        canvas.drawPath(
          ripple,
          Paint()
            ..color = gameMap.grassShadow
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      } else {
        final Path grassWave = Path()
          ..moveTo(x, groundTop)
          ..lineTo(x + tileWidth, groundTop)
          ..lineTo(x + tileWidth, groundTop + 19)
          ..lineTo(x + tileWidth * 0.78, groundTop + 26)
          ..lineTo(x + tileWidth * 0.56, groundTop + 17)
          ..lineTo(x + tileWidth * 0.34, groundTop + 26)
          ..lineTo(x + tileWidth * 0.14, groundTop + 18)
          ..lineTo(x, groundTop + 22)
          ..close();

        canvas.drawPath(
          grassWave.shift(const Offset(0, 3)),
          Paint()..color = const Color(0x44000000),
        );
        canvas.drawPath(grassWave, grassPaint);
        canvas.drawRect(
          Rect.fromLTWH(x + 2, groundTop + 2, tileWidth - 4, 4),
          grassDarkPaint,
        );
      }

      if (pat == GroundPattern.cyberCircuit) {
        final Path trace = Path()
          ..moveTo(x + 12, groundTop + 36)
          ..lineTo(x + 32, groundTop + 36)
          ..lineTo(x + 42, groundTop + 52)
          ..lineTo(x + 56, groundTop + 52);
        canvas.drawPath(
          trace,
          Paint()
            ..color = gameMap.grassBright.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawCircle(
          Offset(x + 56, groundTop + 52),
          3.0,
          Paint()..color = gameMap.primaryPillarRim,
        );
      } else if (pat == GroundPattern.frostedIce) {
        final Paint iceGlint = Paint()
          ..color = const Color(0x72FFFFFF)
          ..strokeWidth = 2.0;
        canvas.drawLine(
          Offset(x + 10, groundTop + 8),
          Offset(x + 22, groundTop + 15),
          iceGlint,
        );
        canvas.drawLine(
          Offset(x + 36, groundTop + 32),
          Offset(x + 52, groundTop + 48),
          iceGlint,
        );
      } else if (pat == GroundPattern.canyonBricks) {
        final Paint brickStroke = Paint()
          ..color = gameMap.soilBottom
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawRect(Rect.fromLTWH(x + 6, groundTop + 28, 24, 14), brickStroke);
        canvas.drawRect(Rect.fromLTWH(x + 34, groundTop + 28, 24, 14), brickStroke);
        canvas.drawRect(Rect.fromLTWH(x + 18, groundTop + 46, 28, 14), brickStroke);
      } else if (pat == GroundPattern.basaltPlates) {
        final Path crack = Path()
          ..moveTo(x + 14, groundTop + 26)
          ..lineTo(x + 26, groundTop + 42)
          ..lineTo(x + 20, groundTop + 58);
        canvas.drawPath(
          crack,
          Paint()
            ..color = gameMap.grassBright
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      } else {
        canvas.drawCircle(Offset(x + 16, groundTop + 67), 2.5, pebblePaint);
        canvas.drawCircle(Offset(x + 34, groundTop + 73), 2.0, pebblePaint);
        canvas.drawCircle(Offset(x + 50, groundTop + 65), 2.8, pebblePaint);
      }

      canvas.drawRect(
        Rect.fromLTWH(x, groundTop, 3.2, GamePhysics.groundHeight),
        dividerPaint,
      );
    }

    canvas.drawRect(Rect.fromLTWH(0, groundTop, size.width, 3.0), dividerPaint);
  }

  void _drawParticles(Canvas canvas) {
    final Paint paint = Paint();
    for (final FlapParticle pt in particles) {
      final double progress = pt.alpha;
      switch (pt.kind) {
        case ParticleKind.trail:
          final double fade = math.pow(progress, 1.35).toDouble();
          final double radius = pt.size * (0.28 + 0.55 * progress);
          paint.color = pt.color.withValues(alpha: fade * 0.28);
          canvas.drawCircle(Offset(pt.x, pt.y), radius * 1.85, paint);
          paint.color = pt.color.withValues(alpha: fade * 0.9);
          canvas.drawCircle(Offset(pt.x, pt.y), radius, paint);
        case ParticleKind.feather:
          final double fade = math.pow(progress, 1.15).toDouble();
          final double radius = pt.size * (0.45 + 0.55 * progress);
          canvas.save();
          canvas.translate(pt.x, pt.y);
          canvas.rotate(pt.rotation);
          paint.color = pt.color.withValues(alpha: fade * 0.92);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 2.9,
              height: radius * 1.16,
            ),
            paint,
          );
          canvas.restore();
        case ParticleKind.burst:
          paint.color = pt.color.withValues(alpha: progress);
          canvas.drawCircle(
            Offset(pt.x, pt.y),
            pt.size * (0.3 + 0.35 * progress),
            paint,
          );
      }
    }
  }

  void _drawBird3D(Canvas canvas) {
    final ActiveBirdProfile profile =
        ActiveBirdProfile.resolve(birdSkin, premiumSkin);
    final bool hasShield = invulnTimer > 0.0;
    if (hasShield) {
      final bool blink = math.sin(elapsedTime * 28.0) > 0;
      final double pulse = 1.0 + 0.08 * math.sin(elapsedTime * 16.0);
      final double radius = 30.0 * pulse;
      final Offset center = Offset(birdX, birdY);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              Colors.white.withValues(alpha: 0.0),
              const Color(0xFFF43F5E).withValues(alpha: 0.16),
              const Color(0xFF38BDF8).withValues(alpha: 0.42),
            ],
            stops: const <double>[0.0, 0.7, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = (blink ? Colors.white : const Color(0xFFF43F5E))
              .withValues(alpha: blink ? 0.8 : 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.saveLayer(
        Rect.fromCircle(center: center, radius: 52.0),
        Paint()..color = Colors.white.withValues(alpha: blink ? 0.45 : 0.92),
      );
    }
    drawCool3DBird(
      canvas: canvas,
      center: Offset(birdX, birdY),
      angle: birdAngle,
      wingPhase: wingPhase,
      flapSquash: flapSquash,
      hatBounce: hatBounce,
      elapsedTime: elapsedTime,
      skin: profile,
    );
    if (hasShield) {
      canvas.restore();
    }
  }

  void _drawFloatingFeedbacks(Canvas canvas) {
    for (final FloatingFeedback fb in feedbacks) {
      final String upperText = fb.text.toUpperCase();
      final bool isHighlightPopup = upperText.contains('COIN') ||
          upperText.contains('RANK UP') ||
          upperText.contains('LEVEL UP');
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: fb.text,
          style: TextStyle(
            fontSize: isHighlightPopup ? 18 : 18,
            fontWeight: FontWeight.w900,
            color: isHighlightPopup
                ? const Color(0xFF92400E).withValues(alpha: fb.alpha)
                : fb.color.withValues(alpha: fb.alpha),
            shadows: [
              Shadow(
                color: Colors.white.withValues(alpha: fb.alpha * 0.9),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      if (isHighlightPopup) {
        final Rect badgeRect = Rect.fromCenter(
          center: Offset(fb.x, fb.y),
          width: tp.width + 18,
          height: tp.height + 8,
        );
        final RRect badgeRRect =
            RRect.fromRectAndRadius(badgeRect, const Radius.circular(12));
        canvas.drawRRect(
          badgeRRect.shift(const Offset(0, 2)),
          Paint()
            ..color = const Color(0xFF0F172A).withValues(alpha: 0.25 * fb.alpha),
        );
        canvas.drawRRect(
          badgeRRect,
          Paint()
            ..color = const Color(0xFFFEF3C7).withValues(alpha: 0.96 * fb.alpha),
        );
        canvas.drawRRect(
          badgeRRect,
          Paint()
            ..color = GameColors.coinGold.withValues(alpha: fb.alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      tp.paint(canvas, Offset(fb.x - tp.width / 2, fb.y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant FlappyScenePainter oldDelegate) => true;
}

void drawCool3DBird({
  required Canvas canvas,
  required Offset center,
  required double angle,
  required double wingPhase,
  required double flapSquash,
  required double hatBounce,
  required double elapsedTime,
  required ActiveBirdProfile skin,
  double scale = 1.0,
  double yaw3d = 0.0,
  double pitch3d = 0.0,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  canvas.rotate(angle + pitch3d * 0.25);

  final double yawCos = math.cos(yaw3d);
  final double yawFlip = yawCos < 0 ? -1.0 : 1.0;
  final double yawDepth = math.max(0.32, yawCos.abs());
  final double yawShift = math.sin(yaw3d) * 6.5;
  final double pitchShift = math.sin(pitch3d) * 5.0;

  // Squash & stretch on flap + 3D turn foreshortening
  final double sx = (1.0 + flapSquash * 0.14) * yawFlip * (0.86 + 0.14 * yawDepth);
  final double sy = 1.0 - flapSquash * 0.12 - pitch3d.abs() * 0.06;
  canvas.scale(sx, sy);

  final Paint outline = Paint()
    ..color = GameColors.birdOutline
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeJoin = StrokeJoin.round;

  // 1. Animated 3D fanned tail feathers
  final double tailFlutter = math.sin(wingPhase) * 2.5;
  canvas.save();
  canvas.translate(-yawShift * 0.55, pitchShift * 0.45);
  final Path tail = Path()
    ..moveTo(-16, 0)
    ..lineTo(-28, -7 + tailFlutter * 0.5)
    ..lineTo(-22, 1)
    ..lineTo(-29, 5 + tailFlutter)
    ..lineTo(-21, 8)
    ..lineTo(-25, 14 + tailFlutter * 0.4)
    ..lineTo(-14, 9)
    ..close();
  canvas.drawPath(tail, Paint()..color = skin.primaryDark);
  canvas.drawPath(tail, outline);
  canvas.restore();

  // 2. Volumetric 3D spherical body with off-center specular lighting
  const Rect bodyRect = Rect.fromLTWH(-18, -14, 37, 31);
  final Paint bodyFill = Paint()
    ..shader = RadialGradient(
      center: Alignment(-0.35 - yawShift * 0.04, -0.45 - pitchShift * 0.04),
      radius: 0.92,
      colors: [
        Colors.white,
        skin.primaryLight,
        skin.primaryMid,
        skin.primaryDark,
      ],
      stops: const [0.0, 0.24, 0.65, 1.0],
    ).createShader(bodyRect);
  canvas.drawOval(bodyRect, bodyFill);

  // Soft 3D rim-light crescent along top-left back
  canvas.drawArc(
    bodyRect.deflate(2.5),
    math.pi * 1.05,
    math.pi * 0.57,
    false,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.54)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1,
  );
  canvas.drawOval(bodyRect, outline);

  // 3. 3D Expressive blinking eye with glossy specular glint
  final bool isBlinking = (elapsedTime % 3.4) > 3.27;
  const Rect eyeRect = Rect.fromLTWH(2, -8.5, 12.5, 10.5);
  if (isBlinking) {
    canvas.drawLine(
      const Offset(2, -3),
      const Offset(14.5, -3),
      outline,
    );
  } else {
    canvas.drawOval(eyeRect, Paint()..color = Colors.white);
    canvas.drawOval(eyeRect, outline);
    canvas.drawCircle(
      const Offset(9.2, -2.8),
      2.6,
      Paint()..color = GameColors.birdOutline,
    );
    // Glossy 3D specular glint inside eye
    canvas.drawCircle(
      const Offset(10.0, -3.8),
      1.0,
      Paint()..color = Colors.white,
    );
    // Cool half-lidded brow
    canvas.drawRect(
      const Rect.fromLTWH(1, -9.5, 14, 4.0),
      Paint()..color = skin.primaryMid,
    );
    canvas.drawLine(
      const Offset(1, -5.5),
      const Offset(15, -5.5),
      outline,
    );
  }

  // 4. 3D-shaded chunky two-part orange beak
  final Path upperBeak = Path()
    ..moveTo(13, -1)
    ..quadraticBezierTo(28, -2.5, 27, 3.5)
    ..lineTo(13, 4.5)
    ..close();
  canvas.drawPath(
    upperBeak,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD873), GameColors.birdBeakTop],
      ).createShader(upperBeak.getBounds()),
  );
  canvas.drawPath(upperBeak, outline);

  final Path lowerBeak = Path()
    ..moveTo(13, 4.5)
    ..lineTo(26, 4.5)
    ..quadraticBezierTo(23.5, 10.5, 12, 8.8)
    ..close();
  canvas.drawPath(lowerBeak, Paint()..color = GameColors.birdBeakBottom);
  canvas.drawPath(lowerBeak, outline);

  // 5. 3D Foreshortened wing with cast shadow onto the body
  final double wingWave = math.sin(wingPhase);
  final double wingScaleY = 0.55 + 0.45 * wingWave.abs();
  final double wingOffsetY = wingWave * 5.0;
  final double wingTilt = wingWave * 0.45;

  // Ambient shadow under wing on bird belly
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(-3, 6.5 + wingOffsetY * 0.25),
      width: 17,
      height: 8,
    ),
    Paint()..color = const Color(0x33000000),
  );

  canvas.save();
  canvas.translate(-4, 3.5 + wingOffsetY * 0.5);
  canvas.rotate(wingTilt);
  canvas.scale(1.0, wingScaleY);
  final Path wing = Path()
    ..moveTo(-10, -4)
    ..quadraticBezierTo(3, -7, 7, 2)
    ..quadraticBezierTo(2, 11, -9, 9)
    ..quadraticBezierTo(-14, 2, -10, -4)
    ..close();
  canvas.drawPath(
    wing,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, skin.primaryLight, skin.primaryMid],
      ).createShader(wing.getBounds()),
  );
  canvas.drawPath(wing, outline);
  canvas.restore();

  // 6. Signature Bird Headgear (6 distinct styles across the 10 bird species)
  switch (skin.headgear) {
    case BirdHeadgear.fedora:
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(2, -12), width: 22, height: 5),
        Paint()..color = const Color(0x33000000),
      );
      canvas.save();
      canvas.translate(2, -13.5 - hatBounce * 5.5);
      canvas.rotate(0.12 - hatBounce * 0.14);

      final RRect crown = RRect.fromRectAndCorners(
        const Rect.fromLTWH(-10.5, -12, 21, 12),
        topLeft: const Radius.circular(4.5),
        topRight: const Radius.circular(4.5),
      );
      canvas.drawRRect(
        crown,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [skin.hatCrown, skin.hatShade],
            stops: const [0.4, 1.0],
          ).createShader(crown.outerRect),
      );
      canvas.drawLine(
        const Offset(-8, -10),
        const Offset(-8, -4.5),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..strokeWidth = 2.0,
      );
      canvas.drawRect(
        const Rect.fromLTWH(-10.5, -4, 21, 4),
        Paint()..color = GameColors.hatBand,
      );
      canvas.drawRRect(crown, outline);

      final RRect brim = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-16, -2, 32, 5.2),
        const Radius.circular(2.6),
      );
      canvas.drawRRect(brim, Paint()..color = skin.hatShade);
      canvas.drawRRect(brim, outline);
      canvas.restore();

    case BirdHeadgear.goggles:
      canvas.save();
      canvas.translate(2, -11.5 - hatBounce * 4.5);
      canvas.rotate(0.08 - hatBounce * 0.1);
      // Pilot strap & twin metallic aviator goggles perched on brow
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-14, -3, 25, 5),
          const Radius.circular(2.5),
        ),
        Paint()..color = skin.hatShade,
      );
      for (final double gx in [-1.5, 8.5]) {
        canvas.drawCircle(
          Offset(gx, -1.5),
          6.0,
          Paint()..color = skin.hatCrown,
        );
        canvas.drawCircle(
          Offset(gx, -1.5),
          4.0,
          Paint()..color = skin.accentGlow,
        );
        canvas.drawCircle(
          Offset(gx - 1.3, -2.8),
          1.4,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(Offset(gx, -1.5), 6.0, outline);
      }
      canvas.restore();

    case BirdHeadgear.flameCrest:
      canvas.save();
      canvas.translate(0, -12.5 - hatBounce * 4.5);
      final double flicker = math.sin(elapsedTime * 10.0) * 1.8;
      final Path crest = Path()
        ..moveTo(-10, 0)
        ..lineTo(-14, -12 + flicker * 0.4)
        ..lineTo(-4, -7)
        ..lineTo(-1, -17 - flicker * 0.5)
        ..lineTo(5, -8)
        ..lineTo(12, -13 + flicker * 0.3)
        ..lineTo(9, 1)
        ..close();
      canvas.drawPath(
        crest,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [skin.hatShade, skin.hatCrown, const Color(0xFFFEF08A)],
          ).createShader(crest.getBounds()),
      );
      canvas.drawPath(crest, outline);
      canvas.restore();

    case BirdHeadgear.beanie:
      canvas.save();
      canvas.translate(1, -12.5 - hatBounce * 5.0);
      canvas.rotate(0.08 - hatBounce * 0.12);
      final RRect dome = RRect.fromRectAndCorners(
        const Rect.fromLTWH(-12, -11, 23, 12),
        topLeft: const Radius.circular(11),
        topRight: const Radius.circular(11),
      );
      canvas.drawRRect(dome, Paint()..color = skin.hatCrown);
      canvas.drawRRect(dome, outline);
      // Pom-pom
      canvas.drawCircle(
        const Offset(-0.5, -13.5),
        4.2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(const Offset(-0.5, -13.5), 4.2, outline);
      // Ribbed cuff
      final RRect cuff = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-13.5, -2.5, 26, 5.5),
        const Radius.circular(2.8),
      );
      canvas.drawRRect(cuff, Paint()..color = skin.hatShade);
      canvas.drawRRect(cuff, outline);
      canvas.restore();

    case BirdHeadgear.cyberVisor:
      canvas.save();
      canvas.translate(0, -hatBounce * 2.0);
      // Glowing cyan cyber visor over eyes + antenna fin
      final RRect visor = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-2, -9.5, 19, 8.5),
        const Radius.circular(3.5),
      );
      canvas.drawRRect(
        visor,
        Paint()
          ..shader = LinearGradient(
            colors: [skin.hatShade, skin.hatCrown, Colors.white],
          ).createShader(visor.outerRect),
      );
      canvas.drawRRect(visor, outline);
      // Crest fin
      final Path fin = Path()
        ..moveTo(-7, -12)
        ..lineTo(-14, -22)
        ..lineTo(-2, -14)
        ..close();
      canvas.drawPath(fin, Paint()..color = skin.hatCrown);
      canvas.drawPath(fin, outline);
      canvas.restore();

    case BirdHeadgear.cosmicHalo:
      canvas.save();
      final double hoverY = math.sin(elapsedTime * 4.5) * 1.8 - hatBounce * 4.5;
      canvas.translate(1, -21.0 + hoverY);
      canvas.rotate(-0.08);
      canvas.drawOval(
        const Rect.fromLTWH(-15, -4.5, 30, 9),
        Paint()
          ..color = skin.accentGlow.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0,
      );
      canvas.drawOval(
        const Rect.fromLTWH(-14, -4.0, 28, 8),
        Paint()
          ..color = skin.hatCrown
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2,
      );
      canvas.restore();

    case BirdHeadgear.royalCrown:
      canvas.save();
      canvas.translate(1, -13.5 - hatBounce * 5.2);
      canvas.rotate(0.08 - hatBounce * 0.12);
      final Path crown = Path()
        ..moveTo(-11, 2)
        ..lineTo(-13, -10)
        ..lineTo(-5, -4)
        ..lineTo(0, -13)
        ..lineTo(5, -4)
        ..lineTo(13, -10)
        ..lineTo(11, 2)
        ..close();
      canvas.drawPath(
        crown,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [skin.hatCrown, skin.hatShade],
          ).createShader(crown.getBounds()),
      );
      canvas.drawPath(crown, outline);
      canvas.drawCircle(
        const Offset(0, -3.5),
        2.1,
        Paint()..color = const Color(0xFFE5253A),
      );
      canvas.drawCircle(
        const Offset(-6.5, -2.5),
        1.5,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.drawCircle(
        const Offset(6.5, -2.5),
        1.5,
        Paint()..color = const Color(0xFF38BDF8),
      );
      canvas.restore();

    case BirdHeadgear.phantomCowl:
      canvas.save();
      canvas.translate(1, -11.5 - hatBounce * 3.5);
      final Path cowl = Path()
        ..moveTo(-17, 2)
        ..quadraticBezierTo(-11, -12, 12, -8)
        ..lineTo(14, -2)
        ..lineTo(-8, -1)
        ..lineTo(-18, 8)
        ..close();
      canvas.drawPath(cowl, Paint()..color = skin.hatShade);
      canvas.drawPath(cowl, outline);
      final Path scarf = Path()
        ..moveTo(-14, 3)
        ..lineTo(-27, 0)
        ..lineTo(-23, 6)
        ..close();
      canvas.drawPath(scarf, Paint()..color = skin.hatCrown);
      canvas.drawPath(scarf, outline);
      canvas.restore();

    case BirdHeadgear.seraphHalo:
      canvas.save();
      final double hoverY = math.sin(elapsedTime * 5.0) * 1.6 - hatBounce * 4.0;
      canvas.translate(1, -21.0 + hoverY);
      canvas.drawOval(
        const Rect.fromLTWH(-14, -4, 28, 8),
        Paint()
          ..color = skin.accentGlow.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.2,
      );
      canvas.drawOval(
        const Rect.fromLTWH(-13, -3.5, 26, 7),
        Paint()
          ..color = skin.hatCrown
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );
      final Path heartGem = Path()
        ..moveTo(0, 1.5)
        ..lineTo(-3, -2)
        ..lineTo(0, -4.5)
        ..lineTo(3, -2)
        ..close();
      canvas.drawPath(heartGem, Paint()..color = skin.hatShade);
      canvas.restore();

    case BirdHeadgear.prismTiara:
      canvas.save();
      canvas.translate(1, -13.0 - hatBounce * 4.5);
      canvas.rotate(0.06);
      final Path prism = Path()
        ..moveTo(-9, 1)
        ..lineTo(-4, -9)
        ..lineTo(0, -14)
        ..lineTo(4, -9)
        ..lineTo(9, 1)
        ..close();
      canvas.drawPath(
        prism,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, skin.hatCrown, skin.hatShade],
          ).createShader(prism.getBounds()),
      );
      canvas.drawPath(prism, outline);
      canvas.restore();
  }

  canvas.restore();
}

class BirdPreviewPainter extends CustomPainter {
  BirdPreviewPainter({
    required this.skin,
    this.premiumSkin,
    this.wingPhase = 0.6,
    this.elapsedTime = 1.0,
    this.scale = 0.68,
    this.angle = -0.08,
    this.yaw3d = 0.0,
    this.pitch3d = 0.0,
  });

  final BirdSkin skin;
  final PremiumBirdSkin? premiumSkin;
  final double wingPhase;
  final double elapsedTime;
  final double scale;
  final double angle;
  final double yaw3d;
  final double pitch3d;

  @override
  void paint(Canvas canvas, Size size) {
    drawCool3DBird(
      canvas: canvas,
      center: Offset(size.width * 0.48, size.height * 0.55),
      angle: angle,
      wingPhase: wingPhase,
      flapSquash: 0.0,
      hatBounce: math.max(0.0, math.sin(wingPhase)) * 0.22,
      elapsedTime: elapsedTime,
      skin: ActiveBirdProfile.resolve(skin, premiumSkin),
      scale: scale,
      yaw3d: yaw3d,
      pitch3d: pitch3d,
    );
  }

  @override
  bool shouldRepaint(covariant BirdPreviewPainter oldDelegate) =>
      oldDelegate.skin != skin ||
      oldDelegate.premiumSkin != premiumSkin ||
      oldDelegate.wingPhase != wingPhase ||
      oldDelegate.elapsedTime != elapsedTime ||
      oldDelegate.scale != scale ||
      oldDelegate.angle != angle ||
      oldDelegate.yaw3d != yaw3d ||
      oldDelegate.pitch3d != pitch3d;
}

class RankBadgePainter extends CustomPainter {
  const RankBadgePainter({
    required this.badge,
    this.locked = false,
    this.backFace = false,
    this.shineProgress = -1.0,
  });

  final RankBadge badge;
  final bool locked;
  final bool backFace;
  final double shineProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double cx = w * 0.5;
    final double cy = h * 0.5;
    final double s = math.min(w, h) / 48.0;

    final Color primary =
        locked ? const Color(0xFF94A3B8) : badge.category.primaryColor;
    final Color dark =
        locked ? const Color(0xFF475569) : badge.category.darkColor;
    final Color hi =
        locked ? const Color(0xFFE2E8F0) : badge.category.highlightColor;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(s);

    // Tier wings / crown spikes for Gold+ tiers
    if (badge.category.index >= RankCategory.gold.index) {
      final Path leftWing = Path()
        ..moveTo(-13, -6)
        ..lineTo(-22, -13)
        ..lineTo(-19, -2)
        ..lineTo(-23, 2)
        ..lineTo(-14, 5)
        ..close();
      final Path rightWing = Path()
        ..moveTo(13, -6)
        ..lineTo(22, -13)
        ..lineTo(19, -2)
        ..lineTo(23, 2)
        ..lineTo(14, 5)
        ..close();
      final Paint wingPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[hi, primary],
        ).createShader(const Rect.fromLTRB(-23, -14, 23, 6));
      final Paint wingStroke = Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(leftWing, wingPaint);
      canvas.drawPath(rightWing, wingPaint);
      canvas.drawPath(leftWing, wingStroke);
      canvas.drawPath(rightWing, wingStroke);
    }

    // Top crown / crest spikes for Heroic & Grandmaster
    if (badge.category == RankCategory.heroic ||
        badge.category == RankCategory.grandmaster) {
      final Path crown = Path()
        ..moveTo(-9, -15)
        ..lineTo(-11, -22)
        ..lineTo(-4, -18)
        ..lineTo(0, -24)
        ..lineTo(4, -18)
        ..lineTo(11, -22)
        ..lineTo(9, -15)
        ..close();
      canvas.drawPath(crown, Paint()..color = hi);
      canvas.drawPath(
        crown,
        Paint()
          ..color = dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Outer hexagonal/pointed crest shield
    final Path shield = Path()
      ..moveTo(0, -18)
      ..lineTo(14.5, -12)
      ..lineTo(13.5, 4)
      ..lineTo(0, 19)
      ..lineTo(-13.5, 4)
      ..lineTo(-14.5, -12)
      ..close();

    canvas.drawPath(
      shield.shift(const Offset(0, 1.8)),
      Paint()..color = const Color(0x380F172A),
    );
    canvas.drawPath(
      shield,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: backFace
              ? <Color>[dark, primary, hi]
              : <Color>[hi, primary, dark],
          stops: const <double>[0.0, 0.48, 1.0],
        ).createShader(const Rect.fromLTRB(-15, -18, 15, 19)),
    );
    canvas.drawPath(
      shield,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    // Inner faceted core bevel
    final Path innerShield = Path()
      ..moveTo(0, -13.5)
      ..lineTo(10.5, -9)
      ..lineTo(9.8, 2.5)
      ..lineTo(0, 14)
      ..lineTo(-9.8, 2.5)
      ..lineTo(-10.5, -9)
      ..close();
    canvas.drawPath(
      innerShield,
      Paint()
        ..color = Colors.white.withValues(alpha: locked ? 0.12 : 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    if (backFace) {
      // Embossed reverse emblem star when seen from behind during 3D spin
      final Path star = Path();
      for (int i = 0; i < 8; i++) {
        final double r = i.isEven ? 7.5 : 3.2;
        final double a = -math.pi / 2 + i * (math.pi / 4);
        final Offset pt = Offset(math.cos(a) * r, math.sin(a) * r - 0.5);
        if (i == 0) {
          star.moveTo(pt.dx, pt.dy);
        } else {
          star.lineTo(pt.dx, pt.dy);
        }
      }
      star.close();
      canvas.drawPath(star, Paint()..color = hi.withValues(alpha: 0.9));
    } else {
      // Distinct core emblem per 7-tier rank category (zero Roman numerals)
      switch (badge.category) {
        case RankCategory.bronze:
          final Paint chev = Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.3
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round;
          final Path topC = Path()
            ..moveTo(-5.5, 0.5)
            ..lineTo(0, -5.0)
            ..lineTo(5.5, 0.5);
          final Path botC = Path()
            ..moveTo(-4.5, 5.5)
            ..lineTo(0, 1.0)
            ..lineTo(4.5, 5.5);
          canvas.drawPath(topC, chev);
          canvas.drawPath(
            botC,
            chev..color = Colors.white.withValues(alpha: 0.85),
          );

        case RankCategory.silver:
          final Path gem = Path()
            ..moveTo(0, -8)
            ..lineTo(6, -0.5)
            ..lineTo(0, 7)
            ..lineTo(-6, -0.5)
            ..close();
          canvas.drawPath(
            gem,
            Paint()..color = Colors.white.withValues(alpha: 0.94),
          );
          canvas.drawPath(
            gem,
            Paint()
              ..color = dark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          final Path inner = Path()
            ..moveTo(0, -4.5)
            ..lineTo(3.2, -0.5)
            ..lineTo(0, 3.5)
            ..lineTo(-3.2, -0.5)
            ..close();
          canvas.drawPath(inner, Paint()..color = primary);

        case RankCategory.gold:
        case RankCategory.heroic:
          final Path star = Path();
          for (int i = 0; i < 10; i++) {
            final double r = i.isEven ? 7.8 : 3.4;
            final double a = -math.pi / 2 + i * (math.pi / 5);
            final Offset pt = Offset(math.cos(a) * r, math.sin(a) * r - 0.5);
            if (i == 0) {
              star.moveTo(pt.dx, pt.dy);
            } else {
              star.lineTo(pt.dx, pt.dy);
            }
          }
          star.close();
          canvas.drawPath(
            star,
            Paint()
              ..color = badge.category == RankCategory.heroic ? hi : Colors.white,
          );
          canvas.drawPath(
            star,
            Paint()
              ..color = dark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          if (badge.category == RankCategory.heroic) {
            canvas.drawCircle(
              const Offset(0, -0.5),
              2.3,
              Paint()..color = Colors.white,
            );
          }

        case RankCategory.platinum:
          final Path hex = Path()
            ..moveTo(0, -8)
            ..lineTo(6.8, -3.5)
            ..lineTo(6.8, 3.5)
            ..lineTo(0, 8)
            ..lineTo(-6.8, 3.5)
            ..lineTo(-6.8, -3.5)
            ..close();
          canvas.drawPath(
            hex,
            Paint()..color = Colors.white.withValues(alpha: 0.95),
          );
          canvas.drawPath(
            hex,
            Paint()
              ..color = dark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          final Path core = Path()
            ..moveTo(0, -4.8)
            ..lineTo(4.0, 0)
            ..lineTo(0, 4.8)
            ..lineTo(-4.0, 0)
            ..close();
          canvas.drawPath(
            core,
            Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.78),
          );

        case RankCategory.diamond:
          final Path dia = Path()
            ..moveTo(-4.2, -7)
            ..lineTo(4.2, -7)
            ..lineTo(7.5, -1.8)
            ..lineTo(0, 7.8)
            ..lineTo(-7.5, -1.8)
            ..close();
          canvas.drawPath(dia, Paint()..color = Colors.white);
          canvas.drawPath(
            dia,
            Paint()
              ..color = dark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..strokeJoin = StrokeJoin.round,
          );
          canvas.drawLine(
            const Offset(-7.5, -1.8),
            const Offset(7.5, -1.8),
            Paint()
              ..color = primary
              ..strokeWidth = 1.1,
          );

        case RankCategory.grandmaster:
          final Path gmCrown = Path()
            ..moveTo(-6.5, 5)
            ..lineTo(-6.5, -4)
            ..lineTo(-2.8, -0.8)
            ..lineTo(0, -7.2)
            ..lineTo(2.8, -0.8)
            ..lineTo(6.5, -4)
            ..lineTo(6.5, 5)
            ..close();
          canvas.drawPath(gmCrown, Paint()..color = hi);
          canvas.drawPath(
            gmCrown,
            Paint()
              ..color = dark
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0
              ..strokeJoin = StrokeJoin.round,
          );
          canvas.drawCircle(
            const Offset(0, 1.5),
            2.1,
            Paint()..color = Colors.white,
          );
      }
    }

    // Diagonal metallic glint sweep clipped inside the shield
    if (shineProgress >= 0.0 && shineProgress <= 1.0) {
      canvas.save();
      canvas.clipPath(shield);
      final double sweepX = -26.0 + shineProgress * 52.0;
      final Path glint = Path()
        ..moveTo(sweepX - 6, -24)
        ..lineTo(sweepX + 4, -24)
        ..lineTo(sweepX - 8, 24)
        ..lineTo(sweepX - 18, 24)
        ..close();
      canvas.drawPath(
        glint,
        Paint()..color = Colors.white.withValues(alpha: 0.62),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant RankBadgePainter oldDelegate) =>
      oldDelegate.badge.index != badge.index ||
      oldDelegate.locked != locked ||
      oldDelegate.backFace != backFace ||
      oldDelegate.shineProgress != shineProgress;
}
