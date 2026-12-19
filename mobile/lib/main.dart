import 'package:flutter/material.dart';
import 'label_review.dart';
import 'product_details.dart';
import 'package:http_parser/http_parser.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() => runApp(const AgriShieldApp());

const forest = Color(0xFF102D28);
const green = Color(0xFF315E50);
const sage = Color(0xFFE3E8DF);
const paper = Color(0xFFF4F1E9);
const ink = Color(0xFF142A26);
const muted = Color(0xFF4D5D55);
const ember = Color(0xFFB63F25);
const cobalt = Color(0xFF2A4EA0);

Uri agriApiBase() {
  const configured = String.fromEnvironment('AGRISHIELD_API_URL');
  final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : 'localhost';
  return Uri.parse(
    configured.isNotEmpty ? configured : 'http://$host:8000/api/v1',
  );
}

class MotionIn extends StatelessWidget {
  const MotionIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class AgriShieldApp extends StatelessWidget {
  const AgriShieldApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AgriShield AI',
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: forest,
        primary: forest,
        secondary: ember,
        tertiary: cobalt,
        surface: paper,
      ),
      fontFamily: 'Roboto',
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 54),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 54),
          textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
      ),
    ),
    home: const MainShell(),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 920;
    final pages = IndexedStack(
      index: tab,
      children: [
        HomePage(onSelectTab: (i) => setState(() => tab = i)),
        const SearchPage(),
        const CropsPage(),
        ComparisonPage(),
      ],
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  Container(
                    width: 114,
                    decoration: const BoxDecoration(color: forest),
                    child: Column(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 30),
                          child: Icon(
                            Icons.eco_rounded,
                            color: paper,
                            size: 36,
                          ),
                        ),
                        Expanded(
                          child: NavigationRail(
                            backgroundColor: forest,
                            selectedIndex: tab,
                            onDestinationSelected: (i) =>
                                setState(() => tab = i),
                            labelType: NavigationRailLabelType.all,
                            selectedIconTheme: const IconThemeData(
                              color: forest,
                            ),
                            unselectedIconTheme: const IconThemeData(
                              color: Color(0xFFB7C9BE),
                            ),
                            selectedLabelTextStyle: const TextStyle(
                              color: Colors.white,
                            ),
                            unselectedLabelTextStyle: const TextStyle(
                              color: Color(0xFFB7C9BE),
                            ),
                            indicatorColor: const Color(0xFFEACB93),
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.home_outlined),
                                label: Text('Desk'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.search),
                                label: Text('Search'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.grass_outlined),
                                label: Text('Crops'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.compare_arrows),
                                label: Text('Compare'),
                              ),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 26),
                          child: RotatedBox(
                            quarterTurns: 3,
                            child: Text(
                              'FIELD NOTES / AGRISHIELD',
                              style: TextStyle(
                                color: Color(0xFFB7C9BE),
                                letterSpacing: 2,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: pages),
                ],
              )
            : pages,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (i) => setState(() => tab = i),
              backgroundColor: paper,
              indicatorColor: const Color(0xFFEACB93),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Desk',
                ),
                NavigationDestination(
                  icon: Icon(Icons.search),
                  label: 'Search',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grass_outlined),
                  label: 'Crops',
                ),
                NavigationDestination(
                  icon: Icon(Icons.compare_arrows),
                  label: 'Compare',
                ),
              ],
            ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onSelectTab});
  final ValueChanged<int> onSelectTab;

  void openReview(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LabelReviewPage()),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 760;
      return ListView(
        key: const ValueKey('home-scroll'),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? 44 : 22,
                  22,
                  wide ? 44 : 22,
                  36,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: forest,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.eco, color: paper, size: 22),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'AgriShield',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.7,
                              color: forest,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Settings and help',
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SettingsPage(),
                            ),
                          ),
                          icon: const Icon(Icons.tune_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Divider(color: Color(0xFFB7C1B5)),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Container(width: 8, height: 8, color: ember),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Text(
                            'THE FIELD DESK',
                            style: TextStyle(
                              color: forest,
                              fontSize: 12,
                              letterSpacing: 2.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Text(
                          'PACKAGE / 01',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 6, child: _intro(context, true)),
                          const SizedBox(width: 40),
                          const Expanded(flex: 5, child: _ScannerArtwork()),
                        ],
                      )
                    else ...[
                      _intro(context, false),
                      const SizedBox(height: 26),
                      const _ScannerArtwork(),
                    ],
                    const SizedBox(height: 32),
                    const Divider(color: Color(0xFFB7C1B5)),
                    const SizedBox(height: 18),
                    const Text(
                      'FROM PACKAGE TO A CLEARER PICTURE',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (wide)
                      const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _ProcessStep(
                              number: '01',
                              title: 'Read the label',
                              text: 'Extract text from a clear package photo.',
                            ),
                          ),
                          SizedBox(width: 28),
                          Expanded(
                            child: _ProcessStep(
                              number: '02',
                              title: 'Check the wording',
                              text: 'Correct what was read before matching.',
                            ),
                          ),
                          SizedBox(width: 28),
                          Expanded(
                            child: _ProcessStep(
                              number: '03',
                              title: 'Open the evidence',
                              text: 'See source-linked identities and compare.',
                            ),
                          ),
                        ],
                      )
                    else
                      const Column(
                        children: [
                          _ProcessStep(
                            number: '01',
                            title: 'Read the label',
                            text: 'Extract text from a clear package photo.',
                          ),
                          SizedBox(height: 20),
                          _ProcessStep(
                            number: '02',
                            title: 'Check the wording',
                            text: 'Correct what was read before matching.',
                          ),
                          SizedBox(height: 20),
                          _ProcessStep(
                            number: '03',
                            title: 'Open the evidence',
                            text: 'See source-linked identities and compare.',
                          ),
                        ],
                      ),
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: const BoxDecoration(
                        color: forest,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'A reference, not a verdict.',
                            style: TextStyle(
                              color: paper,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'The starter catalogue has limited coverage. A match compares printed identity details; it cannot prove package contents or suitability for your crop.',
                            style: TextStyle(
                              color: Color(0xFFD2DFD4),
                              height: 1.55,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: paper,
                                  side: const BorderSide(
                                    color: Color(0xFF9AAF9F),
                                  ),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CataloguePage(),
                                  ),
                                ),
                                icon: const Icon(Icons.library_books_outlined),
                                label: const Text('Browse source catalogue'),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFEACB93),
                                  minimumSize: const Size(48, 52),
                                ),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ComparisonPage(),
                                  ),
                                ),
                                icon: const Icon(Icons.compare_arrows),
                                label: const Text('Compare products'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.search, color: forest),
                      title: const Text(
                        'Search pesticide',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text('Find a brand or active ingredient'),
                      trailing: const Icon(Icons.arrow_outward),
                      onTap: () => onSelectTab(1),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.grass_outlined, color: forest),
                      title: const Text(
                        'Explore crops',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Crop-use evidence is a separate check',
                      ),
                      trailing: const Icon(Icons.arrow_outward),
                      onTap: () => onSelectTab(2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Widget _intro(BuildContext context, bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Less guesswork.\nMore label.',
        style: TextStyle(
          fontSize: wide ? 66 : 45,
          fontWeight: FontWeight.w900,
          color: forest,
          letterSpacing: wide ? -3.2 : -2,
          height: 1.03,
        ),
      ),
      const SizedBox(height: 20),
      const Text(
        'Turn a package photo into readable details. Review the text, find a candidate, and see where the information comes from.',
        style: TextStyle(fontSize: 17, height: 1.6, color: muted),
      ),
      const SizedBox(height: 24),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: ember,
            foregroundColor: Colors.white,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 17),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScanPage()),
          ),
          icon: const Icon(Icons.document_scanner_outlined),
          label: const Text('Photograph a label'),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 16),
          ),
          onPressed: () => openReview(context),
          icon: const Icon(Icons.edit_note),
          label: const Text('Enter label details'),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Your text is always editable before matching.',
        style: TextStyle(color: muted, fontSize: 12, height: 1.5),
      ),
    ],
  );
}

