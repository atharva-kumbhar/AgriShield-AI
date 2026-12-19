import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const deskInk = Color(0xFF142D27);
const deskPaper = Color(0xFFF4F1E8);
const deskOrange = Color(0xFFB84224);
const identityLabels = <String, String>{
  'brand': 'Brand',
  'ingredient': 'Active ingredient',
  'concentration': 'Concentration',
  'formulation': 'Formulation',
  'manufacturer': 'Manufacturer',
  'registration_id': 'Registration number',
};

Uri catalogueUri(String path) {
  const configured = String.fromEnvironment('AGRISHIELD_API_URL');
  final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : 'localhost';
  final base = Uri.parse(
    configured.isNotEmpty ? configured : 'http://$host:8000/api/v1',
  );
  return base.replace(
    path: '${base.path.replaceFirst(RegExp(r'/$'), '')}$path',
    query: null,
    fragment: null,
  );
}

// Comparison selections last for this app session only; no persistence is claimed.
final comparisonPicks = ValueNotifier<List<Map<String, dynamic>>>([]);

class _RecordLoader extends StatefulWidget {
  const _RecordLoader({required this.path, required this.builder, this.client});
  final String path;
  final Widget Function(Map<String, dynamic>) builder;
  final http.Client? client;
  @override
  State<_RecordLoader> createState() => _RecordLoaderState();
}

class _RecordLoaderState extends State<_RecordLoader> {
  late Future<Map<String, dynamic>> _future;
  late final http.Client _client;
  @override
  void initState() {
    super.initState();
    _client = widget.client ?? http.Client();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final response = await _client
        .get(catalogueUri(widget.path))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) throw Exception('Record unavailable');
    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Invalid record');
    }
    return body;
  }

  @override
  void dispose() {
    if (widget.client == null) _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Could not load this catalogue record. Check the service and try again.',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _future = _load();
              }),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        );
      }
      if (!snapshot.hasData) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        );
      }
      return widget.builder(snapshot.data!);
    },
  );
}

Widget _sectionLabel(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: Text(
    text,
    style: const TextStyle(
      fontWeight: FontWeight.w800,
      letterSpacing: 1,
      fontSize: 12,
      color: deskOrange,
    ),
  ),
);

class CataloguePage extends StatelessWidget {
  const CataloguePage({super.key, this.client});
  final http.Client? client;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: deskPaper,
    appBar: AppBar(
      title: const Text('Source catalogue'),
      actions: [
        IconButton(
          tooltip: 'Compare selected products',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ComparisonPage()),
          ),
          icon: const Icon(Icons.view_week_outlined),
        ),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _sectionLabel('REFERENCE DESK / SOURCE-DOCUMENTED IDENTITIES'),
            const Text(
              'Know the record\nbehind the name.',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: deskInk,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'A small starter collection from official manufacturer pages. These references do not establish package contents, current registration, or suitability for your crop.',
              style: TextStyle(height: 1.5),
            ),
            const SizedBox(height: 24),
            _RecordLoader(
              path: '/catalogue',
              client: client,
              builder: (data) {
                final records = data['products'] is List
                    ? data['products'] as List
                    : const [];
                if (records.isEmpty) {
                  return const Text(
                    'No source records have been imported in this workspace.',
                  );
                }
                return Column(
                  children: [
                    for (final item in records)
                      if (item is Map)
                        _catalogueCard(
                          context,
                          Map<String, dynamic>.from(item),
                        ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
  Widget _catalogueCard(BuildContext context, Map<String, dynamic> record) {
    final fields = record['record_fields'] is Map
        ? record['record_fields'] as Map
        : {};
    final id = record['product_id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          title: Text(
            '${record['brand'] ?? 'Product reference'}',
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: deskInk,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '${fields['ingredient'] ?? 'Ingredient not documented'}\n${fields['concentration'] ?? ''} ${fields['formulation'] ?? ''}',
              style: const TextStyle(height: 1.5),
            ),
          ),
          trailing: const Icon(Icons.arrow_forward),
          onTap: id is int
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ProductDetailsPage(productId: id, client: client),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class ProductDetailsPage extends StatelessWidget {
  const ProductDetailsPage({super.key, required this.productId, this.client});
  final int productId;
  final http.Client? client;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: deskPaper,
    appBar: AppBar(
      title: const Text('Product reference'),
      actions: [
        IconButton(
          tooltip: 'Compare selected products',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ComparisonPage()),
          ),
          icon: const Icon(Icons.view_week_outlined),
        ),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _RecordLoader(
              path: '/products/$productId',
              client: client,
              builder: (data) => _details(context, data),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _details(BuildContext context, Map<String, dynamic> data) {
    final fields = data['record_fields'] is Map
        ? data['record_fields'] as Map
        : {};
    final sources = data['sources'] is List
        ? data['sources'] as List
        : const [];
    final evidence = data['field_evidence'] is List
        ? data['field_evidence'] as List
        : const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('IDENTITY REFERENCE / HUMAN REVIEW REQUIRED'),
        Text(
          '${data['brand'] ?? 'Product record'}',
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            color: deskInk,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          sources.isNotEmpty &&
                  data['source_scope'] == 'manufacturer_product_page'
              ? 'Manufacturer-documented identity. This is a reference to compare with your label, not a verdict about a package.'
              : 'Unreviewed catalogue identity. No manufacturer source has been established for this record.',
          style: const TextStyle(fontSize: 17, height: 1.5),
        ),
        const SizedBox(height: 20),
        ValueListenableBuilder<List<Map<String, dynamic>>>(
          valueListenable: comparisonPicks,
          builder: (context, picks, _) {
            final selected = picks.any(
              (p) => p['product_id'] == data['product_id'],
            );
            return Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    if (selected) {
                      comparisonPicks.value = picks
                          .where((p) => p['product_id'] != data['product_id'])
                          .toList();
                    } else if (picks.length < 2) {
                      comparisonPicks.value = [...picks, Map.of(data)];
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Two products are selected. Remove one in Compare before adding another.',
                          ),
                        ),
                      );
                    }
                  },
                  icon: Icon(selected ? Icons.check : Icons.add),
                  label: Text(
                    selected ? 'Remove from comparison' : 'Add to comparison',
                  ),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ComparisonPage()),
                  ),
                  child: Text('Compare (${picks.length}/2)'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        _sectionLabel('WHAT THE REFERENCE SAYS'),
        for (final field in identityLabels.entries)
          Container(
            key: ValueKey('compare-${field.key}'),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFD8D8CB))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: deskInk,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  '${fields[field.key] ?? 'Not documented in this reference'}',
                  style: const TextStyle(fontSize: 18, height: 1.4),
                ),
                for (final fact in evidence)
                  if (fact is Map &&
                      fact['field_name'] == field.key &&
                      fact['explanation'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${fact['explanation']}',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF4C5D53),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        const SizedBox(height: 28),
        _sectionLabel('SOURCE TRAIL'),
        if (sources.isEmpty)
          const Text('No supporting source is attached to this record.'),
        for (final item in sources)
          if (item is Map)
            SourceReference(source: Map<String, dynamic>.from(item)),
        const SizedBox(height: 24),
        _sectionLabel('WHAT THIS DOES NOT ESTABLISH'),
        const Text(
          'No registration decision, package authenticity, crop suitability, dose, or treatment recommendation is inferred from these identities. Different formulations and concentrations must not be treated as interchangeable.',
          style: TextStyle(height: 1.6),
        ),
        if (data['limitations'] is List)
          for (final item in data['limitations'] as List)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('$item', style: const TextStyle(height: 1.5)),
            ),
      ],
    );
  }
}

class SourceReference extends StatelessWidget {
  const SourceReference({super.key, required this.source});
  final Map<String, dynamic> source;
  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) _copy(context, uri.toString());
    } catch (_) {
      if (context.mounted) _copy(context, uri.toString());
    }
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Source link copied. Open it in your browser.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final raw = '${source['url'] ?? ''}';
    final uri = Uri.tryParse(raw);
    final canOpen =
        uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD8D8CB)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${source['publisher'] ?? 'Source'}',
            style: const TextStyle(fontWeight: FontWeight.w800, color: deskInk),
          ),
          const SizedBox(height: 6),
          Text(
            '${source['title'] ?? 'Product documentation'}',
            style: const TextStyle(fontSize: 17, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            'Retrieved: ${source['retrieved_at'] ?? 'Date not supplied'}',
            style: const TextStyle(fontSize: 12),
          ),
          if (source['notes'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${source['notes']}',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
            ),
          const SizedBox(height: 10),
          SelectableText(
            raw,
            style: const TextStyle(fontSize: 13, color: deskInk),
          ),
          if (canOpen)
            TextButton.icon(
              onPressed: () => _open(context, uri),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Open source'),
            ),
        ],
      ),
    );
  }
}

