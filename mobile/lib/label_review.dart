import 'dart:convert';
import 'product_details.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const _forest = Color(0xFF142D27);
const _paper = Color(0xFFF4F1E8);
const _amber = Color(0xFFB84224);
const _fields = <String, String>{
  'brand': 'Brand',
  'ingredient': 'Active ingredient',
  'concentration': 'Concentration',
  'formulation': 'Formulation',
  'manufacturer': 'Manufacturer',
  'registration_id': 'Registration number',
};

/// Manual transcription is separate from OCR and source verification.
class LabelReviewPage extends StatefulWidget {
  const LabelReviewPage({
    super.key,
    this.client,
    this.initialFields = const {},
    this.extractedText,
  });
  final http.Client? client;
  final Map<String, String> initialFields;
  final String? extractedText;

  @override
  State<LabelReviewPage> createState() => _LabelReviewPageState();
}

class _LabelReviewPageState extends State<LabelReviewPage> {
  final _form = GlobalKey<FormState>();
  final _controllers = {
    for (final key in _fields.keys) key: TextEditingController(),
  };
  late final http.Client _client;
  bool _busy = false;
  int _sequence = 0;
  String? _error;
  String? _validation;
  List<Map<String, dynamic>>? _candidates;
  Map<String, String> _submitted = {};

  @override
  void initState() {
    super.initState();
    _client = widget.client ?? http.Client();
    for (final entry in widget.initialFields.entries) {
      if (_controllers.containsKey(entry.key)) {
        _controllers[entry.key]!.text = entry.value;
      }
    }
  }

