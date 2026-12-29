import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lutong_bahay/book.dart';
import 'package:lutong_bahay/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? store;
  bool failure = false;
  final io = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    store = null;
    failure = false;
    io.setMockMethodCallHandler(local, (call) async {
      if (call.method == 'store') {
        if (failure) throw PlatformException(code: 'full');
        store = call.arguments as String;
      }
      if (call.method == 'load') return store;
      return null;
    });
  });
  tearDown(() => io.setMockMethodCallHandler(local, null));
  test(
    'unique complete recipes, images and published Filipino sources',
    () async {
      final book = await Book.open();
      expect(book.included.length, 239);
      expect(book.included.map((e) => e.id).toSet().length, 239);
      expect(book.included.map((e) => e.name).toSet().length, 239);
      expect(book.cuisines.length, 6);
      expect(book.included.where((d) => d.cuisine == 'Filipino').length, 222);
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final d in book.included) {
        expect(d.steps.length, greaterThanOrEqualTo(3));
        if (d.cuisine == 'Filipino')
          expect(Uri.parse(d.source).scheme, 'https');
        expect(manifest.listAssets(), contains('assets/photos/${d.id}.webp'));
        expect(
          File('assets/photos/${d.id}.webp').lengthSync(),
          greaterThan(1000),
        );
      }
    },
  );
  test('scales common quantities', () {
    expect(amount('2 eggs', .5), '1 eggs');
    expect(amount('1 1/2 cups', 2), '3 cups');
    expect(amount('1/4 cup', 2), '0.5 cup');
    expect(amount('salt to taste', .5), 'salt to taste');
    expect(amount('5 g', 2), '10 g');
  });
  test(
    'persistence, backup validation, and recovery on failed write',
    () async {
      final b = await Book.open();
      final first = b.included.first;
      final d = Dish({
        ...first.toJson(),
        'id': 'user-1',
        'name': 'My adobo',
        'cuisine': 'Home',
        'source': 'https://example.org',
      }, mine: true);
      await b.change(() {
        b.own.add(d);
        b.saved.addAll([d.id, first.id]);
        b.dark = true;
      });
      final read = await Book.open();
      expect(read.own.single.name, d.name);
      expect(read.own.single.source, '');
      expect(read.dark, true);
      expect(read.saved.length, 2);
      expect(() => read.parse('{}'), throwsFormatException);
      expect(
        () => read.parse(
          jsonEncode({
            'format': 'lutong-1',
            'recipes': [d, d],
            'saved': [],
            'dark': false,
          }),
        ),
        throwsFormatException,
      );
      failure = true;
      await expectLater(
        read.change(() => read.own.clear()),
        throwsA(isA<PlatformException>()),
      );
      expect(read.own.single.name, d.name);
      final backup = b.encode();
      final restored = Book(b.included)..parse(backup);
      expect(restored.encode(), backup);
    },
  );
  Future<Book> start(WidgetTester t, {double width = 390}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final b = (await t.runAsync(Book.open))!;
    await t.pumpWidget(Kitchen(b));
    await t.pumpAndSettle();
    return b;
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f.first);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }

  testWidgets(
    'browse, change servings, checklist, timer, save and filter cuisines',
    (t) async {
      final b = await start(t);
      expect(find.text('Anong ulam?'), findsOneWidget);
      await tap(t, find.text('Chicken Adobo'));
      await tap(t, find.byTooltip('Save to favorites'));
      expect(b.saved, contains('chicken-adobo'));
      await tap(t, find.byTooltip('More servings'));
      expect(find.text('5 servings'), findsOneWidget);
      await tap(t, find.byType(CheckboxListTile));
      expect(
        t.widget<CheckboxListTile>(find.byType(CheckboxListTile).first).value,
        true,
      );
      await tap(t, find.text('Start cooking'));
      await tap(t, find.text('Start timer'));
      await t.pump(const Duration(seconds: 2));
      await tap(t, find.text('Pause'));
      await tap(t, find.text('Next step'));
      expect(find.text('Step 2 of 4'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(t, find.text('Cuisines'));
      await tap(t, find.text('Japanese'));
      expect(find.text('Shoyu Ramen'), findsOneWidget);
      await tap(t, find.text('Saved'));
      expect(find.text('Chicken Adobo'), findsOneWidget);
    },
  );
  testWidgets('ingredient search, regional filter and small phone layout', (
    t,
  ) async {
    await start(t, width: 320);
    await t.enterText(find.byType(TextField), 'squid ink');
    await t.pumpAndSettle();
    expect(find.text('Pancit Pusit'), findsOneWidget);
    await tap(t, find.byTooltip('Clear search'));
    await tap(t, find.text('Regions'));
    await tap(t, find.text('Cavite'));
    expect(find.text('Bibingkoy'), findsOneWidget);
    expect(find.text('3 recipes'), findsOneWidget);
  });
  testWidgets('add custom cuisine, edit and delete', (t) async {
    final b = await start(t, width: 360);
    await tap(t, find.text('My recipes'));
    await tap(t, find.text('Add recipe'));
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'Lola’s Soup');
    await t.enterText(fields.at(1), 'Family');
    await t.enterText(fields.at(7), '2 cups broth\n1 carrot');
    await t.enterText(fields.at(8), 'Slice carrot\nBoil together');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Save recipe'));
    await t.pumpAndSettle();
    await tap(t, find.text('Save recipe'));
    expect(b.own.single.steps.length, 2);
    expect(b.cuisines, contains('Family'));
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    await tap(t, find.text('Lola’s Soup'));
    await tap(t, find.byTooltip('Edit recipe'));
    await t.enterText(fields.first, 'Lola’s Carrots');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Save recipe'));
    await t.pumpAndSettle();
    await tap(t, find.text('Save recipe'));
    expect(b.own.single.name, 'Lola’s Carrots');
    await tap(t, find.byTooltip('Delete recipe'));
    await tap(t, find.text('Delete'));
    expect(b.own, isEmpty);
  });
  test('splits quantities and detects step timer durations', () {
    final scaled = splitAmount('1/4 cup soy sauce', 2);
    expect(scaled.quantity, '0.5');
    expect(scaled.rest, ' cup soy sauce');
    expect(splitAmount('salt to taste', 2).quantity, '');
    expect(stepMinutes('Chill chicken for 30 minutes.'), 30);
    expect(stepMinutes('Simmer 15–20 mins until tender.'), 15);
    expect(stepMinutes('Braise for 1.5 hours.'), 90);
    expect(stepMinutes('Serve warm with rice.'), isNull);
  });
  testWidgets(
    'hero shuffle, quick filters, servings multipliers, smart timer and cuisines regions',
    (t) async {
      final b = await start(t);
      // Shuffle Today's ulam hero card away from Chicken Adobo
      await tap(t, find.byTooltip('Surprise me'));
      expect(find.text('Sinigang na Baboy'), findsOneWidget);
      // Toggle quick filter and dark mode
      await tap(t, find.text('≤40 min'));
      expect(find.text('Clear'), findsOneWidget);
      await tap(t, find.text('Clear'));
      await tap(t, find.byTooltip('Dark mode'));
      expect(b.dark, true);
      // Jump to Bicol from Cuisines regional strip
      await tap(t, find.text('Cuisines'));
      expect(find.text('World kitchen'), findsOneWidget);
      await tap(t, find.text('Bicol'));
      expect(find.text('Bicol Express'), findsOneWidget);
      // Open Chicken Adobo via Home, test 2x multiplier, prep progress, and smart 30:00 timer
      await tap(t, find.text('Home'));
      await tap(t, find.text('Chicken Adobo'));
      await tap(t, find.text('2× (8)'));
      expect(find.text('8 servings'), findsOneWidget);
      await tap(t, find.byType(CheckboxListTile));
      expect(find.text('1 of 11 prepped'), findsOneWidget);
      await tap(t, find.text('Start cooking'));
      // Step 1 mentions 30 minutes -> timer auto-initializes to 30:00
      expect(find.text('30:00'), findsOneWidget);
      expect(find.text('Screen stays awake'), findsOneWidget);
      // Synced ingredients sheet reflects the checked item from Detail
      await tap(t, find.byTooltip('Ingredients'));
      expect(find.text('1/11 prepped'), findsOneWidget);
    },
  );
}
