import 'package:flutter/material.dart';

import 'store.dart';
import 'ui.dart';

/// Panourile pe care utilizatorul le poate recolora.
enum Panel {
  flip('Întoarce cartonașul', Color(0xFFBC3C54)),
  type('Scrie anul', Color(0xFF22877C)),
  order('Cronologia', Color(0xFFCC822E)),
  card('Cartonașul și „Anul zilei”', burgundy),
  nav('Bara de jos', burgundy);

  const Panel(this.label, this.original);
  final String label;
  final Color original;

  Color of(Store store) {
    final value = store.panelColors[name];
    return value == null ? original : Color(value);
  }
}

/// Duce culorile alese până la widgeturile care nu primesc depozitul.
class PanelTheme extends ThemeExtension<PanelTheme> {
  const PanelTheme(this.card);
  final Color card;

  static Color cardOf(BuildContext context) =>
      Theme.of(context).extension<PanelTheme>()?.card ?? burgundy;

  @override
  PanelTheme copyWith({Color? card}) => PanelTheme(card ?? this.card);

  @override
  PanelTheme lerp(PanelTheme? other, double t) =>
      PanelTheme(Color.lerp(card, other?.card, t) ?? card);
}

/// Tema aplicației cu culorile utilizatorului.
ThemeData themeFor(Brightness brightness, Store store) {
  final base = appTheme(brightness);
  final nav = store.panelColors[Panel.nav.name];
  return base.copyWith(
    extensions: [PanelTheme(Panel.card.of(store))],
    navigationBarTheme: nav == null
        ? base.navigationBarTheme
        : base.navigationBarTheme.copyWith(backgroundColor: Color(nav)),
  );
}

const _presets = [
  Color(0xFF7A2233),
  Color(0xFFBC3C54),
  Color(0xFFB8467E),
  Color(0xFF7B4FA0),
  Color(0xFF4A4E9E),
  Color(0xFF2E5EAA),
  Color(0xFF1F7A8C),
  Color(0xFF22877C),
  Color(0xFF2F7D4A),
  Color(0xFF6B7F2A),
  Color(0xFFCC822E),
  Color(0xFFC4572D),
  Color(0xFF7A5A3A),
  Color(0xFF455A64),
  Color(0xFF26262B),
];

// Limita de luminozitate ține textul alb lizibil pe orice culoare aleasă.
const _minLight = 0.12, _maxLight = 0.46;

/// Lista din Setări: un rând pentru fiecare panou.
class ColorSettings extends StatelessWidget {
  const ColorSettings({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Culorile panourilor'),
        for (final panel in Panel.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(panel.label),
            trailing: _Dot(panel.of(store)),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (_) => _Picker(store: store, panel: panel),
            ),
          ),
        if (store.panelColors.isNotEmpty)
          TextButton.icon(
            onPressed: store.resetPanelColors,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Revino la culorile originale'),
          ),
      ]);
}

class _Dot extends StatelessWidget {
  const _Dot(this.color, {this.selected = false});
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
              color: selected ? gold : Colors.white70, width: selected ? 4 : 2),
        ),
        child: selected
            ? const Icon(Icons.check, color: Colors.white, size: 20)
            : null,
      );
}

class _Picker extends StatefulWidget {
  const _Picker({required this.store, required this.panel});
  final Store store;
  final Panel panel;

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSLColor _color = HSLColor.fromColor(widget.panel.of(widget.store));

  Color get _value => _color.toColor();

  void _save() => widget.store.setPanelColor(widget.panel.name, _value.value);

  void _pick(Color c) {
    setState(() => _color = HSLColor.fromColor(c));
    _save();
  }

  Widget _slider(String label, double value, double min, double max,
          HSLColor Function(double) change) =>
      Row(children: [
        SizedBox(width: 90, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: _value,
            label: label,
            onChanged: (v) => setState(() => _color = change(v)),
            // Salvăm doar la ridicarea degetului, nu la fiecare pixel.
            onChangeEnd: (_) => _save(),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: _value, borderRadius: BorderRadius.circular(22)),
              child: Text(widget.panel.label,
                  style: serif.copyWith(fontSize: 20, color: Colors.white)),
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final c in _presets)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _pick(c),
                  child: _Dot(c, selected: c.value == _value.value),
                ),
            ]),
            const SizedBox(height: 12),
            _slider('Nuanță', _color.hue, 0, 360, _color.withHue),
            _slider(
                'Intensitate', _color.saturation, 0, 1, _color.withSaturation),
            _slider('Luminozitate', _color.lightness, _minLight, _maxLight,
                _color.withLightness),
            TextButton(
              onPressed: () {
                widget.store.setPanelColor(widget.panel.name, null);
                setState(
                    () => _color = HSLColor.fromColor(widget.panel.original));
              },
              child: const Text('Culoarea originală'),
            ),
          ]),
        ),
      );
}
