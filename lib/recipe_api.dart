import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'book.dart';

class SearchHit {
  final String id, name, cuisine, summary;
  final int? minutes;
  SearchHit(Map row)
    : id = _id(row['id']),
      name = _text(row['name']),
      cuisine = _label(row['cuisine'], 'Other'),
      summary = row['summary'] ?? '',
      minutes = row['time_min']?['total'];
}

typedef RecipePage = ({List<SearchHit> results, String? cursor});

String _text(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Required recipe field missing');
  }
  return value.trim();
}

String _id(Object? raw) {
  final value = _text(raw);
  if (value.length > 100 || !Dish.remoteId.hasMatch('orc-$value')) {
    throw const FormatException('Unknown recipe ID');
  }
  return value;
}

String _label(String? raw, String fallback) {
  if (raw == null || raw.trim().isEmpty) return fallback;
  final value = raw.trim().replaceAll('_', ' ');
  return value[0].toUpperCase() + value.substring(1);
}

String _ingredient(Map item) {
  final qty = item['qty'] as num?;
  final unit = item['unit'] as String?;
  final note = item['note'] as String?;
  return [
    if (qty != null) qty.toString(),
    if (unit != null && unit != 'to_taste') unit,
    _text(item['name']),
    if (unit == 'to_taste') 'to taste',
    if (note != null && note.trim().isNotEmpty) '($note)',
  ].join(' ');
}

class RecipeApi {
  static const host = 'recipes.airon.app';
  final Future<Uint8List> Function(Uri) _read;
  const RecipeApi({Future<Uint8List> Function(Uri) read = _get}) : _read = read;

  static Future<Uint8List> _get(Uri url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    Future<Uint8List> request() async {
      final req = await client.getUrl(url);
      req.followRedirects = false;
      final response = await req.close();
      if (response.statusCode == 429) throw const RateLimited();
      if (response.statusCode != 200) throw const HttpException('Unavailable');
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response) {
        if (bytes.length + chunk.length > 1024 * 1024) {
          throw const FormatException('Response too large');
        }
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    }

    try {
      return await request().timeout(
        Duration(seconds: url.path.startsWith('/photos/') ? 6 : 15),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<Map> _json(Uri uri) async =>
      jsonDecode(utf8.decode(await _read(uri))) as Map;

  Future<RecipePage> search(
    String query, {
    String? cursor,
    bool illustrated = false,
  }) async {
    final data = await _json(
      Uri.https(host, '/v1/recipes', {
        'lang': 'en',
        'limit': '15',
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (illustrated) 'has_photo': 'true',
        if (cursor != null) 'cursor': cursor,
      }),
    );
    return (
      results: [for (final row in data['results'] as List) SearchHit(row)],
      cursor: data['next_cursor'] as String?,
    );
  }

  // Never follow arbitrary image hosts. Only cache explicitly CC0 illustrations.
  Future<String> _picture(Object? photo) async {
    if (photo is! Map ||
        photo['ai_generated'] != true ||
        photo['license'] != 'CC0-1.0' ||
        photo['url'] is! String)
      return '';
    final url = Uri.tryParse(photo['url']);
    if (url == null ||
        url.scheme != 'https' ||
        url.host != host ||
        url.port != 443 ||
        url.userInfo.isNotEmpty ||
        !RegExp(r'^/photos/[a-zA-Z0-9_-]+\.webp$').hasMatch(url.path))
      return '';
    try {
      final bytes = await _read(Uri.https(host, url.path));
      if (Dish.isWebp(bytes)) return base64Encode(bytes);
    } catch (_) {
      // A missing optional illustration should not block the recipe.
    }
    return '';
  }

  Future<Dish> fetch(String id) async {
    final data = await _json(
      Uri.https(host, '/v1/recipes/${_id(id)}', {'lang': 'en'}),
    );
    final row = data['recipe'] as Map;
    if (row['id'] != id) throw const FormatException('Wrong recipe');
    final a = row['attribution'] as Map;
    if (a['license'] != 'CC-BY-SA-4.0')
      throw const FormatException('Unknown license');
    final source = _text(a['url']);
    final credits = [
      _text(a['credit']),
      if (a['title'] != null) a['title'],
      source,
      if (a['revision_url'] != null) a['revision_url'],
      _text(a['history_url']),
      if (a['based_on'] != null) a['based_on'],
      if (a['adaptation_notes'] != null) a['adaptation_notes'],
      if (a['changes'] != null) a['changes'],
      if (row['machine_translated'] == true || a['machine_translated'] == true)
        'Machine-translated into English.',
      'Open Recipe Corpus · CC BY-SA 4.0',
      'https://creativecommons.org/licenses/by-sa/4.0/',
      'Reformatted for Lutong Bahay. Serving adjustments apply to quantities only.',
    ].join('\n');
    return Dish({
      'id': 'orc-$id',
      'name': _text(row['name']),
      'cuisine': _label(row['cuisine'], 'Other'),
      'group': _label(row['category'], 'Other'),
      'credits': credits,
      'source': source,
      'prep': row['time_min']?['prep'] ?? -1,
      'cook': row['time_min']?['cook'] ?? -1,
      'serves': row['servings'] ?? 1,
      'unit': row['servings'] == null ? 'batch(es)' : 'servings',
      'ingredients': [
        for (final item in row['ingredients'] as List) _ingredient(item),
      ],
      'steps': List<String>.from(row['steps']),
      'photo': await _picture(row['photo']),
    }, fromWeb: true);
  }
}

class RateLimited implements Exception {
  const RateLimited();
}
