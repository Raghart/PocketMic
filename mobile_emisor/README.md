# Mobile Sender

The Android app is developed in Flutter/Dart inside [`mobile_emisor/`](mobile_emisor/), to have a cross-platform base and a declarative UI.

The link metrics (latency, loss percentage and quality) are calculated from the round trip of the ping heartbeat and shown in small boxes inside the panel while streaming. Latency is a one-way estimate (RTT/2) and loss is the percentage of unanswered pings, not of audio packets (audio has no sequence number).

## Features

The capture and transmission logic is wired to a simple interface with this flow:

- **Availability check:** when the search button is pressed, the sender sends a ping signal probe over UDP broadcast to the fixed port `5005` and uses the receptor source IP to reply as the audio destination.
- **Audio capture:** the [`record`](https://pub.dev/packages/record) package is used to handle the microphone permission and allows streaming PCM capture.
- **Drop detection and reconnection:** while streaming, the sender repeats ping signals every second over the same audio socket. If 3 s pass without a response (for example, when the WiFi drops), it stops sending, switches to the *Reconnecting* state and periodically retries discovery until it recovers the receiver, with no user intervention.
- **Foreground service** with a notification, to keep capturing with the screen off. It starts when streaming begins and shows a permanent notice with the streaming time (`Streaming to local receiver (0:32)`), synchronized with the on-screen timer; the service stops when sending stops, the connection is closed or an error occurs.

## Dependencies

- [`record`](https://pub.dev/packages/record) (`^7.2.0`) to capture the microphone.
- [`flutter_foreground_task`](https://pub.dev/packages/flutter_foreground_task) (`^11.0.3`) for the foreground service with notification.
- [`google_fonts`](https://pub.dev/packages/google_fonts) (`^9.0.0`) for the design typography (Space Grotesk for titles, Barlow Condensed for the timer and Manrope for secondary text and controls).
- [`flutter_animate`](https://pub.dev/packages/flutter_animate) (`^4.5.2`) for declarative animations.
- [`phosphor_flutter`](https://pub.dev/packages/phosphor_flutter) (`^2.1.0`) for the icons.
- [`flutter_svg`](https://pub.dev/packages/flutter_svg) (`^2.5.1`) for vector illustrations.

## Required permissions

- `android.permission.RECORD_AUDIO`.
- `android.permission.INTERNET`.
- `android.permission.FOREGROUND_SERVICE`.
- `android.permission.FOREGROUND_SERVICE_MICROPHONE`.
- `android.permission.POST_NOTIFICATIONS`.

All permissions are declared in `android/app/src/main/AndroidManifest.xml`, together with the plugin's `<service>` with `foregroundServiceType="microphone"`.

## Quick start (user)

- It runs on an Android phone.
- Requires the Flutter SDK installed in the development environment.
- Running during development:

```bash
cd mobile_emisor
flutter run
```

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
