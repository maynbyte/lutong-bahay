import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'book.dart';
import 'recipe_api.dart';

part 'detail.dart';
part 'online.dart';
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
          backgroundColor: cream,
          body: Center(
            child: s.hasError
                ? FilledButton(
                    onPressed: () => setState(() => task = Book.open()),
                    child: const Text('Could not open cookbook. Retry'),
                  )
                : const CircularProgressIndicator(color: clay),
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

class Palette {
  final bool dark;
  final Color bg, card, soft, raised, border, muted;
  final Color accent, accentSoft, onAccent;
  final Color fresh, freshSoft, text;

  const Palette._({
    required this.dark,
    required this.bg,
    required this.card,
    required this.soft,
    required this.raised,
    required this.border,
    required this.muted,
    required this.accent,
    required this.accentSoft,
    required this.onAccent,
    required this.fresh,
    required this.freshSoft,
    required this.text,
  });

  static const light = Palette._(
    dark: false,
    bg: cream,
    card: Colors.white,
    soft: Color(0xfff4ebe1),
    raised: Color(0xffebdace),
    border: Color(0xffe7d8ca),
    muted: Color(0xff775a4c),
    accent: clay,
    accentSoft: Color(0xfffae3d7),
    onAccent: Colors.white,
    fresh: green,
    freshSoft: Color(0xffe3f2e7),
    text: ink,
  );

  static const night = Palette._(
    dark: true,
    bg: Color(0xff1e1714),
    card: Color(0xff29201c),
    soft: Color(0xff342924),
    raised: Color(0xff43352f),
    border: Color(0xff443630),
    muted: Color(0xffbda79b),
    accent: Color(0xffff9e70),
    accentSoft: Color(0xff4a2d20),
    onAccent: ink,
    fresh: Color(0xff7ad397),
    freshSoft: Color(0xff1f3928),
    text: cream,
  );

  static Palette of(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark ? night : light;
}

String timeOf(int minutes) => minutes < 0
    ? 'Unknown'
    : minutes < 60
    ? '$minutes min'
    : "${minutes ~/ 60} hr${minutes % 60 == 0 ? '' : ' ${minutes % 60} min'}";

Color accent(BuildContext c) => Palette.of(c).accent;

TextStyle title(double size) => TextStyle(
  fontFamily: 'serif',
  fontSize: size,
  height: 1.14,
  fontWeight: FontWeight.w800,
  letterSpacing: -.5,
);

Widget gap([double size = 16]) => SizedBox(height: size, width: size);

void message(BuildContext c, String text) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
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
        title: Text(question, style: title(22)),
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
    if (context.mounted) {
      message(
        context,
        e is PlatformException
            ? e.message ?? 'Storage error'
            : 'Could not complete that action. Check your file or storage.',
      );
    }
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
      final p = book.dark ? Palette.night : Palette.light;
      final colors =
          ColorScheme.fromSeed(
            seedColor: clay,
            brightness: book.dark ? Brightness.dark : Brightness.light,
          ).copyWith(
            primary: p.accent,
            onPrimary: p.onAccent,
            primaryContainer: p.accentSoft,
            onPrimaryContainer: p.text,
            surface: p.bg,
            onSurface: p.text,
            surfaceContainerHighest: p.soft,
            outlineVariant: p.border,
          );
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lutong Bahay',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: colors,
          scaffoldBackgroundColor: p.bg,
          dividerColor: p.border,
          appBarTheme: AppBarTheme(
            backgroundColor: p.bg,
            surfaceTintColor: Colors.transparent,
            foregroundColor: p.text,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          cardTheme: CardThemeData(
            color: p.card,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: p.border),
            ),
          ),
          bottomSheetTheme: BottomSheetThemeData(
            backgroundColor: p.card,
            surfaceTintColor: Colors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: p.card,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: p.accent, width: 1.6),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(50, 52),
              textStyle: const TextStyle(
                fontFamily: 'Roboto',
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
    final p = Palette.of(c);
    Widget fallback() => ColoredBox(
      color: p.soft,
      child: Center(
        child: Icon(Icons.soup_kitchen_outlined, size: 48, color: p.accent),
      ),
    );
    if (!dish.mine && !dish.fromWeb) {
      return Image.asset(
        'assets/photos/${dish.id}.webp',
        fit: BoxFit.cover,
        errorBuilder: (_, e, s) => fallback(),
      );
    }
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
  final bool compact;
  const Heart(this.book, this.d, {this.compact = false, super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: book,
    builder: (c, _) {
      final yes = book.saved.contains(d.id);
      return IconButton.filledTonal(
        visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        style: IconButton.styleFrom(
          backgroundColor: cream.withValues(alpha: 0.94),
          foregroundColor: yes ? clay : ink,
          minimumSize: compact ? const Size(36, 36) : const Size(42, 42),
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
        icon: Icon(
          yes ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: compact ? 19 : 22,
        ),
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
  int heroIndex = 0;
  String? cuisine, group, region;
  bool quickOnly = false;
  final search = TextEditingController();
  final scroll = ScrollController();

  @override
  void dispose() {
    search.dispose();
    scroll.dispose();
    super.dispose();
  }

  void reset(int i, {String? filter, String? regionFilter}) {
    FocusScope.of(context).unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() {
      tab = i;
      cuisine = filter;
      group = null;
      region = regionFilter;
      quickOnly = false;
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
        applicationVersion: '1.1',
        children: [
          const Text(
            'Online search sends your query to Open Recipe Corpus. Local search and downloads work offline. Built-in images are AI illustrations. Source verified means a published reference was checked for the dish. The home versions, timing estimates and serving adjustments are not kitchen-tested. Personal recipes stay on this device. Export a backup before uninstalling.',
          ),
        ],
      );
      return;
    }
    await protect(context, () async {
      if (v == 'export') {
        final done = await local.invokeMethod<bool>('export', b.encode());
        if (done == true && mounted) {
          message(
            context,
            'Backup saved with recipes, downloads and favorites.',
          );
        }
      } else {
        final raw = await local.invokeMethod<String>('import');
        if (raw == null || !mounted) return;
        final test = Book(b.included)..parse(raw);
        if (!await confirm(
              context,
              'Restore backup?',
              'Replace your personal collection with ${test.own.length} personal recipes, ${test.downloads.length} downloads and ${test.saved.length} favorites? Built-in recipes stay intact.',
              'Restore',
            ) ||
            !mounted) {
          return;
        }
        await b.change(() => b.parse(raw));
        if (mounted) {
          reset(3);
          message(context, 'Collection restored.');
        }
      }
    });
  }

  void openSettingsSheet() {
    final p = Palette.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Settings', style: title(24)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.freshSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.offline_pin, size: 15, color: p.fresh),
                        gap(5),
                        Text(
                          'Offline ready',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.fresh,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              gap(14),
              _sheetTile(
                icon: b.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                label: b.dark ? 'Light mode' : 'Dark mode',
                subtitle: 'Switch between warm cream and night kitchen theme',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  settings('dark');
                },
              ),
              _sheetTile(
                icon: Icons.upload_file_outlined,
                label: 'Export backup',
                subtitle:
                    'Save ${b.own.length} personal recipes, ${b.downloads.length} downloads and favorites',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  settings('export');
                },
              ),
              _sheetTile(
                icon: Icons.download_outlined,
                label: 'Restore backup',
                subtitle: 'Import a saved lutong-bahay.json file',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  settings('import');
                },
              ),
              _sheetTile(
                icon: Icons.info_outline_rounded,
                label: 'About & credits',
                subtitle: 'Online search, local storage and recipe references',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  settings('about');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final p = Palette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: p.soft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: p.accent, size: 21),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: p.muted)),
      trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
      onTap: onTap,
    );
  }

  void openRegionSheet(Iterable<Dish> pool) {
    final p = Palette.of(context);
    final counts = <String, int>{};
    for (final d in pool) {
      if (d.region.isNotEmpty) {
        counts[d.region] = (counts[d.region] ?? 0) + 1;
      }
    }
    final sorted = counts.keys.toList()
      ..sort((a, b) {
        final cmp = counts[b]!.compareTo(counts[a]!);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Filter by region', style: title(22))),
                  if (region != null)
                    TextButton(
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        setState(() => region = null);
                      },
                      child: const Text('All regions'),
                    ),
                ],
              ),
              gap(6),
              Text(
                'Browse specialties associated with Philippine provinces.',
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
              gap(16),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in sorted)
                        InkWell(
                          borderRadius: BorderRadius.circular(99),
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            setState(() => region = region == r ? null : r);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: region == r ? p.accent : p.soft,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: region == r ? p.accent : p.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    r,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: region == r ? p.onAccent : p.text,
                                    ),
                                  ),
                                ),
                                gap(6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: region == r
                                        ? p.onAccent.withValues(alpha: 0.18)
                                        : p.card,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${counts[r]}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: region == r ? p.onAccent : p.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget pill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    bool freshTone = false,
  }) {
    final p = Palette.of(context);
    final bg = selected ? (freshTone ? p.freshSoft : p.accent) : p.card;
    final fg = selected ? (freshTone ? p.fresh : p.onAccent) : p.text;
    final border = selected ? (freshTone ? p.fresh : p.accent) : p.border;
    return Material(
      color: bg,
      shape: StadiumBorder(side: BorderSide(color: border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: selected ? fg : p.accent),
                gap(5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget recipeTile(Dish d) {
    final p = Palette.of(context);
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(d),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Photo(d),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black38],
                        stops: [0.55, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Heart(b, d, compact: true),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xcc1e120c),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        timeOf(d.minutes),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  gap(5),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          d.mine
                              ? 'My recipe'
                              : d.fromWeb
                              ? 'Downloaded'
                              : d.group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (d.region.isNotEmpty) ...[
                        gap(6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              d.region,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: p.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cuisineTile(Dish sample, String name, int count) {
    final p = Palette.of(context);
    return Material(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => reset(1, filter: name),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Photo(sample)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 11),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        gap(3),
                        Text(
                          '$count ${count == 1 ? "recipe" : "recipes"}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, size: 18, color: p.accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget filipinoBanner(List<Dish> filipino, int regionCount) {
    final cover = b.included.firstWhere(
      (d) => d.id == 'kare-kare',
      orElse: () => filipino.first,
    );
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => reset(1, filter: 'Filipino'),
        child: SizedBox(
          height: 168,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Photo(cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xe6241108), Color(0x55241108)],
                    stops: [0.25, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: cream.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'Featured collection',
                        style: TextStyle(
                          color: ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Filipino',
                                style: title(28).copyWith(color: Colors.white),
                              ),
                              gap(4),
                              Text(
                                '${filipino.length} recipes · $regionCount regions',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cream.withValues(alpha: 0.92),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: ink,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget hero(Dish d, {required bool canShuffle}) => Material(
    borderRadius: BorderRadius.circular(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => open(d),
      child: AspectRatio(
        aspectRatio: 1.56,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: SizedBox.expand(key: ValueKey(d.id), child: Photo(d)),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x551a0e08),
                    Colors.transparent,
                    Color(0xe01a0e08),
                  ],
                  stops: [0, 0.38, 1],
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 12,
              right: 10,
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: cream.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'Today’s ulam',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  gap(8),
                  if (canShuffle) ...[
                    IconButton.filledTonal(
                      visualDensity: VisualDensity.compact,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xc41a0e08),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(36, 36),
                      ),
                      tooltip: 'Surprise me',
                      onPressed: () => setState(() => heroIndex++),
                      icon: const Icon(Icons.shuffle_rounded, size: 18),
                    ),
                    gap(4),
                  ],
                  Heart(b, d, compact: true),
                ],
              ),
            ),
            Positioned(
              left: 18,
              bottom: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      d.name,
                      style: title(28).copyWith(color: Colors.white),
                    ),
                  ),
                  gap(5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                        gap(5),
                        Text(
                          '${timeOf(d.minutes)}  ·  ${d.serves} ${d.unit}  ·  ${d.level}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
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

  @override
  Widget build(BuildContext c) {
    final p = Palette.of(c);
    final all = b.all;
    final words = search.text
        .toLowerCase()
        .trim()
        .split(RegExp(r'[ ,]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final hasActiveFilter =
        words.isNotEmpty || group != null || region != null || quickOnly;
    final landing = tab == 0 && !hasActiveFilter;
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
              (!quickOnly || (d.minutes >= 0 && d.minutes <= 40)) &&
              words.every(d.index.contains),
        )
        .toList();

    Dish? heroDish;
    if (landing && list.isNotEmpty) {
      final idx = heroIndex % list.length;
      heroDish = list.removeAt(idx);
    }

    // Order category pills by recipe count so popular Filipino categories come first.
    final groupCounts = <String, int>{};
    for (final d in pool) {
      groupCounts[d.group] = (groupCounts[d.group] ?? 0) + 1;
    }
    final sortedGroups = groupCounts.keys.toList()
      ..sort((a, b) {
        final cmp = groupCounts[b]!.compareTo(groupCounts[a]!);
        return cmp != 0 ? cmp : a.compareTo(b);
      });

    final regions = pool
        .map((e) => e.region)
        .where((e) => e.isNotEmpty)
        .toSet();

    final filipinoAll = all.where((d) => d.cuisine == 'Filipino').toList();
    final filipinoRegionCounts = <String, int>{};
    for (final d in filipinoAll) {
      if (d.region.isNotEmpty) {
        filipinoRegionCounts[d.region] =
            (filipinoRegionCounts[d.region] ?? 0) + 1;
      }
    }
    final filipinoRegions = filipinoRegionCounts.keys.toList()
      ..sort((a, b) {
        final cmp = filipinoRegionCounts[b]!.compareTo(
          filipinoRegionCounts[a]!,
        );
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    final otherCuisines = b.cuisines
        .where((name) => name != 'Filipino')
        .toList();

    final heading = [
      'Anong ulam?',
      cuisine ?? 'Cuisines',
      'Saved',
      'My recipes',
    ][tab];

    final width = MediaQuery.sizeOf(c).width;
    final scale = MediaQuery.textScalerOf(c).scale(16) / 16;
    final crossAxis = width > 640
        ? 3
        : scale > 1.5
        ? 1
        : 2;

    return PopScope(
      canPop: tab == 0 && !hasActiveFilter,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          if (tab == 0 && hasActiveFilter) {
            reset(0);
          } else {
            reset(tab == 1 && cuisine != null ? 1 : 0);
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.soup_kitchen_rounded,
                  size: 22,
                  color: p.accent,
                ),
              ),
              gap(10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Lutong Bahay', style: title(22)),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: b.dark ? 'Light mode' : 'Dark mode',
              onPressed: () => settings('dark'),
              icon: Icon(
                b.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                size: 21,
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: openSettingsSheet,
              icon: const Icon(Icons.more_vert_rounded),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: CustomScrollView(
                controller: scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (cuisine != null)
                                BackButton(onPressed: () => reset(1)),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(heading, style: title(32)),
                                ),
                              ),
                              if (tab == 0 || tab == 2)
                                FilledButton.tonalIcon(
                                  onPressed: () => Navigator.push(
                                    c,
                                    MaterialPageRoute(
                                      builder: (_) => OnlineRecipes(
                                        b,
                                        showDownloads: tab == 2,
                                      ),
                                    ),
                                  ),
                                  icon: Icon(
                                    tab == 0
                                        ? Icons.public
                                        : Icons.download_done,
                                    size: 18,
                                  ),
                                  label: Text(
                                    tab == 0 ? 'Online' : 'Downloads',
                                  ),
                                ),
                              if (tab == 3)
                                FilledButton.tonalIcon(
                                  onPressed: () => edit(c, b),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                  ),
                                  icon: const Icon(Icons.add, size: 20),
                                  label: const Text('Add'),
                                ),
                            ],
                          ),
                          if (categories) ...[
                            gap(6),
                            Text(
                              'Explore ${all.length} recipes, available offline.',
                              style: TextStyle(color: p.muted, fontSize: 14),
                            ),
                            if (filipinoAll.isNotEmpty) ...[
                              gap(16),
                              filipinoBanner(
                                filipinoAll,
                                filipinoRegions.length,
                              ),
                            ],
                            if (filipinoRegions.isNotEmpty) ...[
                              gap(20),
                              Text(
                                'EXPLORE BY REGION',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                  color: p.muted,
                                ),
                              ),
                              gap(10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final r in filipinoRegions) ...[
                                      Material(
                                        color: p.card,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          side: BorderSide(color: p.border),
                                        ),
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          onTap: () => reset(
                                            1,
                                            filter: 'Filipino',
                                            regionFilter: r,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  r,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                                gap(2),
                                                Text(
                                                  '${filipinoRegionCounts[r]} ${filipinoRegionCounts[r] == 1 ? "dish" : "dishes"}',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: p.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      gap(8),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            if (otherCuisines.isNotEmpty) ...[
                              gap(22),
                              Text('World kitchen', style: title(22)),
                            ],
                          ] else ...[
                            gap(12),
                            TextField(
                              controller: search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Search recipes or ingredients',
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: p.muted,
                                ),
                                suffixIcon: search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () => setState(search.clear),
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                              ),
                            ),
                            if (pool.isNotEmpty) ...[
                              gap(10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    pill(
                                      label: 'All',
                                      selected:
                                          group == null &&
                                          region == null &&
                                          !quickOnly,
                                      onTap: () => setState(() {
                                        group = null;
                                        region = null;
                                        quickOnly = false;
                                      }),
                                    ),
                                    if (regions.isNotEmpty) ...[
                                      gap(8),
                                      pill(
                                        label: region ?? 'Regions',
                                        icon: Icons.place_outlined,
                                        selected: region != null,
                                        onTap: () => openRegionSheet(pool),
                                      ),
                                    ],
                                    gap(8),
                                    pill(
                                      label: '≤40 min',
                                      icon: Icons.bolt_rounded,
                                      selected: quickOnly,
                                      freshTone: true,
                                      onTap: () => setState(
                                        () => quickOnly = !quickOnly,
                                      ),
                                    ),
                                    for (final g in sortedGroups) ...[
                                      gap(8),
                                      pill(
                                        label: g,
                                        selected: group == g,
                                        onTap: () => setState(
                                          () => group = group == g ? null : g,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            if (heroDish != null) ...[
                              gap(14),
                              hero(heroDish, canShuffle: list.isNotEmpty),
                              gap(22),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Filipino favorites',
                                      style: title(24),
                                    ),
                                  ),
                                  Text(
                                    '${list.length + 1} dishes',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: p.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ] else if (list.isNotEmpty) ...[
                              gap(12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${list.length} ${list.length == 1 ? "recipe" : "recipes"}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: p.muted,
                                      ),
                                    ),
                                  ),
                                  if (hasActiveFilter)
                                    TextButton(
                                      onPressed: () =>
                                          reset(tab, filter: cuisine),
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      child: const Text('Clear'),
                                    ),
                                ],
                              ),
                            ],
                            if (list.isEmpty && heroDish == null) ...[
                              gap(40),
                              Center(
                                child: Column(
                                  children: [
                                    Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        color: p.soft,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        tab == 2
                                            ? Icons.favorite_border_rounded
                                            : Icons.menu_book_outlined,
                                        size: 36,
                                        color: p.accent,
                                      ),
                                    ),
                                    gap(16),
                                    Text(
                                      tab == 3 && b.own.isEmpty
                                          ? 'Keep your family recipes here.'
                                          : tab == 2 && b.saved.isEmpty
                                          ? 'Tap a heart to save a dish.'
                                          : 'No matching recipes.',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    gap(14),
                                    if (tab == 3 && b.own.isEmpty)
                                      FilledButton.icon(
                                        onPressed: () => edit(c, b),
                                        icon: const Icon(Icons.add),
                                        label: const Text('Add recipe'),
                                      )
                                    else
                                      FilledButton.tonal(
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
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxis,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 16,
                        mainAxisExtent:
                            (categories ? 196 : 224) +
                            86 * (scale - 1).clamp(0.0, 2.0),
                      ),
                      itemCount: categories
                          ? otherCuisines.length
                          : list.length,
                      itemBuilder: (_, i) {
                        if (!categories) return recipeTile(list[i]);
                        final name = otherCuisines[i];
                        final groupDishes = all
                            .where((d) => d.cuisine == name)
                            .toList();
                        return cuisineTile(
                          groupDishes.first,
                          name,
                          groupDishes.length,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: p.border)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => reset(i),
            height: 72,
            backgroundColor: p.card,
            indicatorColor: p.accentSoft,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.restaurant_outlined),
                selectedIcon: Icon(Icons.restaurant_rounded),
                label: 'Cuisines',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                selectedIcon: Icon(Icons.favorite_rounded),
                label: 'Saved',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'My recipes',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
