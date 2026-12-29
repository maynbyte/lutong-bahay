import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'book.dart';

part 'detail.dart';
part 'editor.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _Bootstrap();
}

class _Bootstrap extends State<Bootstrap> {
  late Future<Book> task = Book.open();
  @override
  Widget build(BuildContext context) => FutureBuilder<Book>(
    future: task,
    builder: (context, s) {
      if (s.hasData) return Kitchen(s.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: s.hasError
                ? FilledButton(
                    onPressed: () => setState(() => task = Book.open()),
                    child: const Text('Could not open cookbook. Retry'),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

const clay = Color(0xffc34511);
const cream = Color(0xfffff9f1);
const ink = Color(0xff442518);
const green = Color(0xff337149);
String timeOf(int minutes) => minutes < 60
    ? '$minutes min'
    : "${minutes ~/ 60} hr${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}";
Color accent(BuildContext c) => Theme.of(c).colorScheme.primary;
TextStyle title(double size) => TextStyle(
  fontFamily: 'serif',
  fontSize: size,
  height: 1.14,
  fontWeight: FontWeight.w800,
  letterSpacing: -.6,
);
Widget gap([double size = 16]) => SizedBox(height: size, width: size);
void message(BuildContext c, String text) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}

Future<bool> confirm(
  BuildContext c,
  String question,
  String detail,
  String action,
) async =>
    await showDialog<bool>(
      context: c,
      builder: (c) => AlertDialog(
        title: Text(question),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
Future<bool> protect(BuildContext context, Future<void> Function() fn) async {
  try {
    await fn();
    return true;
  } catch (e) {
    if (context.mounted)
      message(
        context,
        e is PlatformException
            ? e.message ?? 'Storage error'
            : 'Could not complete that action. Check your file or storage.',
      );
    return false;
  }
}

class Kitchen extends StatelessWidget {
  final Book book;
  const Kitchen(this.book, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: book,
    builder: (c, _) {
      final dark = book.dark;
      final colors =
          ColorScheme.fromSeed(
            seedColor: clay,
            brightness: dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: dark ? const Color(0xffffad80) : clay,
            onPrimary: dark ? ink : Colors.white,
            surface: dark ? const Color(0xff211a17) : cream,
            onSurface: dark ? cream : ink,
          );
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lutong Bahay',
        theme: ThemeData(
          colorScheme: colors,
          scaffoldBackgroundColor: colors.surface,
          appBarTheme: AppBarTheme(
            backgroundColor: colors.surface,
            surfaceTintColor: Colors.transparent,
            foregroundColor: colors.onSurface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: dark ? Colors.white10 : Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(50, 52),
              textStyle: const TextStyle(
                fontFamily: "Roboto",
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        home: Browse(book),
      );
    },
  );
}

class Photo extends StatelessWidget {
  final Dish dish;
  const Photo(this.dish, {super.key});
  @override
  Widget build(BuildContext c) {
    Widget fallback() => ColoredBox(
      color: Theme.of(c).colorScheme.secondaryContainer,
      child: Center(
        child: Icon(Icons.soup_kitchen_outlined, size: 52, color: accent(c)),
      ),
    );
    if (!dish.mine)
      return Image.asset(
        'assets/photos/${dish.id}.webp',
        fit: BoxFit.cover,
        errorBuilder: (_, e, s) => fallback(),
      );
    if (dish.image == null) return fallback();
    return Image.memory(
      dish.image!,
      fit: BoxFit.cover,
      cacheWidth: 700,
      errorBuilder: (_, e, s) => fallback(),
    );
  }
}

class Heart extends StatelessWidget {
  final Book book;
  final Dish d;
  const Heart(this.book, this.d, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: book,
    builder: (c, _) {
      final yes = book.saved.contains(d.id);
      return IconButton.filledTonal(
        style: IconButton.styleFrom(
          backgroundColor: cream,
          foregroundColor: yes ? clay : ink,
        ),
        tooltip: yes ? 'Remove from saved' : 'Save to favorites',
        onPressed: () => protect(
          c,
          () => book.change(() {
            if (yes) {
              book.saved.remove(d.id);
            } else {
              book.saved.add(d.id);
            }
          }),
        ),
        icon: Icon(yes ? Icons.favorite : Icons.favorite_border),
      );
    },
  );
}

class Browse extends StatefulWidget {
  final Book book;
  const Browse(this.book, {super.key});
  @override
  State<Browse> createState() => _Browse();
}

class _Browse extends State<Browse> {
  Book get b => widget.book;
  int tab = 0;
  String? cuisine, group, region;
  final search = TextEditingController();
  final scroll = ScrollController();
  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void reset(int i, {String? filter}) {
    FocusScope.of(context).unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      tab = i;
      cuisine = filter;
      group = null;
      region = null;
      search.clear();
    });
  }

  void open(Dish d) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => Detail(b, d)));
  }

  Future<void> settings(String v) async {
    if (v == 'dark') {
      await protect(context, () => b.change(() => b.dark = !b.dark));
      return;
    }
    if (v == 'about') {
      showAboutDialog(
        context: context,
        applicationName: 'Lutong Bahay',
        applicationVersion: '1.0',
        children: [
          const Text(
            'Built for offline use. Photos are AI illustrations. Source verified means a published reference was checked for the dish. The home versions, timing estimates and serving adjustments are not kitchen-tested. Personal recipes stay on this device. Export a backup before uninstalling.',
          ),
        ],
      );
      return;
    }
    await protect(context, () async {
      if (v == 'export') {
        final done = await local.invokeMethod<bool>('export', b.encode());
        if (done == true && mounted)
          message(context, 'Backup saved with personal recipes and favorites.');
      } else {
        final raw = await local.invokeMethod<String>('import');
        if (raw == null || !mounted) return;
        final test = Book(b.included)..parse(raw);
        if (!await confirm(
              context,
              'Restore backup?',
              'Replace your personal collection with ${test.own.length} recipes and ${test.saved.length} favorites? Built-in recipes stay intact.',
              'Restore',
            ) ||
            !mounted)
          return;
        await b.change(() => b.parse(raw));
        if (mounted) {
          reset(3);
          message(context, 'Collection restored.');
        }
      }
    });
  }

  Widget tile(Dish d, {String? label, int? count}) {
    final category = label != null;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => category ? reset(1, filter: label) : open(d),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Photo(d),
                  if (!category)
                    Positioned(top: 3, right: 3, child: Heart(b, d)),
                ],
              ),
            ),
          ),
          gap(7),
          Text(
            label ?? d.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          gap(4),
          Text(
            category
                ? '$count recipes'
                : '${timeOf(d.minutes)} · ${d.mine ? "My recipe" : d.group}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget hero(Dish d) => InkWell(
    onTap: () => open(d),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(
        aspectRatio: 1.6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Photo(d),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black87],
                  stops: [.32, 1],
                ),
              ),
            ),
            Positioned(top: 9, right: 9, child: Heart(b, d)),
            Positioned(
              left: 20,
              bottom: 18,
              right: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      d.name,
                      style: title(30).copyWith(color: Colors.white),
                    ),
                  ),
                  gap(5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 16,
                          color: Colors.white,
                        ),
                        gap(6),
                        Text(
                          '${timeOf(d.minutes)}  •  ${d.serves} servings',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget filter(
    String caption,
    String? selected,
    Iterable<String> values,
    ValueChanged<String?> apply,
  ) => PopupMenuButton<String>(
    tooltip: caption,
    onSelected: (value) => setState(() => apply(value.isEmpty ? null : value)),
    itemBuilder: (_) => [
      PopupMenuItem(value: '', child: Text('All ${caption.toLowerCase()}')),
      for (final v in values.toSet().toList()..sort())
        PopupMenuItem(value: v, child: Text(v)),
    ],
    child: Chip(
      label: Text(selected ?? caption),
      avatar: const Icon(Icons.expand_more, size: 18),
      backgroundColor: selected == null
          ? null
          : Theme.of(context).colorScheme.primaryContainer,
    ),
  );
  @override
  Widget build(BuildContext c) {
    final all = b.all;
    final words = search.text.toLowerCase().trim().split(RegExp(r'[ ,]+'));
    final landing =
        tab == 0 && search.text.isEmpty && group == null && region == null;
    final categories = tab == 1 && cuisine == null;
    final pool = tab == 3
        ? b.own
        : tab == 2
        ? all.where((d) => b.saved.contains(d.id))
        : tab == 1
        ? all.where((d) => d.cuisine == cuisine)
        : landing
        ? all.where((d) => d.cuisine == 'Filipino')
        : all;
    final list = pool
        .where(
          (d) =>
              (group == null || d.group == group) &&
              (region == null || d.region == region) &&
              words.every(d.index.contains),
        )
        .toList();
    final names = b.cuisines.toList();
    final heading = [
      'Anong ulam?',
      cuisine ?? 'Cuisines',
      'Saved',
      'My recipes',
    ][tab];
    final regions = pool
        .map((e) => e.region)
        .where((e) => e.isNotEmpty)
        .toSet();
    final scale = MediaQuery.textScalerOf(c).scale(16) / 16;
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) reset(tab == 1 && cuisine != null ? 1 : 0);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 18,
          title: Row(
            children: [
              Icon(Icons.soup_kitchen_rounded, size: 31, color: accent(c)),
              gap(9),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Lutong Bahay', style: title(24)),
                ),
              ),
            ],
          ),
          actions: [
            const Tooltip(
              message: 'Available offline',
              child: Icon(
                Icons.offline_pin,
                color: Color(0xff50955a),
                size: 23,
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Settings',
              onSelected: settings,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'dark',
                  child: Text(b.dark ? 'Light mode' : 'Dark mode'),
                ),
                const PopupMenuItem(
                  value: 'export',
                  child: Text('Export backup'),
                ),
                const PopupMenuItem(
                  value: 'import',
                  child: Text('Restore backup'),
                ),
                const PopupMenuItem(
                  value: 'about',
                  child: Text('About & credits'),
                ),
              ],
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: CustomScrollView(
                controller: scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (cuisine != null)
                                BackButton(onPressed: () => reset(1)),
                              Expanded(child: Text(heading, style: title(35))),
                              if (tab == 3)
                                IconButton.filled(
                                  onPressed: () => edit(c, b),
                                  icon: const Icon(Icons.add),
                                  tooltip: 'Add recipe',
                                ),
                            ],
                          ),
                          if (categories) ...[
                            gap(8),
                            Text(
                              'Explore ${all.length} recipes, available offline.',
                            ),
                          ],
                          if (!categories) ...[
                            gap(14),
                            TextField(
                              controller: search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Search recipes or ingredients',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () => setState(search.clear),
                                        icon: const Icon(Icons.close),
                                      ),
                              ),
                            ),
                            if (pool.isNotEmpty)
                              Wrap(
                                spacing: 8,
                                children: [
                                  filter(
                                    'Categories',
                                    group,
                                    pool.map((d) => d.group),
                                    (v) => group = v,
                                  ),
                                  if (regions.isNotEmpty)
                                    filter(
                                      'Regions',
                                      region,
                                      regions,
                                      (v) => region = v,
                                    ),
                                ],
                              ),
                            if (landing) ...[
                              gap(5),
                              hero(list.removeAt(0)),
                              gap(22),
                              Text('Filipino favorites', style: title(25)),
                            ] else if (list.isNotEmpty)
                              Text(
                                '${list.length} recipes',
                                style: Theme.of(c).textTheme.labelLarge,
                              ),
                            if (list.isEmpty) ...[
                              gap(42),
                              Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      tab == 2
                                          ? Icons.favorite_border
                                          : Icons.menu_book_outlined,
                                      size: 52,
                                      color: accent(c),
                                    ),
                                    gap(),
                                    Text(
                                      tab == 3 && b.own.isEmpty
                                          ? 'Keep your family recipes here.'
                                          : tab == 2 && b.saved.isEmpty
                                          ? 'Tap a heart to save a dish.'
                                          : 'No matching recipes.',
                                      textAlign: TextAlign.center,
                                    ),
                                    gap(),
                                    if (tab == 3 && b.own.isEmpty)
                                      FilledButton.icon(
                                        onPressed: () => edit(c, b),
                                        icon: const Icon(Icons.add),
                                        label: const Text('Add recipe'),
                                      )
                                    else
                                      TextButton(
                                        onPressed: () => reset(
                                          tab == 2 && b.saved.isEmpty ? 0 : tab,
                                          filter: cuisine,
                                        ),
                                        child: Text(
                                          tab == 2 && b.saved.isEmpty
                                              ? 'Browse recipes'
                                              : 'Clear filters',
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.sizeOf(c).width > 640
                            ? 3
                            : scale > 1.5
                            ? 1
                            : 2,
                        crossAxisSpacing: 15,
                        mainAxisSpacing: 18,
                        mainAxisExtent:
                            (categories ? 188 : 205) + 80 * (scale - 1),
                      ),
                      itemCount: categories ? names.length : list.length,
                      itemBuilder: (_, i) {
                        if (!categories) return tile(list[i]);
                        final group = all.where((d) => d.cuisine == names[i]);
                        return tile(
                          i == 0
                              ? b.included.firstWhere(
                                  (d) => d.id == 'kare-kare',
                                  orElse: () => group.first,
                                )
                              : group.first,
                          label: names[i],
                          count: group.length,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => reset(i),
          height: 74,
          backgroundColor: Theme.of(c).colorScheme.surface,
          indicatorColor: Theme.of(c).colorScheme.primaryContainer,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.restaurant),
              label: 'Cuisines',
            ),
            NavigationDestination(
              icon: Icon(Icons.favorite_border),
              selectedIcon: Icon(Icons.favorite),
              label: 'Saved',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book),
              label: 'My recipes',
            ),
          ],
        ),
      ),
    );
  }
}
