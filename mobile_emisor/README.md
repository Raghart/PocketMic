# Mobile Sender

The sender is the phone half of Cellphone Speaker. It is an Android application written in Flutter/Dart that finds the Windows receiver on the local WiFi network by broadcasting a UDP probe, captures the phone's microphone, splits the audio into 20 ms PCM packets and sends them over UDP to the receiver's IP on port `5005`. While streaming it keeps a foreground notification active so the microphone continues to work with the screen off, and it reconnects on its own if the receiver stops answering.

While streaming, the sender also shows link metrics like latency, loss percentage and quality, that are calculated from the round trip of the ping heartbeat and shown in small boxes inside the panel while streaming. Latency is a one-way estimate (RTT/2) and loss is the percentage of unanswered pings, not of audio packets.

## Features

The capture and transmission logic is wired to a simple interface with this flow:

- **Availability check:** when the search button is pressed, the sender sends a ping signal probe over UDP broadcast to the fixed port `5005` and uses the receptor source IP to reply as the audio destination.
- **Audio capture:** the [`record`](https://pub.dev/packages/record) package is used to handle the microphone permission and allows streaming PCM capture.
- **Drop detection and reconnection:** while streaming, the sender repeats ping signals every second over the same audio socket. If 3 s pass without a response (for example, when the WiFi drops), it stops sending, switches to the *Reconnecting* state and periodically retries discovery until it recovers the receiver, with no user intervention.
- **Foreground service** with a notification, to keep capturing with the screen off. It starts when streaming begins and shows a permanent notice with the streaming time (`Streaming to local receiver (0:32)`), synchronized with the on-screen timer; the service stops when sending stops, the connection is closed or an error occurs.

## Requirements

### System requirements

- **Android phone** with a microphone, running Android 7.0 (API 24) or newer.
- **Local network with the PC** — the phone and the receiver must be on the same WiFi network. The app broadcasts the probe on UDP port `5005` and sends the audio to the receiver; on guest, public or isolated networks discovery may be blocked.
- **Receiver running** — the Windows receiver ([`receptor/README.md`](../receptor/README.md)) must be running on the same network. Without a reply the sender does not connect.
- **Runtime permissions** — microphone (required to stream) and notifications on Android 13+ (only for the foreground streaming notification). If notifications are denied, streaming still works.

### Development requirements

- **Flutter SDK** — 3.50.2 stable (Dart 3.14.2) or a compatible newer version; the project requires Dart `^3.14.2` and Flutter `>=3.47.0`.
- **Android toolchain** — Android SDK (compile and target SDK come from the Flutter defaults), JDK 17 (required by Gradle) and the Android Gradle plugin configured by Flutter. Run `flutter doctor` and resolve any missing Android toolchain items before building.
- **Android device** — a phone with USB debugging enabled (or ADB over WiFi) so `flutter run` can install and launch the app.

### Flutter dependencies

Dependencies are declared in [pubspec.yaml](pubspec.yaml) and installed with `flutter pub get`:

- [`record`](https://pub.dev/packages/record) (`^7.2.0`) to capture the microphone.
- [`flutter_foreground_task`](https://pub.dev/packages/flutter_foreground_task) (`^11.0.3`) for the foreground service with notification.
- `material_ui` (`^1.1.0`) for the UI widgets.
- [`google_fonts`](https://pub.dev/packages/google_fonts) (`^9.0.0`) for the design typography (Space Grotesk for titles, Barlow Condensed for the timer and Manrope for secondary text and controls).
- [`flutter_animate`](https://pub.dev/packages/flutter_animate) (`^4.5.2`) for declarative animations.
- [`phosphor_flutter`](https://pub.dev/packages/phosphor_flutter) (`^2.1.0`) and [`lucide_icons_flutter`](https://pub.dev/packages/lucide_icons_flutter) (`^4.0.5`) for the icons.
- [`flutter_svg`](https://pub.dev/packages/flutter_svg) (`^2.5.1`) for vector illustrations.
- [`siri_wave`](https://pub.dev/packages/siri_wave) (`^2.3.1`) for the audio wave visualizer.
- [`lottie`](https://pub.dev/packages/lottie) (`^3.8.2`) for the WiFi discovery animation.
- Dev only: [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) (`^2.4.8`) for the native splash screen and [`flutter_lints`](https://pub.dev/packages/flutter_lints) (`^6.0.0`) for the lint rules.

## Required permissions

- `android.permission.RECORD_AUDIO`.
- `android.permission.INTERNET`.
- `android.permission.FOREGROUND_SERVICE`.
- `android.permission.FOREGROUND_SERVICE_MICROPHONE`.
- `android.permission.POST_NOTIFICATIONS`.

All permissions are declared in `android/app/src/main/AndroidManifest.xml`, together with the plugin's `<service>` with `foregroundServiceType="microphone"`.

## Quick start (user)

The Android APK is not generated or published yet. Once it is available it will be downloadable from [Releases](https://github.com/Raghart/cellphone-speaker/releases); installing it on the phone will not require the Flutter SDK.

Before using the sender, start the Windows receiver on the same WiFi network (see [`receptor/README.md`](../receptor/README.md)).

1. **Install the app:** Download the APK on the phone and open it. You may have to allow *Install unknown apps* for the browser or file manager you use.
2. **Open the app:** Grant the microphone permission when asked (required). On Android 13+ you may also allow notifications so the streaming foreground notification is visible.
3. Tap **Find a receiver**. The app broadcasts a probe on UDP port `5005` and waits for the receiver's reply. If it is found, the screen switches to the streaming panel.
4. **Record:** Tap the microphone button to start sending audio.
5. **Stop:** Tap the stop button to stop sending, or **Close connection** to forget the receiver.

If the receiver is not found, check that it is running, that both devices are on the same WiFi network and that Windows Firewall allows UDP port `5005` on private networks.

## Running in development

With the Flutter SDK and Android toolchain from [Requirements](#requirements) installed, connect the phone over USB with USB debugging enabled (or over wireless ADB) and check that Flutter detects it:

```bash
cd mobile_emisor
flutter pub get
flutter devices          # lists the connected devices and their IDs
flutter run -d <device-id>
```

`<device-id>` is the identifier shown by `flutter devices` (the phone's serial number or something like `192.168.1.50:5555` if you use ADB over WiFi). 

## Packaging (APK)

The APK is not built or committed in the repository yet. To generate a release APK on a machine with the Flutter SDK and Android toolchain:

```bash
cd mobile_emisor
flutter build apk --release
```

The result is placed at `build/app/outputs/flutter-apk/app-release.apk`.

## Project structure

```text
mobile_emisor/
├── lib/                  # Dart source of the app
├── android/              # Native Android project: manifest, permissions, Gradle and resources
├── assets/               # Bundled resources: WiFi Lottie animation, logo and splash images
├── design_samples/       # Figma mockup reference images (not bundled in the app)
├── test/                 # Dart unit tests (packetizer, level, metrics, time and error mapping)
├── pubspec.yaml          # Dependencies, assets and native splash configuration
├── analysis_options.yaml # flutter_lints rules
└── AGENTS.md             # Guide for agents/contributors working on the sender
```

Generated folders such as `build/` and `.dart_tool/` are not edited by hand.

## Credits

The look of the sender was built on free, open-source material:

- [Google Fonts](https://fonts.google.com/): Space Grotesk, Barlow Condensed and Manrope.
- [Phosphor Icons](https://phosphoricons.com/) and [Lucide](https://lucide.dev/) for the iconography.
- The *WiFi Connecting* Lottie animation in [`assets/animations/`](assets/animations/).
- [`siri_wave`](https://pub.dev/packages/siri_wave) for the audio wave, [`flutter_animate`](https://pub.dev/packages/flutter_animate) for the transitions and [`flutter_svg`](https://pub.dev/packages/flutter_svg) for the vectors.
