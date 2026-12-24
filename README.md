# applauncher

Automatically categorize your apps based on google play categories.

## How this fork differs from upstream

This fork adds a categories home screen with selectable icon styles, optional Categories-on-launch. Long-press an app to recategorize it; automatic detection uses public Google Play listings, not Altlimit endpoints. Optional read-only category sharing to local apps, off by default (details below).

## Sharing categories with other apps

AppLauncher+ provides an optional, read-only Android ContentProvider at `content://com.altlimit.applauncher.categorybridge`:

- `/categories` returns visible category metadata and assigned-app counts.
- `/apps/{categoryId}` returns app names and package identifiers assigned to a category.

This allows apps (such as launchers or widgets) to be able to integrate with AppLauncher+ and display apps in categories.  External access is **off by default**. Enable **Allow other apps to read categories** in AppLauncher+ Settings to allow other apps on the device to query it. The provider does not expose launch counts or last-used timestamps. Apps that need usage information should use Android's Usage Access APIs.

## Build

```bash
# to test release
flutter run --release

# to build APK
flutter build apk --release

# to build app bundle
flutter build appbundle
```

### Updating launcher icon

```bash
flutter pub get
flutter pub run flutter_launcher_icons:main
```