  Uri get _endpoint {
    const configured = String.fromEnvironment('AGRISHIELD_API_URL');
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    final base = Uri.parse(
      configured.isNotEmpty ? configured : 'http://$host:8000/api/v1',
    );
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/$'), '')}/products/match',
      query: null,
      fragment: null,
    );
  }

  void _edited(String _) {
    _sequence++;
    setState(() {
      _busy = false;
      _error = null;
      _validation = null;
      _candidates = null;
    });
  }

  Future<void> _compare() async {
    final values = {
      for (final entry in _controllers.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: entry.value.text.trim(),
    };
    if (!_form.currentState!.validate()) return;
    if (values.isEmpty) {
      setState(() => _validation = 'Enter at least one field from your label.');
      return;
    }
    final sequence = ++_sequence;
    setState(() {
      _busy = true;
      _error = null;
      _validation = null;
      _candidates = null;
      _submitted = Map.of(values);
    });
    try {
      final response = await _client
          .post(
            _endpoint,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(values),
          )
          .timeout(const Duration(seconds: 8));
      if (!mounted || sequence != _sequence) return;
      if (response.statusCode != 200) {
        setState(
          () => _error = response.statusCode == 422
              ? 'The service could not accept these fields. Check the text and try again.'
              : 'The catalogue service could not complete this check. Try again.',
        );
        return;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['candidates'] is! List) {
        throw const FormatException('Invalid match response');
      }
      final rawCandidates = decoded['candidates'] as List;
      if (rawCandidates.any((item) => item is! Map<String, dynamic>)) {
        throw const FormatException('Invalid candidate');
      }
      final candidates = rawCandidates
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted || sequence != _sequence) return;
      setState(() => _candidates = candidates);
    } on FormatException {
      if (mounted && sequence == _sequence) {
        setState(
          () => _error =
              'The catalogue returned an unreadable response. Try again.',
        );
      }
    } catch (_) {
      if (mounted && sequence == _sequence) {
        setState(
          () => _error =
              'Could not reach the catalogue. Your label text is still here. Try again.',
        );
      }
    } finally {
      if (mounted && sequence == _sequence) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _sequence++;
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    if (widget.client == null) _client.close();
    super.dispose();
  }

  Widget _note(String title, String body, {bool attention = false}) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: attention ? const Color(0xFFF3EADD) : Colors.white,
          border: Border.all(
            color: attention
                ? const Color(0xFFD8C4A5)
                : const Color(0xFFD5DED3),
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: attention ? _amber : _forest,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(height: 1.5, color: Color(0xFF36443A)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _paper,
    appBar: AppBar(title: const Text('Label check sheet')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            const Text(
              '01 / FROM YOUR LABEL',
              style: TextStyle(
                color: _forest,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your label,\nready to check.',
              style: TextStyle(
                fontSize: 30,
                height: 1.16,
                fontWeight: FontWeight.w700,
                color: _forest,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Check every field against the package. Correct any recognition errors and leave unreadable fields blank. A suggested field is not a verified fact.',
              style: TextStyle(height: 1.5),
            ),
            _note(
              'You stay in control',
              'This step compares the text you confirm with reference records. OCR does not prove package contents. Your entries remain available while you correct this check.',
            ),
            if (widget.extractedText != null &&
                widget.extractedText!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: ExpansionTile(
                  title: const Text('Read the original recognised text'),
                  subtitle: const Text(
                    'Extracted from your photo. Check for errors.',
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(
                        widget.extractedText!,
                        style: const TextStyle(height: 1.6),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Form(
              key: _form,
              child: Column(
                children: [
                  for (final entry in _fields.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: TextFormField(
                        key: ValueKey('label-${entry.key}'),
                        controller: _controllers[entry.key],
                        onChanged: _edited,
                        maxLength: 240,
                        textCapitalization: TextCapitalization.none,
                        decoration: InputDecoration(
                          labelText: entry.value,
                          hintText: entry.key == 'concentration'
                              ? 'As printed, including units'
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          border: const OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: (value) => (value?.trim().length ?? 0) > 240
                            ? 'Use 240 characters or fewer.'
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            if (_validation != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _validation!,
                    style: const TextStyle(color: _amber),
                  ),
                ),
              ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 52),
                backgroundColor: _forest,
              ),
              onPressed: _busy ? null : _compare,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.compare_arrows),
              label: Text(
                _busy ? 'Comparing label fields…' : 'Compare label fields',
              ),
            ),
            if (_error != null) ...[
              Semantics(
                liveRegion: true,
                child: _note('Check not completed', _error!, attention: true),
              ),
              TextButton.icon(
                onPressed: _compare,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
            if (_candidates != null) ...[
              const SizedBox(height: 32),
              const Text(
                '02 / CATALOGUE COMPARISON',
                style: TextStyle(
                  color: _forest,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.3,
                ),
              ),
              if (_candidates!.isEmpty)
                Semantics(
                  liveRegion: true,
                  child: _note(
                    'No matching catalogue records',
                    'No matching record was returned for these fields. Your entries remain above for correction. A missing match can reflect incomplete catalogue coverage; it does not establish whether a package is genuine or suitable.',
                  ),
                ),
              for (final candidate in _candidates!)
                _CandidateSheet(candidate: candidate, submitted: _submitted),
            ],
          ],
        ),
      ),
    ),
  );
}

class _CandidateSheet extends StatelessWidget {
  const _CandidateSheet({required this.candidate, required this.submitted});
  final Map<String, dynamic> candidate;
  final Map<String, String> submitted;

  @override
  Widget build(BuildContext context) {
    final record = candidate['record_fields'] is Map
        ? Map<String, dynamic>.from(candidate['record_fields'] as Map)
        : <String, dynamic>{};
    final conflicts = candidate['conflicts'] is List
        ? candidate['conflicts'] as List
        : const [];
    final missing = candidate['missing_fields'] is List
        ? candidate['missing_fields'] as List
        : const [];
    String? nextField;
    for (final key in _fields.keys) {
      if (conflicts.contains(key) ||
          missing.contains(key) ||
          missing.contains('catalogue:$key')) {
        nextField = key;
        break;
      }
    }
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD5DED3)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${candidate['brand'] ?? 'Candidate record'}',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: _forest,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Human review required',
            style: TextStyle(fontWeight: FontWeight.w700, color: _amber),
          ),
          const SizedBox(height: 8),
          const Text(
            'Text similarity is not verification. Compare the wording below, then open the source record to inspect its evidence and limitations.',
            style: TextStyle(height: 1.5),
          ),
          if (candidate['product_id'] is int)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailsPage(
                      productId: candidate['product_id'] as int,
                    ),
                  ),
                ),
                icon: const Icon(Icons.source_outlined),
                label: const Text('Open source record'),
              ),
            ),
          const SizedBox(height: 16),
          for (final entry in _fields.entries) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.value,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'From your label: ${submitted[entry.key] ?? 'Not entered'}',
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catalogue record: ${record[entry.key] ?? 'Not available'}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    conflicts.contains(entry.key)
                        ? 'Difference to review'
                        : submitted[entry.key] == null
                        ? 'Label field not entered'
                        : record[entry.key] == null
                        ? 'Catalogue field missing'
                        : 'Compare the wording above',
                    style: const TextStyle(
                      color: _amber,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Divider(),
          const SizedBox(height: 10),
          Text(
            nextField == null
                ? 'Next: review the supporting source documents before making a decision.'
                : 'Next field to check: ${_fields[nextField]}. Check the label wording and ask for supporting source information.',
            style: const TextStyle(
              height: 1.5,
              fontWeight: FontWeight.w600,
              color: _forest,
            ),
          ),
        ],
      ),
    );
  }
}
