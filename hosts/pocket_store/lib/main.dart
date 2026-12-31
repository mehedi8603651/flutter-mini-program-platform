import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'program_view.dart';

const ink = Color(0xff153b33),
    paper = Color(0xfff6f7f2),
    lime = Color(0xffe4fa99);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(PocketStore(prefs, await storeCaches()));
}

class PocketStore extends StatelessWidget {
  const PocketStore(
    this.prefs,
    this.cache, {
    super.key,
    this.load = fetchCatalog,
  });
  final SharedPreferences prefs;
  final MiniProgramCacheBundle cache;
  final Future<String> Function() load;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Pocket Store',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        surface: paper,
      ),
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        centerTitle: true,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: lime,
      ),
    ),
    home: StoreHome(this),
  );
}

class StoreHome extends StatefulWidget {
  const StoreHome(this.store, {super.key});
  final PocketStore store;
  @override
  State<StoreHome> createState() => _StoreHomeState();
}

class _StoreHomeState extends State<StoreHome> with WidgetsBindingObserver {
  SharedPreferences get prefs => widget.store.prefs;
  late final favorites = (prefs.getStringList('favorites') ?? []).toSet();
  late final recent = prefs.getStringList('recent') ?? <String>[];
  late bool developer = prefs.getBool('developer') ?? false;
  List<Listing> items = [];
  bool busy = false, offline = false;
  int tab = 0;
  final search = TextEditingController();
  DateTime? lastCheck;
  StorePack? _pack;
  void _discardPack() {
    _pack?.close();
    _pack = null;
  }

