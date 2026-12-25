import 'package:flutter/material.dart' hide Page;

import '../art.dart';
import '../models.dart';
import '../store.dart';
import '../ui.dart';

/// Toate entry-urile: căutare, filtrare, adăugare și editare.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.store});
  final Store store;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  Set<String> _domains = {};

  Store get _store => widget.store;

  void _edit([Entry? entry]) => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => EntryEditor(store: _store, entry: entry)));

  @override
  Widget build(BuildContext context) => Backdrop(
          child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Cronica'), actions: [
          IconButton(
            tooltip: 'Domenii',
            icon: const Icon(Icons.label_outline),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                    builder: (_) => DomainsScreen(store: _store))),
          ),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _edit,
          icon: const Icon(Icons.add),
          label: const Text('Entry nou'),
        ),
        body: Page(
          child: ListenableBuilder(
            listenable: _store,
            builder: (_, __) {
              final q = _query.toLowerCase();
              final list = _store
                  .entriesIn(_domains)
                  .where((e) =>
                      q.isEmpty ||
                      '${e.year.label} ${e.description} ${e.details}'
                          .toLowerCase()
                          .contains(q))
                  .toList();
              return Column(children: [
                TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Caută în ${list.length} entry-uri',
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final d in _store.domains)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(d.name),
                            selected: _domains.contains(d.id),
                            onSelected: (on) => setState(() => _domains = on
                                ? {..._domains, d.id}
                                : ({..._domains}..remove(d.id))),
                          ),
                        ),
                    ]),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _TimelineRow(
                      entry: list[i],
                      firstOfYear: i == 0 ||
                          list[i - 1].year.label != list[i].year.label,
                      onTap: () => _edit(list[i]),
                    ),
                  ),
                ),
              ]);
            },
          ),
        ),
      ));
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.firstOfYear,
    required this.onTap,
  });

  final Entry entry;
  final bool firstOfYear;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = domainColor(entry.domains.isEmpty ? '' : entry.domains.first);
    return InkWell(
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 104,
            child: firstOfYear
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topRight,
                      child: Text(entry.year.label,
                          style: serif.copyWith(fontSize: 17, color: color)),
                    ),
                  )
                : null,
          ),
          SizedBox(
            width: 34,
            child: Stack(alignment: Alignment.topCenter, children: [
              Positioned.fill(
                  child: Center(
                      child:
                          Container(width: 3, color: gold.withOpacity(0.5)))),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: CircleAvatar(
                    radius: firstOfYear ? 8 : 5, backgroundColor: color),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(entry.day.isEmpty
                  ? entry.description
                  : '${entry.day}: ${entry.description}'),
            ),
          ),
        ]),
      ),
    );
  }
}