class _ProcessStep extends StatelessWidget {
  const _ProcessStep({
    required this.number,
    required this.title,
    required this.text,
  });
  final String number, title, text;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        number,
        style: const TextStyle(
          color: ember,
          fontWeight: FontWeight.w800,
          fontSize: 24,
        ),
      ),
      const SizedBox(width: 15),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: forest,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              text,
              style: const TextStyle(color: muted, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ScannerArtwork extends StatelessWidget {
  const _ScannerArtwork();
  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Illustration of a package label on a scanning desk. Not a scan result.',
    image: true,
    child: ExcludeSemantics(
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: AspectRatio(
          aspectRatio: 1.28,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: Color(0xFFCF5538),
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(42),
                bottomLeft: Radius.circular(42),
              ),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: _DeskGridPainter()),
                ),
                const Positioned(
                  left: 22,
                  top: 20,
                  child: Text(
                    'CAPTURE / EXTRACT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.7,
                    ),
                  ),
                ),
                Center(
                  child: Transform.rotate(
                    angle: -.09,
                    child: FractionallySizedBox(
                      widthFactor: .64,
                      heightFactor: .69,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: paper,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .16),
                              offset: const Offset(14, 17),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.eco, color: forest, size: 24),
                                const Spacer(),
                                Container(width: 25, height: 7, color: cobalt),
                              ],
                            ),
                            const Spacer(),
                            const Text(
                              'THE\nLABEL',
                              style: TextStyle(
                                color: forest,
                                fontWeight: FontWeight.w900,
                                fontSize: 24,
                                height: .98,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(height: 4, color: forest),
                            const SizedBox(height: 5),
                            Container(height: 2, width: 85, color: muted),
                            const SizedBox(height: 10),
                            const Text(
                              'COMPOSITION PANEL',
                              style: TextStyle(
                                color: muted,
                                fontSize: 6,
                                letterSpacing: 1,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              height: 2,
                              color: const Color(0xFFB7C1B5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  right: 16,
                  bottom: 17,
                  child: Icon(Icons.north_east, color: paper, size: 30),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _DeskGridPainter extends CustomPainter {
  const _DeskGridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: .16)
      ..strokeWidth = .7;
    for (double x = 20; x < size.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 20; y < size.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final mark = Paint()
      ..color = const Color(0xFFF9DBC6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(30, size.height * .3),
      Offset(30, size.height * .3 + 35),
      mark,
    );
    canvas.drawLine(
      Offset(30, size.height * .3),
      Offset(65, size.height * .3),
      mark,
    );
    canvas.drawLine(
      Offset(size.width - 30, size.height * .7),
      Offset(size.width - 30, size.height * .7 - 35),
      mark,
    );
    canvas.drawLine(
      Offset(size.width - 30, size.height * .7),
      Offset(size.width - 65, size.height * .7),
      mark,
    );
  }

  @override
  bool shouldRepaint(_DeskGridPainter oldDelegate) => false;
}

class InfoStrip extends StatelessWidget {
  const InfoStrip({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });
  final IconData icon;
  final String title, text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: green, size: 20),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ink,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                text,
                style: const TextStyle(color: muted, fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final controller = TextEditingController();
  Timer? debounce;
  bool searching = false;
  bool offline = false;
  int searchSequence = 0;
  List<dynamic> results = [];

  Uri get apiBase => agriApiBase();

  void queueSearch(String value) {
    debounce?.cancel();
    searchSequence++;
    final term = value.trim();
    setState(() {
      results = [];
      searching = false;
      offline = false;
    });
    if (term.isEmpty) return;
    debounce = Timer(
      const Duration(milliseconds: 300),
      () => performSearch(term),
    );
  }

  Future<void> performSearch(String term) async {
    final sequence = ++searchSequence;
    setState(() {
      searching = true;
      offline = false;
    });
    try {
      final uri = apiBase.replace(
        path: '${apiBase.path}/products/search',
        queryParameters: {'q': term},
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) throw Exception('Search failed');
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (!mounted || sequence != searchSequence) return;
      setState(() {
        results = (body['results'] as List<dynamic>? ?? []);
        searching = false;
      });
    } catch (_) {
      if (!mounted || sequence != searchSequence) return;
      setState(() {
        searching = false;
        offline = true;
      });
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
    children: [
      const Text(
        'Search pesticide',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink),
      ),
      const SizedBox(height: 7),
      const Text(
        'Search by brand, ingredient or manufacturer.',
        style: TextStyle(color: muted),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: controller,
        onChanged: queueSearch,
        decoration: InputDecoration(
          hintText: 'e.g. product or ingredient name',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    controller.clear();
                    queueSearch('');
                  },
                  icon: const Icon(Icons.close),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      const SizedBox(height: 24),
      if (controller.text.isEmpty)
        const InfoStrip(
          icon: Icons.info_outline_rounded,
          title: 'Evidence-led search',
          text:
              'Search the small starter catalogue. Open a candidate to inspect its manufacturer sources; coverage is limited.',
        ),
      if (debounce?.isActive ?? false)
        const Text(
          'Waiting for you to finish typing…',
          style: TextStyle(color: muted),
        ),
      if (searching)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      if (offline)
        InfoStrip(
          icon: Icons.wifi_off_rounded,
          title: 'Catalogue is offline',
          text:
              'Your search could not reach AgriShield. Check your connection and try again.',
        ),
      if (offline)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => performSearch(controller.text.trim()),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ),
      if (controller.text.isNotEmpty &&
          !(debounce?.isActive ?? false) &&
          !searching &&
          !offline &&
          results.isEmpty)
        const EmptyResults(),
      if (results.isNotEmpty && !searching)
        for (final result in results)
          ProductResultCard(result: result as Map<String, dynamic>),
    ],
  );
}

class ProductResultCard extends StatelessWidget {
  const ProductResultCard({super.key, required this.result});
  final Map<String, dynamic> result;
  @override
  Widget build(BuildContext context) {
    final id = result['product_id'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFCDD5CA)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: id is int
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProductDetailsPage(productId: id),
                  ),
                )
              : null,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: sage,
                  child: const Icon(Icons.inventory_2_outlined, color: forest),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${result['brand'] ?? 'Candidate record'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: forest,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Candidate identity · review source evidence',
                        style: TextStyle(
                          color: muted,
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                if (id is int)
                  const Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Icon(Icons.arrow_outward, color: forest),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EmptyResults extends StatelessWidget {
  const EmptyResults({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      children: [
        const Icon(Icons.manage_search_rounded, color: muted, size: 34),
        const SizedBox(height: 10),
        const Text(
          'No catalogue matches',
          style: TextStyle(fontWeight: FontWeight.w700, color: ink),
        ),
        const SizedBox(height: 5),
        const Text(
          'Try another spelling or enter details from the label. A missing match is not a verification result.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ScanPage()),
          ),
          icon: const Icon(Icons.document_scanner_outlined),
          label: const Text('Photograph a label'),
        ),
      ],
    ),
  );
}

class CropsPage extends StatelessWidget {
  const CropsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final crops = [
      ('Rice', 'धान • भात', Icons.grass_rounded),
      ('Cotton', 'कपास • कापूस', Icons.spa_rounded),
      ('Soybean', 'सोयाबीन • सोयाबीन', Icons.eco_rounded),
      ('Tomato', 'टमाटर • टोमॅटो', Icons.local_florist_rounded),
    ];
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const Text(
          'Explore crops',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Browse crop records and documented problems.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 19),
        for (final crop in crops)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: sage,
                  child: Icon(crop.$3, color: forest),
                ),
                title: Text(
                  crop.$1,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                subtitle: Text(
                  '${crop.$2}  ·  Records being curated',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: muted),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CropDetail(name: crop.$1)),
                ),
              ),
            ),
          ),
        const SizedBox(height: 12),
        const InfoStrip(
          icon: Icons.rule_rounded,
          title: 'No crop-only recommendations',
          text:
              'A product is shown for a crop only when a source supports the specific crop and target use.',
        ),
      ],
    );
  }
}

