import 'dart:math';

import 'package:flutter/material.dart';

import 'art.dart';
import 'colors.dart';
import 'logic.dart';
import 'models.dart';
import 'store.dart';

const burgundy = Color(0xFF7A2233);
const gold = Color(0xFFC8982E);
const okColor = Color(0xFF2E7D4F);
const badColor = Color(0xFFB23A32);

ThemeData appTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(seedColor: burgundy, brightness: b).copyWith(
    primary: dark ? const Color(0xFFF0B4BC) : burgundy,
    secondary: gold,
    surface: dark ? const Color(0xFF1C1715) : const Color(0xFFF8F1E3),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF2B1E24) : burgundy,
      indicatorColor: gold,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? const Color(0xFF3A1018)
              : Colors.white70)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          color: s.contains(WidgetState.selected) ? gold : Colors.white70)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      titleTextStyle: serif.copyWith(fontSize: 22, color: scheme.onSurface),
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardTheme(
      color: dark ? const Color(0xFF2A221F) : const Color(0xFFFFFCF4),
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
    }),
  );
}

const serif = TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: ['serif'],
  fontWeight: FontWeight.bold,
);

/// Conținut centrat, lizibil și pe un ecran lat de laptop.
class Page extends StatelessWidget {
  const Page({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      );
}

/// Apariție lină, decalată după poziție.
class Appear extends StatelessWidget {
  const Appear({super.key, this.index = 0, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final total = 350 + 70 * index;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(70 * index / total, 1, curve: Curves.easeOutCubic),
      child: child,
      builder: (_, t, c) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 24 * (1 - t)), child: c),
      ),
    );
  }
}

/// Cartonaș care se întoarce în 3D.
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.showBack,
    required this.front,
    required this.back,
    this.onTap,
  });

  final bool showBack;
  final Widget front;
  final Widget back;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: showBack ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeInOutBack,
          builder: (_, t, __) {
            final back_ = t > 0.5;
            final angle = back_ ? (t - 1) * pi : t * pi;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle),
              child:
                  back_ ? Face(child: back) : Face(ornate: true, child: front),
            );
          },
        ),
      );
}

/// Fața de "hrisov" a unui cartonaș, cu chenar auriu.
class Face extends StatelessWidget {
  const Face({super.key, required this.child, this.tint, this.ornate = false});
  final Widget child;
  final Color? tint;
  final bool ornate;

  @override
  Widget build(BuildContext context) => ornate
      ? _cover(context)
      : Card(
          elevation: 6,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: tint?.withOpacity(0.12),
              border: Border.all(color: tint ?? gold, width: 1.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: LayoutBuilder(
              builder: (_, c) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight),
                  child: Center(child: child),
                ),
              ),
            ),
          ),
        );

  Widget _cover(BuildContext context) => Card(
        elevation: 8,
        color: PanelTheme.cardOf(context),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: const OrnamentPainter(),
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: SizedBox.expand(
              child: Center(
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  child: FittedBox(fit: BoxFit.scaleDown, child: child),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Zece segmente care se umplu odată cu nivelul.
class LevelBar extends StatelessWidget {
  const LevelBar(this.level, {super.key});
  final int level;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Nivel $level din $maxLevel',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= maxLevel; i++)
              AnimatedContainer(
                duration: Duration(milliseconds: 250 + 30 * i),
                width: 14,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: i <= level ? gold : gold.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      );
}

/// Scutură conținutul de fiecare dată când [count] crește.
class Shake extends StatelessWidget {
  const Shake({super.key, required this.count, required this.child});
  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: count.toDouble()),
        duration: const Duration(milliseconds: 450),
        child: child,
        builder: (_, v, c) => Transform.translate(
          offset: Offset(sin(v * pi * 6) * 12, 0),
          child: c,
        ),
      );
}

/// Ploaie de confetti, o singură dată, la fiecare cheie nouă.
class Confetti extends StatelessWidget {
  const Confetti({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1100),
          builder: (_, t, __) =>
              CustomPaint(size: Size.infinite, painter: _ConfettiPainter(t)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final r = Random(7);
    const colors = [gold, burgundy, okColor, Color(0xFF3F6E9A)];
    for (var i = 0; i < 70; i++) {
      final angle = -pi / 2 + (r.nextDouble() - 0.5) * 2.4;
      final speed = 180 + r.nextDouble() * 320;
      final x = size.width / 2 + cos(angle) * speed * t;
      final y = size.height * 0.55 + sin(angle) * speed * t + 420 * t * t;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 8 + i);
      canvas.drawRect(
        const Rect.fromLTWH(-4, -2.5, 8, 5),
        Paint()..color = colors[i % colors.length].withOpacity(1 - t),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Etichetele de domenii; set gol înseamnă "toate".
class DomainFilter extends StatelessWidget {
  const DomainFilter({
    super.key,
    required this.domains,
    required this.selected,
    required this.onChanged,
  });

  final List<Domain> domains;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          FilterChip(
            label: const Text('Toate'),
            selected: selected.isEmpty,
            onSelected: (_) => onChanged({}),
          ),
          for (final d in domains)
            FilterChip(
              label: Text(d.name),
              selected: selected.contains(d.id),
              onSelected: (on) => onChanged(
                  on ? {...selected, d.id} : ({...selected}..remove(d.id))),
            ),
        ],
      );
}

/// Evenimentele unui an, cu zi, detalii și domenii.
class EventList extends StatelessWidget {
  const EventList(this.entries, {super.key, required this.store});
  final List<Entry> entries;
  final Store store;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final e in entries) ...[
          if (e != entries.first)
            const Divider(height: 24, color: gold, indent: 60, endIndent: 60),
          if (e.day.isNotEmpty)
            Text(e.day, style: text.labelLarge?.copyWith(color: gold)),
          Text(e.description,
              textAlign: TextAlign.center, style: text.titleMedium),
          if (e.details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(e.details,
                  textAlign: TextAlign.center, style: text.bodyMedium),
            ),
        ],
      ],
    );
  }
}