class ComparisonPage extends StatelessWidget {
  const ComparisonPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: deskPaper,
    appBar: AppBar(title: const Text('Compare references')),
    body: ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: comparisonPicks,
      builder: (context, picks, _) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _sectionLabel('TWO REFERENCES / ONE CLEAR VIEW'),
              const Text(
                'Compare the facts,\nnot the packaging.',
                style: TextStyle(
                  fontSize: 34,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: deskInk,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Selections last for this session. A difference in ingredient or formulation is not a recommendation to substitute one product for another.',
                style: TextStyle(height: 1.5),
              ),
              const SizedBox(height: 20),
              if (picks.length < 2) ...[
                Text(
                  '${picks.length} of 2 selected. Open a product reference and add it to comparison.',
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const CataloguePage()),
                  ),
                  child: const Text('Browse source catalogue'),
                ),
              ],
              for (final record in picks)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${record['brand']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: IconButton(
                    tooltip: 'Remove ${record['brand']} from comparison',
                    icon: const Icon(Icons.close),
                    onPressed: () => comparisonPicks.value = picks
                        .where((p) => p['product_id'] != record['product_id'])
                        .toList(),
                  ),
                ),
              if (picks.length == 2) ...[
                for (final field in identityLabels.entries)
                  Container(
                    key: ValueKey('compare-${field.key}'),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Color(0xFFD8D8CB)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          field.value.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                            color: deskOrange,
                          ),
                        ),
                        const SizedBox(height: 10),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final cells = [
                              for (final record in picks)
                                _comparisonCell(record, field.key),
                            ];
                            return constraints.maxWidth >= 600
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: cells[0]),
                                      const SizedBox(width: 24),
                                      Expanded(child: cells[1]),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      cells[0],
                                      const SizedBox(height: 16),
                                      cells[1],
                                    ],
                                  );
                          },
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                _sectionLabel('FOLLOW THE EVIDENCE'),
                for (final record in picks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${record['brand']}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        for (final source in (record['sources'] as List? ?? []))
                          if (source is Map)
                            SourceReference(
                              source: Map<String, dynamic>.from(source),
                            ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  Widget _comparisonCell(Map<String, dynamic> record, String key) {
    final fields = record['record_fields'] is Map
        ? record['record_fields'] as Map
        : {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${record['brand']}',
          style: const TextStyle(fontSize: 13, color: Color(0xFF4C5D53)),
        ),
        const SizedBox(height: 4),
        Text(
          '${fields[key] ?? 'Not documented'}',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: deskInk,
          ),
        ),
      ],
    );
  }
}