  @override
  void didHaveMemoryPressure() => _discardPack();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    try {
      items = parseCatalog(prefs.getString('catalog') ?? '');
    } on FormatException {
      items = [];
    }
    unawaited(refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _discardPack();
    if (state == AppLifecycleState.resumed &&
        (lastCheck == null ||
            DateTime.now().difference(lastCheck!) >
                const Duration(minutes: 5))) {
      unawaited(refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _discardPack();
    search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final raw = await widget.store.load();
      final result = parseCatalog(raw);
      if (!mounted) return;
      setState(() {
        items = result;
        offline = false;
        lastCheck = DateTime.now();
      });
      _discardPack();
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        final target =
            result.where((app) => app.id == recent.firstOrNull).firstOrNull ??
            result.first;
        if (target.bundle &&
            prefs.getString('seen.${target.id}') != target.version) {
          final pack = _pack = StorePack(target);
          unawaited(pack.result.then<void>((_) {}));
        }
      }
      await prefs.setString('catalog', raw);
    } on Exception {
      if (mounted) setState(() => offline = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void open(Listing app) {
    setState(() {
      recent.remove(app.id);
      recent.insert(0, app.id);
      if (recent.length > 12) recent.removeLast();
    });
    unawaited(prefs.setStringList('recent', recent));
    unawaited(prefs.setString('seen.${app.id}', app.version));
    final pack = identical(_pack?.item, app) ? _pack : null;
    if (pack == null) _discardPack();
    _pack = null;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            ProgramView(app, widget.store.cache, developer, pack: pack),
      ),
    );
  }

  void save(Listing app) {
    setState(() {
      if (!favorites.add(app.id)) favorites.remove(app.id);
    });
    unawaited(prefs.setStringList('favorites', favorites.toList()));
  }

  (Color, IconData) icon(String id) => switch (id) {
    'pocket_market' => (lime, Icons.shopping_bag_outlined),
    'widget_gallery' => (const Color(0xffdcd6ff), Icons.widgets_outlined),
    'latex_demo' => (const Color(0xffffdfbf), Icons.functions),
    'performance_lab' => (const Color(0xffbfe6ef), Icons.speed),
    _ => (const Color(0xffe2e8e2), Icons.apps),
  };
  Widget tile(Listing item) {
    final (color, glyph) = icon(item.id);
    final seen = prefs.getString('seen.${item.id}');
    final saved = favorites.contains(item.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 17, 6, 17),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Icon(glyph, size: 27, color: ink),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.summary,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xff596a64),
                        ),
                      ),
                      if (developer || seen != null && seen != item.version)
                        Text(
                          '${seen != null && seen != item.version ? "Updated · " : ""}v${item.version}',
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '${saved ? "Unsave" : "Save"} ${item.title}',
                  icon: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_border,
                    color: ink,
                  ),
                  onPressed: () => save(item),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget feature(Listing app) => Material(
    color: ink,
    borderRadius: BorderRadius.circular(26),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => open(app),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FEATURED  /  SHOP',
                    style: TextStyle(
                      color: lime,
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.title,
                    style: const TextStyle(
                      fontSize: 26,
                      letterSpacing: -.8,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: lime,
                      foregroundColor: ink,
                    ),
                    onPressed: () => open(app),
                    icon: const Icon(Icons.arrow_outward, size: 18),
                    label: const Text('Open shop'),
                  ),
                ],
              ),
            ),
            Transform.rotate(
              angle: .18,
              child: const Icon(
                Icons.local_mall_rounded,
                size: 82,
                color: lime,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final query = search.text.trim().toLowerCase();
    final visible = items
        .where(
          (e) =>
              (tab != 1 || favorites.contains(e.id)) &&
              (tab != 2 || recent.contains(e.id)) &&
              '${e.title} ${e.summary}'.toLowerCase().contains(query),
        )
        .toList();
    if (tab == 2) {
      visible.sort(
        (x, y) => recent.indexOf(x.id).compareTo(recent.indexOf(y.id)),
      );
    }
    final shop = items.where((e) => e.id == 'pocket_market').firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ['Pocket Store', 'Saved', 'Recent', 'Settings'][tab],
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: ink,
                            fontSize: 30,
                            letterSpacing: -1,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh catalog',
                        onPressed: busy ? null : refresh,
                        icon: const Icon(Icons.refresh_rounded, color: ink),
                      ),
                    ],
                  ),
                  if (busy) const LinearProgressIndicator(minHeight: 2),
                  if (offline)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        items.isEmpty
                            ? 'Store unavailable'
                            : 'Using the saved catalog',
                      ),
                      subtitle: const Text('Check your internet connection.'),
                      trailing: TextButton(
                        onPressed: refresh,
                        child: const Text('Retry'),
                      ),
                    ),
                  if (tab == 3) ...[
                    SwitchListTile(
                      title: const Text('Developer mode'),
                      subtitle: const Text(
                        'Show versions, launch timings and network reload.',
                      ),
                      value: developer,
                      onChanged: (v) {
                        setState(() => developer = v);
                        prefs.setBool('developer', v);
                      },
                    ),
                    ListTile(
                      title: const Text('Clear recent list'),
                      onTap: () {
                        setState(recent.clear);
                        prefs.remove('recent');
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Recent list cleared')),
                        );
                      },
                    ),
                    const ListTile(
                      title: Text('Android test build'),
                      subtitle: Text(
                        'All purchases are simulated. Camera, QR and approximate location are optional in Widget Gallery.',
                      ),
                    ),
                    if (developer) const SelectableText(site),
                  ] else ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search mini programs',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (tab == 0 && query.isEmpty && shop != null) ...[
                      feature(shop),
                      const SizedBox(height: 24),
                    ],
                    if (tab == 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          query.isEmpty
                              ? 'All mini programs'
                              : 'Search results',
                          style: const TextStyle(
                            color: ink,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    for (final item in visible) tile(item),
                    if (!busy && visible.isEmpty && !offline)
                      Text(
                        query.isNotEmpty
                            ? 'No matches'
                            : tab == 1
                            ? 'Tap a bookmark to save a mini program.'
                            : 'Open a mini program to see it here.',
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() {
          tab = index;
          search.clear();
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Discover',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            label: 'Saved',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Recent'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}
