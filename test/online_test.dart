import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lutong_bahay/book.dart';
import 'package:lutong_bahay/main.dart';
import 'package:lutong_bahay/recipe_api.dart';

const sample = {
  'id': 'plwb:42',
  'name': 'Test broth',
  'cuisine': 'italian',
  'category': 'soup',
  'servings': 2,
  'machine_translated': true,
  'time_min': {'prep': null, 'cook': 10, 'total': null},
  'ingredients': [
    {'name': 'water', 'qty': 300, 'unit': 'ml', 'note': 'cold'},
    {'name': 'salt', 'qty': null, 'unit': 'to_taste'},
  ],
  'steps': ['Add water', 'Simmer for 10 minutes'],
  'attribution': {
    'url': 'https://example.org/recipe',
    'history_url': 'https://example.org/history',
    'credit': 'Example authors',
    'license': 'CC-BY-SA-4.0',
  },
};
Uint8List bytes(Object data) => utf8.encode(jsonEncode(data));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final io = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  String? storage;
  bool fail = false;
  setUp(() {
    fail = false;
    storage = null;
    io.setMockMethodCallHandler(local, (call) async {
      if (call.method == 'store') {
        if (fail) throw PlatformException(code: 'full');
        storage = call.arguments as String;
      }
      if (call.method == 'load') return storage;
      return null;
    });
  });
  tearDown(() => io.setMockMethodCallHandler(local, null));

  test(
    'search encodes terms and cursor, keeps a missing time unknown',
    () async {
      final api = RecipeApi(
        read: (uri) async {
          expect(uri.scheme, 'https');
          expect(uri.host, 'recipes.airon.app');
          expect(uri.path, '/v1/recipes');
          expect(uri.queryParameters['q'], 'ginger & onion');
          expect(uri.queryParameters['cursor'], 'a+/=');
          return bytes({
            'results': [sample],
            'next_cursor': 'next',
          });
        },
      );
      final page = await api.search(' ginger & onion ', cursor: 'a+/=');
      expect(page.cursor, 'next');
      expect(page.results.single.minutes, isNull);
      expect(page.results.single.cuisine, 'Italian');
    },
  );

  test(
    'old backups, duplicate downloads, failed writes and offline restore',
    () async {
      final api = RecipeApi(read: (uri) async => bytes({'recipe': sample}));
      final d = await api.fetch('plwb:42');
      expect(d.ingredients, ['300 ml water (cold)', 'salt to taste']);
      expect(d.minutes, -1);
      final b = Book([])
        ..parse('{"format":"lutong-1","recipes":[],"saved":[],"dark":true}');
      expect(b.downloads, isEmpty);
      fail = true;
      await expectLater(b.download(d), throwsA(isA<PlatformException>()));
      expect(b.all, isEmpty);
      fail = false;
      await b.download(d);
      await b.download(d);
      await b.change(() => b.saved.add(d.id));
      final restored = Book([])..parse(storage!);
      expect(
        restored.all.single.credits,
        contains('https://example.org/history'),
      );
      expect(restored.all.single.credits, contains('Machine-translated'));
      expect(restored.saved, contains(d.id));
      expect(restored.own, isEmpty);
      expect(restored.dark, isTrue);
      expect(
        () => restored.parse(
          jsonEncode({
            ...jsonDecode(storage!),
            'downloads': [d, d],
          }),
        ),
        throwsFormatException,
      );
      expect(restored.all.single.id, d.id);
      await restored.removeDownload(d.id);
      expect(restored.all, isEmpty);
      expect(restored.saved, isEmpty);
    },
  );

  test(
    'rejects mismatched detail and unsafe ids, ignores foreign images',
    () async {
      var calls = 0;
      final api = RecipeApi(
        read: (uri) async {
          calls++;
          return bytes({
            'recipe': {
              ...sample,
              'photo': {
                'ai_generated': true,
                'license': 'CC0-1.0',
                'url': 'https://example.org/photos/a.webp',
              },
            },
          });
        },
      );
      await expectLater(api.fetch('../x'), throwsFormatException);
      await expectLater(api.fetch('plwb:123'), throwsFormatException);
      expect((await api.fetch('plwb:42')).photo, isEmpty);
      expect(calls, 2);
    },
  );

  testWidgets(
    'local use never requires a request and Downloads is reachable from Saved',
    (t) async {
      await t.pumpWidget(Kitchen(Book([])));
      await t.pumpAndSettle();
      await t.tap(find.text('Online'));
      await t.pumpAndSettle();
      expect(find.text('Browse all recipes'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.text('Saved').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Downloads'));
      await t.pumpAndSettle();
      expect(find.text('No downloads yet'), findsOneWidget);
    },
  );

  testWidgets(
    'retry, preview, download, reopen without network and remove on a small screen',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 760);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      final book = Book([]);
      var calls = 0;
      final api = RecipeApi(
        read: (uri) async {
          if (++calls == 1) throw const SocketException('offline');
          return bytes(
            uri.path == '/v1/recipes'
                ? {
                    'results': [sample],
                  }
                : {'recipe': sample},
          );
        },
      );
      await t.pumpWidget(MaterialApp(home: OnlineRecipes(book, api: api)));
      await t.pumpAndSettle();
      expect(calls, 0);
      Future<void> tap(String s) async {
        await t.tap(find.text(s).first);
        await t.pumpAndSettle();
      }

      await tap('Rice');
      await tap('Retry');
      await tap('Test broth');
      expect(book.all, isEmpty);
      await tap('Download');
      expect(book.downloads.single.name, 'Test broth');
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await tap('Downloads');
      await tap('Test broth');
      expect(find.text('Downloaded · Available offline'), findsOneWidget);
      expect(calls, 3);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Remove download'));
      await t.pumpAndSettle();
      await tap('Remove');
      expect(book.downloads, isEmpty);
      expect(find.text('No downloads yet'), findsOneWidget);
    },
  );
}
