# Lutong Bahay

An offline Android cookbook built with Flutter. Filipino food opens first. Browse by cuisine, region or category, or search for multiple ingredients in the same recipe. The catalog, instructions and dish images ship inside the APK. No sign-in, analytics service or network permission is required.

![Home, cuisines, cooking and recipe editor](docs/preview.png)

## Cooking

- Open **Home** to search by dish or ingredients. For example, try “squid ink” or filter by Cavite.
- Choose **Cuisines** for Filipino, Japanese, Korean, Chinese, Italian and Thai dishes. New cuisines appear when you save a personal recipe with a new cuisine name.
- Tap a heart to save a recipe. The ingredient checklist and batch controls are local to an open recipe. Only leading numeric quantities scale. Adjust seasoning, package sizes and whole items by hand.
- **Start cooking** keeps the display awake. The in-app countdown is intended for foreground use. It does not schedule an Android alarm.
- Use **My recipes** to add, edit or delete personal entries. Enter one step or ingredient per line. The photo picker copies a compressed image into local storage.
- Use the top-right menu for dark mode and JSON backup or restore. Backups contain personal entries, pictures, favorites and theme. They are plain files, so choose a private location. Restore replaces the personal collection after validation and confirmation. The built-in catalog remains unchanged.

## Catalog and attribution

The first edition includes 222 Filipino recipes and 17 international recipes. Every entry has an AI-generated illustration. These images may differ from your final dish.

Each Filipino recipe includes its own published reference in [the catalog](assets/recipes.json). **Source verified** means the dish and its ingredient reference were checked. It does not indicate professional certification, recipe testing or a single definitive regional version. Times and difficulty are estimates. Allow additional time for soaking, marinating, cooling and freezing. Regional labels identify associations, without claims of exclusive origin.

The main ingredient and time references are [Kawaling Pinoy](https://www.kawalingpinoy.com/recipe-index/), [Philstar](https://www.philstar.com/lifestyle/food-and-leisure/2024/06/02/2356519/recipe-black-pancit/amp/), [Yummy Kitchen](https://yummykitchentv.com/adobong-tahong/), [Gulf News](https://gulfnews.com/going-out/recipe-chicken-piaparan-piaparan-a-manok-1.2230669) and [Nestlé Professional](https://www.nestleprofessional.ph/recipe/tiyula-itum). The concise home cooking instructions were written for this app. See also [Cavite local specialties](https://travelfair.cavite.gov.ph/local-products), [Iloilo City](https://philippines.travel/destinations/iloilo/index) and the [FoodSafety.gov temperature chart](https://www.foodsafety.gov/food-safety-charts/safe-minimum-internal-temperatures).

## Build and test

Use Flutter 3.35.7, Java 21 and the Android SDK with platform 35, build tools 35.0.0, NDK 27.0.12077973 and CMake 3.22.1. Android 7 or newer is required. Dependency installation needs a network connection on the build machine.

```sh
flutter pub get
dart analyze lib test
flutter test --no-pub
flutter build apk --release --no-pub
```

The local output is `build/app/outputs/flutter-apk/app-release.apk`. Without a production keystore it uses the local Android debug signing identity for testing. Keep a backup before uninstalling or moving between builds signed with different keys. Android updates require the same application ID and signing identity, with an increasing build number.

Pushes to main and pull requests run the checks and upload a preview APK. Tags beginning with `v` use the release secrets below and publish `lutong-bahay.apk` through GitHub Actions. Configure a permanent production identity before the first public release. Do not commit keys, passwords or personal backups.

- `LUTONG_KEYSTORE_BASE64` contains the base64 representation of a private Android keystore.
- `LUTONG_ALIAS`, `LUTONG_STORE_PASSWORD` and `LUTONG_KEY_PASSWORD` describe the signing key.
- For a local production build set `LUTONG_KEYSTORE` to the absolute keystore path instead of supplying the base64 value.

## Code map

- `lib/book.dart` defines recipe validation, backup state and portion scaling.
- `lib/main.dart`, `lib/detail.dart` and `lib/editor.dart` contain the catalog, cook mode and personal editor.
- `android/app/src/main/java/ph/maynbyte/lutongbahay/MainActivity.java` handles SQLite transactions, Android documents, photo import and the keep-awake flag. The local serialized collection has a 48 MiB limit.
- `test/cookbook_test.dart` exercises the catalog and Flutter flows with a simulated native storage channel. Verify file picker, rotation, cold starts and upgrades on Android before a production release.
