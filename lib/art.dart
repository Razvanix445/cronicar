import 'dart:math';

import 'package:flutter/material.dart';

import 'ui.dart';

/// Culoarea fiecărui domeniu; cele adăugate de utilizator primesc una stabilă.
Color domainColor(String id) {
  const fixed = {
    'pr': Color(0xFF9B2D3F),
    'an': Color(0xFFD9822B),
    'rd': Color(0xFFC4452D),
    'bz': Color(0xFF7B4FA0),
    'tr': Color(0xFF2F7D5B),
    'fr': Color(0xFF1F7A8C),
    'mo': Color(0xFF2E5EAA),
    'co': Color(0xFFB8860B),
    'rz': Color(0xFF6B5B45),
    'cu': Color(0xFFCB4F7A),
  };
  final known = fixed[id];
  if (known != null) return known;
  final hue = id.codeUnits.fold(0, (a, c) => (a * 31 + c) % 360);
  return HSLColor.fromAHSL(1, hue.toDouble(), 0.5, 0.42).toColor();
}

IconData domainIcon(String id) => switch (id) {
      'pr' => Icons.gavel,
      'an' => Icons.account_balance,
      'rd' => Icons.shield_outlined,
      'bz' => Icons.church_outlined,
      'tr' => Icons.castle_outlined,
      'fr' => Icons.history_edu,
      'mo' => Icons.flag_outlined,
      'co' => Icons.balance,
      'rz' => Icons.flash_on,
      'cu' => Icons.palette_outlined,
      _ => Icons.bookmark_outline,
    };

/// Un ceas comun pentru desenele care se mișcă încet.
class Drift extends StatefulWidget {
  const Drift({super.key, required this.builder});
  final Widget Function(Animation<double>) builder;

  /// Oprit în teste, unde o animație fără sfârșit ar bloca așteptarea.
  static bool enabled = true;

  @override
  State<Drift> createState() => _DriftState();
}

class _DriftState extends State<Drift> with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !Drift.enabled || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: widget.builder(_c));
}

/// Fundal de pergament cu pete de culoare și simboluri care plutesc.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<_HasBackdrop>() != null) {
      return child;
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _HasBackdrop(
      child: Stack(children: [
        Positioned.fill(
          child: Drift(
            builder: (a) => CustomPaint(painter: _BackdropPainter(a, dark)),
          ),
        ),
        child,
      ]),
    );
  }
}

class _HasBackdrop extends InheritedWidget {
  const _HasBackdrop({required super.child});

  @override
  bool updateShouldNotify(_HasBackdrop old) => false;
}

void _icon(Canvas canvas, IconData icon, Offset at, double size, Color color,
    [double angle = 0]) {
  final text = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style:
          TextStyle(fontFamily: icon.fontFamily, fontSize: size, color: color),
    ),
  )..layout();
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.rotate(angle);
  text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
  canvas.restore();
  text.dispose();
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t, this.dark) : super(repaint: t);
  final Animation<double> t;
  final bool dark;

  static const _symbols = [
    Icons.account_balance,
    Icons.history_edu,
    Icons.hourglass_bottom,
    Icons.gavel,
    Icons.castle_outlined,
    Icons.menu_book,
    Icons.balance,
    Icons.shield_outlined,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF17182B), Color(0xFF241A20)]
              : const [Color(0xFFFFF0D6), Color(0xFFF6DEC4)],
        ).createShader(rect),
    );
    final phase = t.value * 2 * pi;
    const blobs = [
      Color(0xFFE8804C),
      Color(0xFF2F9C8F),
      Color(0xFFD9A62E),
      Color(0xFFB0405C),
    ];
    for (var i = 0; i < blobs.length; i++) {
      final center = Offset(
        size.width * (i.isEven ? 0.05 : 0.95) + sin(phase + i * 2) * 40,
        size.height * (0.12 + 0.26 * i) + cos(phase + i) * 30,
      );
      final r = size.shortestSide * 0.45;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            blobs[i].withOpacity(dark ? 0.16 : 0.24),
            blobs[i].withOpacity(0),
          ]).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }
    final ink =
        (dark ? Colors.white : burgundy).withOpacity(dark ? 0.05 : 0.07);
    final random = Random(3);
    for (var i = 0; i < 16; i++) {
      final x = random.nextDouble() * size.width;
      // Urcă încet și reapar de jos.
      final y = ((random.nextDouble() - t.value * (1 + i % 3)) % 1.0) *
              (size.height + 80) -
          40;
      _icon(canvas, _symbols[i % _symbols.length], Offset(x, y),
          26 + random.nextDouble() * 26, ink, sin(phase * 2 + i) * 0.3);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.dark != dark;
}

