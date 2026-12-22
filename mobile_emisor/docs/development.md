# Sender development

This document covers how to set up, run and package the Android sender: the required Flutter and Android toolchain, the Flutter dependencies and their purpose, the steps to run the app on a connected device, and how to build a release APK.

## Development requirements

- **Flutter SDK** — the project requires Dart `^3.14.2` and Flutter `>=3.47.0`.
- **Android toolchain** — Android SDK (compile and target SDK come from the Flutter defaults), JDK 17 (required by Gradle) and the Android Gradle plugin configured by Flutter. Run `flutter doctor` and resolve any missing Android toolchain items before building.
- **Android device** — a phone with USB debugging enabled (or ADB over WiFi) so `flutter run` can install and launch the app.

## Flutter dependencies

Dependencies are declared in [pubspec.yaml](../pubspec.yaml) and installed with `flutter pub get`:

- `record` to capture the microphone.
- `flutter_foreground_task` for the foreground service with notification.
- `material_ui` for the UI widgets.
- `google_fonts` for the design typography (Space Grotesk for titles, Barlow Condensed for the timer and Manrope for secondary text and controls).
- `flutter_animate` for declarative animations.
- `phosphor_flutter` and `lucide_icons_flutter` for the icons.
- `flutter_svg` for vector illustrations.
- `siri_wave` for the audio wave visualizer.
- `lottie` for the WiFi discovery animation.

## Running the project

With the Flutter SDK and Android toolchain installed, connect the phone over USB with USB debugging enabled (or over wireless ADB) and check that Flutter detects it. From the project root:

```bash
cd mobile_emisor
flutter pub get
flutter devices          # lists the connected devices and their IDs
flutter run -d <device-id>
```

`<device-id>` is the identifier shown by `flutter devices` (the phone's serial number or something like `192.168.1.50:5555` if you use ADB over WiFi).

## Packaging (APK)

The APK is published in [Releases](https://github.com/Raghart/cellphone-speaker/releases). To generate a release APK yourself on a machine with the Flutter SDK and Android toolchain:

```bash
cd mobile_emisor
flutter build apk --release
```

The result is placed at `build/app/outputs/flutter-apk/app-release.apk`.