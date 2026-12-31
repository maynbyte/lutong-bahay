import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

const local = MethodChannel('lutong/local');

({String quantity, String rest}) splitAmount(String ingredient, double ratio) {
  final m = RegExp(
    r'^(?:(\d+) )?(\d+)/(\d+)|^\d+(?:\.\d+)?',
  ).firstMatch(ingredient);
  if (m == null) return (quantity: '', rest: ingredient);
  final raw = m[0]!;
  final rest = ingredient.substring(m.end);
  if (ratio == 1) return (quantity: raw, rest: rest);
  final a = m[2] == null
      ? double.tryParse(raw) ?? 0
      : (double.tryParse(m[1] ?? '') ?? 0) +
            double.parse(m[2]!) / double.parse(m[3]!);
  if (!a.isFinite) return (quantity: raw, rest: rest);
  final n = a * ratio;
  final rounded = n
      .toStringAsFixed(n < .01 ? 4 : 2)
      .replaceFirst(RegExp(r'\.?0+$'), '');
  return (quantity: rounded == '0' ? '<0.01' : rounded, rest: rest);
}

String amount(String ingredient, double ratio) {
  final parts = splitAmount(ingredient, ratio);
  return '${parts.quantity}${parts.rest}';
}

int? stepMinutes(String step) {
  final minMatch = RegExp(
    r'(\d+)\s*(?:(?:–|-|to)\s*\d+\s*)?(?:minutes?|mins?)\b',
    caseSensitive: false,
  ).firstMatch(step);
  if (minMatch != null) {
    final mins = int.tryParse(minMatch.group(1)!);
    if (mins != null && mins >= 1 && mins <= 360) return mins;
  }
  final hrMatch = RegExp(
    r'(\d+(?:\.\d+)?)\s*(?:hours?|hrs?)\b',
    caseSensitive: false,
  ).firstMatch(step);
  if (hrMatch != null) {
    final hrs = double.tryParse(hrMatch.group(1)!);
    if (hrs != null && hrs > 0 && hrs <= 6) return (hrs * 60).round();
  }
  return null;
}

class Dish {
  final String id, name, cuisine, group, region, source, photo, unit;
  final int prep, cook, serves;
  final List<String> ingredients, steps;
  final bool mine, fromWeb;
  final String credits;
  static final remoteId = RegExp(r'^orc-[a-z0-9_-]+:[a-zA-Z0-9_-]+$');
  late final Uint8List? image = photo.isEmpty ? null : base64Decode(photo);
  late final String index = [
    name,
    cuisine,
    group,
    region,
    ...ingredients,
  ].join(' ').toLowerCase();
  int get minutes => prep < 0 || cook < 0 ? -1 : prep + cook;
  String get level => steps.length > 5
      ? 'Advanced'
      : minutes > 50 || steps.length > 3
      ? 'Moderate'
      : 'Easy';
  Dish(Map d, {this.mine = false, this.fromWeb = false})
    : id = d['id'],
      unit = d['unit'] ?? 'servings',
      name = d['name'],
      cuisine = d['cuisine'],
      group = d['group'],
      region = d['region'] ?? '',
      source = mine ? '' : d['source'] ?? '',
      credits = fromWeb ? d['credits'] : '',
      photo = mine || fromWeb ? d['photo'] ?? '' : '',
      prep = d['prep'],
      cook = d['cook'],
      serves = d['serves'],
      ingredients = List<String>.from(d['ingredients']),
      steps = List<String>.from(d['steps']) {
    final pattern = fromWeb
        ? remoteId
        : RegExp(mine ? r'^user-\d+$' : r'^[a-z0-9-]+$');
    if (!pattern.hasMatch(id) ||
        (fromWeb &&
            (mine ||
                credits.trim().isEmpty ||
                !source.startsWith('https://'))) ||
        name.trim().isEmpty ||
        cuisine.trim().isEmpty ||
        group.trim().isEmpty ||
        serves < 1 ||
        serves > 999 ||
        prep < (fromWeb ? -1 : 0) ||
        cook < (fromWeb ? -1 : 0) ||
        (!fromWeb && minutes < 1) ||
        ingredients.isEmpty ||
        steps.isEmpty ||
        [...steps, ...ingredients].any((e) => e.trim().isEmpty) ||
        photo.length > 4000000)
      throw const FormatException('Invalid recipe');
    if (fromWeb && photo.isNotEmpty && !isWebp(image!)) {
      throw const FormatException('Invalid illustration');
    }
    if (mine &&
        photo.isNotEmpty &&
        (image!.length < 3 || image![0] != 255 || image![1] != 216))
      throw const FormatException('Invalid picture');
  }
  static bool isWebp(Uint8List bytes) =>
      bytes.length >= 16 &&
      ascii.decode(bytes.sublist(0, 4), allowInvalid: true) == 'RIFF' &&
      ascii.decode(bytes.sublist(8, 12), allowInvalid: true) == 'WEBP';
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'cuisine': cuisine,
    'group': group,
    'region': region,
    'photo': photo,
    if (fromWeb) ...{'source': source, 'credits': credits, 'unit': unit},
    'prep': prep,
    'cook': cook,
    'serves': serves,
    'ingredients': ingredients,
    'steps': steps,
  };
}

