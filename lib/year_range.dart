import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Intervalul de ani din care se trag întrebările. Un capăt gol = fără limită.
class YearRange {
  const YearRange([this.from, this.to]);
  final int? from;
  final int? to;

  static const all = YearRange();

  bool get isAll => from == null && to == null;

  /// Un eveniment pe mai mulți ani intră dacă se suprapune cu intervalul.
  bool contains(YearValue year) {
    var low = from, high = to;
    // Capete scrise invers: le punem în ordine.
    if (low != null && high != null && low > high) {
      (low, high) = (high, low);
    }
    final first = year.years.reduce((a, b) => a < b ? a : b);
    final last = year.years.reduce((a, b) => a > b ? a : b);
    return (low == null || last >= low) && (high == null || first <= high);
  }
}

/// Ce a scris utilizatorul în cele două căsuțe; ține minte între pagini.
class YearRangeInput extends ChangeNotifier {
  final from = TextEditingController();
  final to = TextEditingController();
  bool fromBc = false;
  bool toBc = false;

  YearRange get range => YearRange(_read(from, fromBc), _read(to, toBc));

  static int? _read(TextEditingController c, bool bc) {
    final n = int.tryParse(c.text.trim());
    return n == null ? null : (bc ? -n : n);
  }

  void changed() => notifyListeners();

  void clear() {
    from.clear();
    to.clear();
    fromBc = false;
    toBc = false;
    notifyListeners();
  }

  @override
  void dispose() {
    from.dispose();
    to.dispose();
    super.dispose();
  }
}

/// Cele două căsuțe „de la” și „până la”, fiecare cu î.Hr.
class YearRangeFields extends StatelessWidget {
  const YearRangeFields(this.input, {super.key});
  final YearRangeInput input;

  Widget _field(String label, TextEditingController controller, bool bc,
          ValueChanged<bool> setBc) =>
      Expanded(
        child: Column(children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            textAlign: TextAlign.center,
            decoration: InputDecoration(
                labelText: label, border: const OutlineInputBorder()),
            onChanged: (_) => input.changed(),
          ),
          const SizedBox(height: 4),
          FilterChip(
            label: const Text('î.Hr.'),
            selected: bc,
            onSelected: setBc,
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: input,
        builder: (_, __) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _field('De la anul', input.from, input.fromBc, (v) {
              input.fromBc = v;
              input.changed();
            }),
            const SizedBox(width: 12),
            _field('Până la anul', input.to, input.toBc, (v) {
              input.toBc = v;
              input.changed();
            }),
          ]),
          if (!input.range.isAll)
            TextButton.icon(
              onPressed: input.clear,
              icon: const Icon(Icons.close),
              label: const Text('Toți anii'),
            ),
        ]),
      );
}