/// Peisajul de pe prima pagină: zi în tema luminoasă, noapte în cea întunecată.
class Scene extends StatelessWidget {
  const Scene({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Drift(
      builder: (a) =>
          CustomPaint(size: Size.infinite, painter: _ScenePainter(a, dark)),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.t, this.dark) : super(repaint: t);
  final Animation<double> t;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    final phase = t.value * 2 * pi;
    Paint fill(Color c) => Paint()..color = c;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF111433), Color(0xFF3B2A55)]
              : const [Color(0xFF5FB4D9), Color(0xFFFFD9A0)],
        ).createShader(rect),
    );

    if (dark) {
      final random = Random(11);
      for (var i = 0; i < 45; i++) {
        final twinkle = 0.45 + 0.55 * sin(phase * 8 + i).abs();
        canvas.drawCircle(
          Offset(random.nextDouble() * w, random.nextDouble() * h * 0.65),
          0.6 + random.nextDouble() * 1.3,
          fill(Colors.white.withOpacity(twinkle)),
        );
      }
    }

    final sun = Offset(w * 0.8, h * 0.4 + sin(phase * 3) * 3);
    for (var r = 3; r >= 1; r--) {
      canvas.drawCircle(
          sun,
          22.0 + r * 11,
          fill((dark ? Colors.white : const Color(0xFFFFE27A))
              .withOpacity(0.09)));
    }
    canvas.drawCircle(sun, 24,
        fill(dark ? const Color(0xFFF3EFD9) : const Color(0xFFFFCB45)));
    if (dark) {
      canvas.drawCircle(
          sun + const Offset(10, -7), 20, fill(const Color(0xFF1D1C40)));
    }

    for (var i = 0; i < 3; i++) {
      final x = ((t.value * (2 + i) + i * 0.37) % 1.0) * (w + 140) - 70;
      final y = h * (0.14 + 0.13 * i);
      final cloud = fill(Colors.white.withOpacity(dark ? 0.08 : 0.75));
      canvas.drawCircle(Offset(x, y), 13, cloud);
      canvas.drawCircle(Offset(x + 16, y - 6), 17, cloud);
      canvas.drawCircle(Offset(x + 34, y), 12, cloud);
      canvas.drawRRect(
          RRect.fromLTRBR(x - 14, y, x + 48, y + 13, const Radius.circular(8)),
          cloud);
    }

    void hill(double base, double amp, double shift, Color color) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 8; x += 8) {
        path.lineTo(x, h * base + sin(x / w * pi * 2.2 + shift) * h * amp);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, fill(color));
    }

    hill(0.70, 0.07, 0.4,
        dark ? const Color(0xFF2A2F4F) : const Color(0xFF9CB86A));

    // Templu cu coloane.
    final tx = w * 0.16, ty = h * 0.70, unit = h * 0.045;
    final stone =
        fill(dark ? const Color(0xFF8E86A8) : const Color(0xFFFFF4DC));
    canvas.drawRect(Rect.fromLTWH(tx - unit, ty, unit * 12, unit), stone);
    for (var i = 0; i < 5; i++) {
      canvas.drawRect(
          Rect.fromLTWH(
              tx + i * unit * 2.3, ty - unit * 4, unit * 0.9, unit * 4),
          stone);
    }
    canvas.drawRect(
        Rect.fromLTWH(tx - unit * 0.5, ty - unit * 5, unit * 11, unit), stone);
    canvas.drawPath(
      Path()
        ..moveTo(tx - unit, ty - unit * 5)
        ..lineTo(tx + unit * 5, ty - unit * 7.4)
        ..lineTo(tx + unit * 11, ty - unit * 5)
        ..close(),
      stone,
    );

    // Chiparoși.
    for (final (fx, size) in const [(0.56, 1.0), (0.62, 0.7), (0.93, 0.9)]) {
      final base = Offset(w * fx, h * 0.76);
      canvas.drawOval(
        Rect.fromCenter(
            center: base - Offset(0, h * 0.11 * size),
            width: h * 0.07 * size,
            height: h * 0.25 * size),
        fill(dark ? const Color(0xFF1B2440) : const Color(0xFF3F6B45)),
      );
    }

    hill(0.83, 0.055, 2.6,
        dark ? const Color(0xFF1F2238) : const Color(0xFF6E9450));
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.dark != dark;
}

/// Spatele ornamentat al cartonașului: romburi și chenar dublu.
class OrnamentPainter extends CustomPainter {
  const OrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = gold.withOpacity(0.22);
    const step = 34.0;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x, 0), Offset(x - size.height, size.height), line);
    }
    canvas.restore();
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = gold;
    for (final inset in const [12.0, 19.0]) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              (Offset.zero & size).deflate(inset), const Radius.circular(14)),
          frame);
    }
  }

  @override
  bool shouldRepaint(OrnamentPainter oldDelegate) => false;
}