class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key, required this.store, this.entry});
  final Store store;
  final Entry? entry;

  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  final _form = GlobalKey<FormState>();
  late final Entry? _old = widget.entry;
  late final _year = TextEditingController(
      text: _old?.year.years
              .map((y) => y.abs())
              .join(_old.year.isRange ? '-' : '/') ??
          '');
  late final _day = TextEditingController(text: _old?.day);
  late final _description = TextEditingController(text: _old?.description);
  late final _details = TextEditingController(text: _old?.details);
  late bool _bc = (_old?.year.start ?? 0) < 0;
  late bool _approx = _old?.year.approx ?? false;
  late final Set<String> _domains = {...?_old?.domains};

  static final _yearFormat = RegExp(r'^\s*\d{1,4}(\s*[-–/]\s*\d{1,4})?\s*$');

  @override
  void dispose() {
    _year.dispose();
    _day.dispose();
    _description.dispose();
    _details.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final numbers = RegExp(r'\d+')
        .allMatches(_year.text)
        .map((m) => int.parse(m.group(0)!) * (_bc ? -1 : 1))
        .toList();
    widget.store.saveEntry(Entry(
      id: _old?.id ?? widget.store.newId(),
      year: YearValue(numbers,
          isRange: numbers.length > 1 && !_year.text.contains('/'),
          approx: _approx),
      day: _day.text.trim(),
      description: _description.text.trim(),
      details: _details.text.trim(),
      domains: _domains.toList(),
    ));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ștergi entry-ul?'),
        content: Text(_old!.description),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Renunță')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Șterge')),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    widget.store.deleteEntry(_old!.id);
    Navigator.pop(context);
  }

  InputDecoration _label(String s) =>
      InputDecoration(labelText: s, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) => Backdrop(
          child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_old == null ? 'Entry nou' : 'Editează'),
          actions: [
            if (_old != null)
              IconButton(
                  tooltip: 'Șterge',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _delete),
          ],
        ),
        body: Page(
          child: Form(
            key: _form,
            child: ListView(children: [
              TextFormField(
                controller: _year,
                decoration: _label('An (ex. 1646, 685-695, 76/74)'),
                validator: (v) => _yearFormat.hasMatch(v ?? '')
                    ? null
                    : 'Scrie un an sau doi ani',
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                FilterChip(
                    label: const Text('î.Hr.'),
                    selected: _bc,
                    onSelected: (v) => setState(() => _bc = v)),
                FilterChip(
                    label: const Text('aproximativ'),
                    selected: _approx,
                    onSelected: (v) => setState(() => _approx = v)),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _day,
                  decoration: _label('Ziua / luna (opțional)')),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: _label('Descriere'),
                minLines: 2,
                maxLines: 6,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Scrie o descriere' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                  controller: _details,
                  decoration: _label('Detalii (opțional)'),
                  minLines: 3,
                  maxLines: 10),
              const SizedBox(height: 12),
              const Text('Domenii'),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final d in widget.store.domains)
                  FilterChip(
                    label: Text(d.name),
                    selected: _domains.contains(d.id),
                    onSelected: (on) => setState(
                        () => on ? _domains.add(d.id) : _domains.remove(d.id)),
                  ),
              ]),
              const SizedBox(height: 20),
              FilledButton(onPressed: _save, child: const Text('Salvează')),
            ]),
          ),
        ),
      ));
}

class DomainsScreen extends StatelessWidget {
  const DomainsScreen({super.key, required this.store});
  final Store store;

  Future<void> _edit(BuildContext context, [Domain? domain]) async {
    var name = domain?.name ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(domain == null ? 'Domeniu nou' : 'Redenumește'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (v) => name = v,
          onFieldSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Renunță')),
          FilledButton(
              onPressed: () => Navigator.pop(c, name),
              child: const Text('Salvează')),
        ],
      ),
    );
    final clean = result?.trim() ?? '';
    if (clean.isEmpty) return;
    store.saveDomain(Domain(domain?.id ?? store.newId(), clean));
  }

  Future<void> _delete(BuildContext context, Domain d) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Ștergi domeniul „${d.name}”?'),
        content: const Text('Entry-urile din el rămân în bibliotecă.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Renunță')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Șterge')),
        ],
      ),
    );
    if (sure == true) store.deleteDomain(d.id);
  }

  @override
  Widget build(BuildContext context) => Backdrop(
          child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Domenii')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: const Text('Domeniu nou'),
        ),
        body: Page(
          child: ListenableBuilder(
            listenable: store,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.only(bottom: 80),
              children: [
                for (final d in store.domains)
                  Card(
                    child: ListTile(
                      title: Text(d.name),
                      subtitle:
                          Text('${store.entriesIn({d.id}).length} entry-uri'),
                      // "Pravile" trebuie să existe mereu.
                      trailing: d.id == 'pr'
                          ? const Icon(Icons.lock_outline)
                          : Row(mainAxisSize: MainAxisSize.min, children: [
                              IconButton(
                                  tooltip: 'Redenumește',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _edit(context, d)),
                              IconButton(
                                  tooltip: 'Șterge',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _delete(context, d)),
                            ]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ));
}