class CropDetail extends StatelessWidget {
  const CropDetail({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(name)),
    body: const Padding(padding: EdgeInsets.all(22), child: EmptyCrop()),
  );
}

class EmptyCrop extends StatelessWidget {
  const EmptyCrop({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Crop records',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink),
      ),
      SizedBox(height: 12),
      InfoStrip(
        icon: Icons.source_outlined,
        title: 'Sources under review',
        text:
            'No crop–problem–product links are displayed until supporting records are reviewed.',
      ),
    ],
  );
}

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(22),
    children: const [
      Text(
        'Saved products',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: ink),
      ),
      SizedBox(height: 7),
      Text(
        'Saving records is not available in this preview.',
        style: TextStyle(color: muted),
      ),
      SizedBox(height: 28),
      Center(
        child: Column(
          children: [
            Icon(Icons.bookmark_border_rounded, size: 42, color: green),
            SizedBox(height: 12),
            Text(
              'Saving is coming later',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink),
            ),
            SizedBox(height: 5),
            Text(
              'Local storage is not connected yet. No saved records are shown.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ],
  );
}

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, this.client, this.initialImageBytes});
  final http.Client? client;
  final Uint8List? initialImageBytes;
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  Uint8List? imageBytes;
  late final http.Client client;
  bool selecting = false;
  bool reading = false;
  String language = 'eng';
  String? error;
  String? extractedText;
  Map<String, String> extractedFields = {};
  int sequence = 0;

  @override
  void initState() {
    super.initState();
    imageBytes = widget.initialImageBytes;
    client = widget.client ?? http.Client();
  }

  @override
  void dispose() {
    sequence++;
    if (widget.client == null) client.close();
    super.dispose();
  }

  void _clearExtraction() {
    sequence++;
    error = null;
    extractedText = null;
    extractedFields = {};
  }

  Future<void> chooseImage(ImageSource source) async {
    setState(() {
      selecting = true;
      error = null;
    });
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 95,
      );
      if (image != null) {
        if (await image.length() > 8 * 1024 * 1024) {
          if (mounted) {
            setState(() => error = 'Choose a photo smaller than 8 MB.');
          }
          return;
        }
        final bytes = await image.readAsBytes();
        if (mounted) {
          setState(() {
            imageBytes = bytes;
            _clearExtraction();
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Could not open the camera or photo library. Check permission and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => selecting = false);
    }
  }

  MediaType _imageType(Uint8List bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47) {
      return MediaType('image', 'png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45) {
      return MediaType('image', 'webp');
    }
    return MediaType('image', 'jpeg');
  }

  void _reviewText() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => LabelReviewPage(
        initialFields: extractedFields,
        extractedText: extractedText,
      ),
    ),
  );

  Future<void> readLabel() async {
    final bytes = imageBytes;
    if (bytes == null || reading || selecting) return;
    if (bytes.length > 8 * 1024 * 1024) {
      setState(() => error = 'Choose a photo smaller than 8 MB.');
      return;
    }
    final current = ++sequence;
    setState(() {
      reading = true;
      error = null;
      extractedText = null;
      extractedFields = {};
    });
    try {
      final base = agriApiBase();
      final uri = base.replace(
        path: '${base.path.replaceFirst(RegExp(r'/$'), '')}/scans/ocr',
        query: null,
        fragment: null,
      );
      final type = _imageType(bytes);
      final request = http.MultipartRequest('POST', uri)
        ..fields['language'] = language
        ..files.add(
          http.MultipartFile.fromBytes(
            'file',
            bytes,
            filename: 'label.${type.subtype == 'jpeg' ? 'jpg' : type.subtype}',
            contentType: type,
          ),
        );
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 45));
      if (!mounted || current != sequence) return;
      if (response.statusCode != 200) {
        setState(
          () => error = response.statusCode == 413
              ? 'This image is too large. Choose a smaller, clear photo.'
              : response.statusCode == 415 || response.statusCode == 422
              ? 'Choose a valid JPEG, PNG or WebP photo with readable text.'
              : 'Text reading could not complete. Try again, or enter the label details yourself.',
        );
        return;
      }
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Invalid text response');
      }
      final text = body['extracted_text'] is String
          ? (body['extracted_text'] as String).trim()
          : '';
      if (body['status'] != 'success' || text.isEmpty) {
        setState(
          () => error = body['status'] == 'no_text'
              ? 'No readable text was found. Try a closer photo with less glare, or enter the details yourself.'
              : 'Text reading is unavailable right now. Try again, or enter the label details yourself.',
        );
        return;
      }
      final fields = <String, String>{};
      if (body['fields'] is Map) {
        for (final entry in (body['fields'] as Map).entries) {
          if (const [
                'brand',
                'ingredient',
                'concentration',
                'formulation',
                'manufacturer',
                'registration_id',
              ].contains(entry.key) &&
              entry.value is String) {
            fields[entry.key as String] = (entry.value as String).trim();
          }
        }
      }
      setState(() {
        extractedText = text;
        extractedFields = fields;
        reading = false;
      });
      _reviewText();
    } on TimeoutException {
      if (mounted && current == sequence) {
        setState(
          () => error =
              'Reading took too long. Try a smaller, clearer photo or enter the label details yourself.',
        );
      }
    } catch (_) {
      if (mounted && current == sequence) {
        setState(
          () => error =
              'Could not reach the text-reading service. Your photo is still here. Try again.',
        );
      }
    } finally {
      if (mounted && current == sequence) setState(() => reading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Photograph a label')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 36),
          children: [
            const Text(
              '01 / CAPTURE',
              style: TextStyle(
                color: ember,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'The words matter.\nGet them in focus.',
              style: TextStyle(
                color: forest,
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Choose a clear package or composition-panel photo. Keep the text flat, bright, and free of glare.',
              style: TextStyle(color: muted, fontSize: 16, height: 1.5),
            ),
            const SizedBox(height: 22),
            Container(
              height: 290,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: forest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: imageBytes != null
                  ? Image.memory(
                      imageBytes!,
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Selected package label photo. Review recognized text before matching.',
                      errorBuilder: (_, error, stack) => const Center(
                        child: Text(
                          'Preview unavailable. Choose another image.',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.document_scanner_outlined,
                          size: 58,
                          color: Color(0xFFEACB93),
                        ),
                        SizedBox(height: 18),
                        Text(
                          'No photo selected',
                          style: TextStyle(
                            color: paper,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'JPEG, PNG or WebP · up to 8 MB',
                          style: TextStyle(
                            color: Color(0xFFB7C9BE),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: selecting || reading
                      ? null
                      : () => chooseImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(
                    imageBytes == null ? 'Take a photo' : 'Retake photo',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: selecting || reading
                      ? null
                      : () => chooseImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(
                    imageBytes == null
                        ? 'Choose from gallery'
                        : 'Replace photo',
                  ),
                ),
                if (imageBytes != null)
                  TextButton.icon(
                    onPressed: selecting || reading
                        ? null
                        : () => setState(() {
                            imageBytes = null;
                            _clearExtraction();
                          }),
                    icon: const Icon(Icons.close),
                    label: const Text('Remove photo'),
                  ),
              ],
            ),
            if (selecting)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: language,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Label language'),
              items: const [
                DropdownMenuItem(value: 'eng', child: Text('English')),
                DropdownMenuItem(value: 'hin', child: Text('Hindi')),
                DropdownMenuItem(value: 'mar', child: Text('Marathi')),
                DropdownMenuItem(
                  value: 'eng+hin',
                  child: Text('English + Hindi'),
                ),
                DropdownMenuItem(
                  value: 'eng+mar',
                  child: Text('English + Marathi'),
                ),
              ],
              onChanged: reading
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() {
                          language = value;
                          _clearExtraction();
                        });
                      }
                    },
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ember,
                foregroundColor: Colors.white,
              ),
              onPressed: imageBytes == null || selecting || reading
                  ? null
                  : readLabel,
              icon: reading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.text_snippet_outlined),
              label: Text(reading ? 'Reading the label…' : 'Read label'),
            ),
            const SizedBox(height: 10),
            const Text(
              'Read label sends this photo for text recognition. The photo is not kept in a scan history. You review all extracted text before matching.',
              style: TextStyle(color: muted, fontSize: 12, height: 1.5),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9E8D8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      error!,
                      style: const TextStyle(
                        color: Color(0xFF783523),
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            if (extractedText != null) ...[
              const SizedBox(height: 18),
              const Text(
                'Text extracted · review required',
                style: TextStyle(
                  color: forest,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _reviewText,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Review extracted text'),
              ),
            ],
            const SizedBox(height: 24),
            const Divider(),
            TextButton.icon(
              onPressed: reading || selecting
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LabelReviewPage(),
                      ),
                    ),
              icon: const Icon(Icons.edit_note),
              label: const Text('Enter label details instead'),
            ),
          ],
        ),
      ),
    ),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings & help')),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: const [
        ListTile(
          leading: Icon(Icons.language_rounded, color: forest),
          title: Text('App language'),
          subtitle: Text('English available. Marathi and Hindi are planned.'),
        ),
        ListTile(
          leading: Icon(Icons.privacy_tip_outlined, color: forest),
          title: Text('Privacy'),
          subtitle: Text(
            'Photos are sent for text recognition only when you tap Read label. No scan history is stored.',
          ),
        ),
        ListTile(
          leading: Icon(Icons.help_outline_rounded, color: forest),
          title: Text('About verification'),
          subtitle: Text(
            'Source-linked product identities help comparison. They do not prove what is inside a package.',
          ),
        ),
      ],
    ),
  );
}