class Book extends ChangeNotifier {
  final List<Dish> included;
  List<Dish> own = [];
  List<Dish> downloads = [];

  Dish? downloaded(String id) => downloads.where((d) => d.id == id).firstOrNull;

  Future<void> download(Dish dish) async {
    if (!dish.fromWeb) throw ArgumentError('Expected an online recipe');
    if (downloaded(dish.id) != null) return;
    await change(() => downloads.insert(0, dish));
  }

  Future<void> removeDownload(String id) => change(() {
    if (downloaded(id) == null) return;
    downloads.removeWhere((d) => d.id == id);
    saved.remove(id);
  });
  Set<String> saved = {};
  bool dark = false;
  bool busy = false;
  Book(this.included);
  List<Dish> get all => [...included, ...own, ...downloads];
  Set<String> get cuisines => all.map((e) => e.cuisine).toSet();
  Set<String> get groups => all.map((e) => e.group).toSet();
  String encode() => jsonEncode({
    'format': 'lutong-1',
    'recipes': own,
    'downloads': downloads,
    'saved': saved.toList(),
    'dark': dark,
  });
  void parse(String raw) {
    final d = jsonDecode(raw);
    if (d['format'] != 'lutong-1')
      throw const FormatException('Unknown backup');
    final items = [for (final m in d['recipes'] as List) Dish(m, mine: true)];
    // Original lutong-1 backups predate the optional downloads list.
    final offline = [
      for (final m in (d['downloads'] ?? const []) as List)
        Dish(m, fromWeb: true),
    ];
    final ids = [...items, ...offline].map((e) => e.id).toSet();
    if (items.length + offline.length != ids.length)
      throw const FormatException('Duplicate recipe');
    ids.addAll(included.map((e) => e.id));
    final fav = Set<String>.from(d['saved'])..retainAll(ids);
    final bool night = d['dark'];
    own = items;
    downloads = offline;
    saved = fav;
    dark = night;
  }

  Future<void> change(VoidCallback apply) async {
    if (busy) throw StateError('Save pending');
    busy = true;
    final previous = encode();
    try {
      apply();
      await local.invokeMethod('store', encode());
    } catch (_) {
      parse(previous);
      rethrow;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  static Future<Book> open() async {
    final entries =
        jsonDecode(await rootBundle.loadString('assets/recipes.json')) as List;
    final b = Book(entries.map((e) => Dish(e)).toList());
    final raw = await local.invokeMethod<String>('load');
    if (raw != null) b.parse(raw);
    return b;
  }
}
