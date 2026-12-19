import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() => runApp(const AgriShieldApp());

const forest = Color(0xFF173D2A);
const green = Color(0xFF477653);
const sage = Color(0xFFE8EEE5);
const paper = Color(0xFFF8F8F3);
const ink = Color(0xFF1B2820);
const muted = Color(0xFF738077);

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
        surface: paper,
      ),
      fontFamily: 'Roboto',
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
  final search = TextEditingController();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: tab,
        children: [
          HomePage(onSelectTab: (i) => setState(() => tab = i)),
          const SearchPage(),
          const CropsPage(),
          const SavedPage(),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      backgroundColor: Colors.white,
      indicatorColor: sage,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.search_rounded),
          label: 'Search',
        ),
        NavigationDestination(icon: Icon(Icons.grass_outlined), label: 'Crops'),
        NavigationDestination(
          icon: Icon(Icons.bookmark_border_rounded),
          label: 'Saved',
        ),
      ],
    ),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onSelectTab});
  final ValueChanged<int> onSelectTab;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
    children: [
      Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: forest,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.eco_rounded, color: Colors.white),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AgriShield',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: forest,
                  ),
                ),
                Text(
                  'Understand. Verify. Decide.',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
            icon: const Icon(Icons.tune_rounded, color: forest),
          ),
        ],
      ),
      const SizedBox(height: 28),
      const Text('Good morning,', style: TextStyle(color: muted, fontSize: 15)),
      const Text(
        'Let’s check it together.',
        style: TextStyle(
          color: ink,
          fontSize: 27,
          height: 1.2,
          fontWeight: FontWeight.w700,
          letterSpacing: -.5,
        ),
      ),
      const SizedBox(height: 20),
      const MotionIn(child: ScanCard()),
      const SizedBox(height: 15),
      Row(
        children: [
          Expanded(
            child: MotionIn(
              child: ActionCard(
                icon: Icons.search_rounded,
                title: 'Search pesticide',
                subtitle: 'Look up a product',
                onTap: () => onSelectTab(1),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MotionIn(
              child: ActionCard(
                icon: Icons.grass_rounded,
                title: 'Explore crops',
                subtitle: 'Browse crop records',
                onTap: () => onSelectTab(2),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 27),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Explore by crop',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          TextButton(
            onPressed: () => onSelectTab(2),
            child: const Text('See all'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 145,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: const [
            CropTile(
              name: 'Rice',
              sub: 'धान • भात',
              color: Color(0xFFE9EBDD),
              icon: Icons.grass_rounded,
            ),
            CropTile(
              name: 'Cotton',
              sub: 'कपास • कापूस',
              color: Color(0xFFF0E9DD),
              icon: Icons.spa_rounded,
            ),
            CropTile(
              name: 'Tomato',
              sub: 'टमाटर • टोमॅटो',
              color: Color(0xFFF3E4DD),
              icon: Icons.local_florist_rounded,
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      const Text(
        'A clearer way to verify',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: ink),
      ),
      const SizedBox(height: 11),
      const InfoStrip(
        icon: Icons.fact_check_outlined,
        title: 'Evidence comes first',
        text:
            'Product details are tied to their sources. Missing information stays clearly marked.',
      ),
    ],
  );
}

class ScanCard extends StatelessWidget {
  const ScanCard({super.key});
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanPage()),
    ),
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: forest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF315B3F),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'LABEL CHECK',
                    style: TextStyle(
                      color: Color(0xFFD8E7D6),
                      fontSize: 10,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Scan a product',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 21,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Read the label. Review every match.',
                  style: TextStyle(color: Color(0xFFD7E4D8), fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Text(
                      'Start scan',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 76,
            height: 92,
            decoration: BoxDecoration(
              color: const Color(0xFF315B3F),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.document_scanner_outlined,
              size: 37,
              color: Color(0xFFE5EFE2),
            ),
          ),
        ],
      ),
    ),
  );
}

class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: sage,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: forest, size: 20),
            ),
            const SizedBox(height: 13),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: muted)),
          ],
        ),
      ),
    ),
  );
}

class CropTile extends StatelessWidget {
  const CropTile({
    super.key,
    required this.name,
    required this.sub,
    required this.color,
    required this.icon,
  });
  final String name, sub;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 130,
    margin: const EdgeInsets.only(right: 11),
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, size: 30, color: forest),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: ink,
                fontSize: 15,
              ),
            ),
            Text(sub, style: const TextStyle(color: muted, fontSize: 11)),
          ],
        ),
      ],
    ),
  );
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

  Uri get apiBase {
    const configured = String.fromEnvironment('AGRISHIELD_API_URL');
    if (configured.isNotEmpty) return Uri.parse(configured);
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    return Uri.parse('http://$host:8000/api/v1');
  }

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
              'This catalogue is being prepared. Search results will show their sources and verification status.',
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
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: sage,
          child: Icon(Icons.science_outlined, color: forest),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${result['brand'] ?? 'Product record'}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                '${result['status'] ?? 'insufficient_evidence'} · source details pending',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: muted),
      ],
    ),
  );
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
          'No verified records found',
          style: TextStyle(fontWeight: FontWeight.w700, color: ink),
        ),
        const SizedBox(height: 5),
        const Text(
          'Try another spelling, or scan the label to review its text.',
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
          label: const Text('Scan a label'),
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
        'Your saved records stay on this device.',
        style: TextStyle(color: muted),
      ),
      SizedBox(height: 28),
      Center(
        child: Column(
          children: [
            Icon(Icons.bookmark_border_rounded, size: 42, color: green),
            SizedBox(height: 12),
            Text(
              'Nothing saved yet',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink),
            ),
            SizedBox(height: 5),
            Text(
              'Verified product records you save will appear here.',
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
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  Uint8List? imageBytes;
  bool selecting = false;

  Future<void> chooseImage(ImageSource source) async {
    setState(() => selecting = true);
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
      );
      if (image != null) imageBytes = await image.readAsBytes();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open the camera or image library. Check device permissions and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => selecting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan a product')),
    body: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 245,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFE6EAE2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: imageBytes != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.memory(imageBytes!, fit: BoxFit.cover),
                      Positioned(
                        left: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Photo selected · not yet read',
                            style: TextStyle(
                              color: forest,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.document_scanner_outlined,
                        size: 48,
                        color: forest,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Place the label in the frame',
                        style: TextStyle(
                          color: forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Photograph front and back for better matching',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: selecting ? null : () => chooseImage(ImageSource.camera),
            icon: selecting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt_outlined),
            label: Text(selecting ? 'Opening camera…' : 'Take a photo'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: selecting
                ? null
                : () => chooseImage(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choose from gallery'),
          ),
          const Spacer(),
          const InfoStrip(
            icon: Icons.verified_user_outlined,
            title: 'A photo cannot prove contents',
            text:
                'Photos stay on this device in this preview. OCR is not configured yet. A photo cannot establish what is inside a package.',
          ),
        ],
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
          subtitle: Text('English · Marathi · हिन्दी'),
        ),
        ListTile(
          leading: Icon(Icons.privacy_tip_outlined, color: forest),
          title: Text('Privacy'),
          subtitle: Text('Scans are not uploaded in this preview'),
        ),
        ListTile(
          leading: Icon(Icons.help_outline_rounded, color: forest),
          title: Text('About verification'),
          subtitle: Text('Source records and uncertainty are shown clearly.'),
        ),
      ],
    ),
  );
}
