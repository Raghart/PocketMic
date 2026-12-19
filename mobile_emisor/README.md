# Sender in Flutter (Android)

The [`mobile_emisor/`](mobile_emisor/) folder contains the sender. The capture and transmission logic is wired to a simple interface with this flow:

1. The user taps the circular search button (magnifying glass only). The app sends the `CSPKPING` probe over UDP broadcast to port `5005` and waits for `CSPKPONG` for 5 s, repeating the probe every second. If it does not find a receiver, the card shows a red notice saying no receiver was found and returns to the initial state.
2. If a receiver responds, its IP is stored and the streaming panel appears; the bottom button becomes the circular **record** button.
3. One tap starts sending audio over UDP to that receiver; another tap stops it.
4. If the receiver stops responding to the periodic probe, the sender switches to *Reconnecting* and automatically looks for the receiver again. Once found, it resumes sending without the user doing anything.
5. While connected (or reconnecting), a small red **Close connection** button appears at the bottom, to the left of the record button. Pressing it cancels reconnection, stops streaming and returns to the initial state.
6. While streaming, a foreground service keeps capture active with the screen off. The permanent notification shows `Streaming to local receiver (0:32)` with the same streaming time as the screen, with no extra buttons. During a reconnection the text changes to *Connection lost. Reconnecting…*.

The link metrics (latency, loss percentage and quality) are calculated from the round trip of the `CSPKPING`/`CSPKPONG` heartbeat and shown in small boxes inside the panel while streaming. Latency is a one-way estimate (RTT/2) and loss is the percentage of unanswered pings, not of audio packets (audio has no sequence number).

## How to run the Mobile App

- It runs on an Android phone.
- Requires the Flutter SDK installed in the development environment.
- Running during development:

```bash
cd mobile_emisor
flutter run
```

## ADDITIONAL INFO FOR THE README

- **Sender in Flutter.** The Android app is developed in Flutter/Dart inside [`mobile_emisor/`](mobile_emisor/), to have a cross-platform base and a declarative UI.
- **Availability check:** when the search button (a blue magnifying glass) is pressed, the sender sends the `CSPKPING` probe over UDP broadcast to the fixed port `5005` and uses the source IP of the `CSPKPONG` reply as the audio destination.
- **Audio capture:** the [`record`](https://pub.dev/packages/record) package is used (`record 7.2.0`), which supports Android, handles the microphone permission and allows streaming PCM capture.
- **Drop detection and reconnection:** while streaming, the sender repeats `CSPKPING` every second over the same audio socket. If 3 s pass without `CSPKPONG` (for example, when the WiFi drops), it stops sending, switches to the *Reconnecting* state and periodically retries discovery until it recovers the receiver, with no user intervention.
- **Foreground service** with a notification, to keep capturing with the screen off. It starts when streaming begins and shows a permanent notice with the streaming time (`Streaming to local receiver (0:32)`), synchronized with the on-screen timer; the service stops when sending stops, the connection is closed or an error occurs.

## Project structure files

The logic lives in [`mobile_emisor/lib/`](mobile_emisor/lib/):

- `audio_protocol.dart`: audio format, fixed port and probe packets (`CSPKPING` / `CSPKPONG`).
- `pcm_packetizer.dart`: groups the microphone chunks into 1920-byte packets.
- `audio_level.dart`: computes the RMS level in dBFS and smooths it; that current level feeds the Siri-style wave of the sender's audio visualizer.
- `link_metrics.dart`: accumulates the heartbeat pings and computes link latency, loss and quality.
- `audio_error.dart`: internal error categories (permission, microphone, network, capture) and the technical detail reserved for diagnostics.
- `udp_audio_sender.dart`: `discoverReceiver()` to find the receiver over broadcast, and `AudioUdpSender` to open the socket, capture, send and check the connection with a periodic probe.
- `background/foreground_task_service.dart`: starts, updates and stops the foreground service and its notification.
- `background/streaming_task_handler.dart`: minimal service `TaskHandler`; keeps the plugin isolate alive with no extra logic.
- `ui/emisor_page.dart`: screen composition; delegates the logic to `ui/emisor_controller.dart` and the widgets to `ui/widgets/`.
- `ui/emisor_error.dart`: translates internal errors into safe English messages for the status card and the app notices.
- `ui/streaming_time.dart`: formats the accumulated streaming time and the notification message.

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

## Credits

The look of the sender was built on free, open-source material:

- [Google Fonts](https://fonts.google.com/): Space Grotesk, Barlow Condensed and Manrope.
- [Phosphor Icons](https://phosphoricons.com/) and [Lucide](https://lucide.dev/) for the iconography.
- The *WiFi Connecting* Lottie animation in [`assets/animations/`](assets/animations/).
- [`siri_wave`](https://pub.dev/packages/siri_wave) for the audio wave, [`flutter_animate`](https://pub.dev/packages/flutter_animate) for the transitions and [`flutter_svg`](https://pub.dev/packages/flutter_svg) for the vectors.
