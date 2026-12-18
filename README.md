# Cellphone Speaker

Use an Android phone as a wireless microphone over the local WiFi network. The phone captures the audio and sends it to the PC, which plays it back.

## How does it work?

1. The user taps the search button in the mobile app, and it starts looking for a receiver over UDP broadcast.
2. The receiver responds and the sender stores its IP.
3. The sender captures microphone audio, packetizes it and sends it over UDP.
4. The receiver gets the packets and plays the audio.

## Stack

The project is made up of two applications:

| Component | Platform | Role |
| --- | --- | --- |
| **Sender** | Android (Flutter/Dart) | Captures the microphone and sends the audio over a local network |
| **Receiver** | PC (Python 3.12 / Windows) | Receives the audio and plays it back |

### Main dependencies

| Component | Stack | Docs |
| --- | --- | --- |
| **Sender** | record, flutter_foreground_task, material_ui, google_fonts, flutter_animate, phosphor_flutter, lucide_icons_flutter, flutter_svg, siri_wave, lottie, flutter_native_splash, flutter_lints | [mobile_emisor/README.md](mobile_emisor/README.md) |
| **Receiver** | sounddevice, PyInstaller | [receptor/README.md](receptor/README.md) |

UDP networking uses only the standard library (`dart:io` with `RawDatagramSocket` on the sender and `socket` on the receiver), and the receiver's TTS uses SAPI via PowerShell.

### Why these dependencies?

- **Audio capture (`record` + a custom `PcmPacketizer`):** `record` provides PCM streaming on Android and handles the microphone permission; packing into 1920-byte blocks is done by hand because the plugin does not guarantee fixed sizes.
- **Receiver audio (`sounddevice` + PortAudio):** it exposes the system devices (needed for `CABLE Input`) and allows streaming playback with a low-level callback, without delays; it is the only runtime dependency.
- **Foreground service (`flutter_foreground_task`):** it keeps capture alive with the screen off and shows the permanent notification Android requires for an active microphone.
- **Typography and animations (`google_fonts`, `flutter_animate`, `lottie`, `siri_wave`):** `google_fonts` applies the three families from the design without bundling fonts; `flutter_animate` handles declarative transitions; `lottie` plays the WiFi animation and `siri_wave` draws the wave that reacts to the audio level.
- **Development and packaging (`flutter_lints`, `flutter_native_splash`, `PyInstaller`):** `flutter_lints` fixes the analysis rules; `flutter_native_splash` generates the native splash from a single image; `PyInstaller` turns the receiver into a single console-less `.exe`, including the PortAudio DLL.

## Running the project locally

### How to run the Mobile App

- Requires the Flutter SDK installed in the development environment.
- Connect the phone over USB with USB debugging enabled (or over wireless ADB) and check that Flutter detects it:

```bash
cd mobile_emisor
flutter pub get
flutter devices          # lists the connected devices and their IDs
flutter run -d <device-id>
```

`<device-id>` is the identifier shown by `flutter devices` (the phone's serial number or something like `192.168.1.50:5555` if you use ADB over WiFi). If only one device is connected, `flutter run` without `-d` is enough.

### How to run the receiver

It only works on Windows, because it plays audio into **VB-CABLE** and uses the system's audio devices. To test it locally:

- Have **Python 3.12** and **VB-CABLE** installed (the `CABLE Input` output must exist).
- Install the receiver's dependency:

```bash
py -3.12 -m pip install -r receptor/requirements.txt
```

- Start the receiver and leave the console open while streaming:

```bash
py.exe -3.12 receptor/receptor.py
```

The receiver keeps listening on port **5005** and will print to the console when the sender connects and audio starts arriving. If VB-CABLE is not installed or cannot be used, it exits with an explicit error. To listen to the test, select `CABLE Output` as the input in the application where you want to receive the microphone.

## Design decisions

- **Transport protocol: UDP.** It prioritizes low latency over reliability; losing the occasional packet is tolerated rather than introducing delays. It is implemented with `dart:io`'s `RawDatagramSocket` (no extra dependencies), repacketizing the PCM into fixed-size packets.

- **Always plays to VB-CABLE** (`CABLE Input`), because the goal of the project is to route the audio into another application as a virtual microphone. If VB-CABLE is not installed, disabled or cannot play audio, the receiver fails with an explicit error instead of using another output.

- **Network:** designed for local WiFi; sender and receiver must be on the same network.

- **Audio format:** signed 16-bit PCM, mono, 48 kHz, headerless. Each UDP datagram carries 20 ms of audio (1920 bytes). The receiver and the sender must respect this format.

- **Security: the audio travels unencrypted over UDP.** This is a deliberate decision, not an oversight. The goal is a trusted home network and the flow must remain *open the app and press a button*.
  - **Scope:** designed for trusted local networks; discovery and audio stay within the same WiFi.
  - **Trade-off:** encrypting the UDP transport adds pairing (for example, generating and scanning a QR code from the terminal), key management and more room for error. For a local test, that usability cost weighs more than the risk of someone listening to the audio within the network itself.
  - **Recommendation:** on untrusted networks (public, shared or with strangers), use a mesh VPN such as WireGuard or Tailscale instead of carrying the audio in the clear.

## Repository Layout

```text
cellphone-speaker/
├── mobile_emisor/        # Android sender: Flutter/Dart + Android project (Kotlin/Gradle)
├── receptor/             # Windows receiver: Python 3.12 (packaged with PyInstaller)
├── README.md             # General documentation and protocol contract
├── AGENTS.md             # Guide for agents/contributors
└── LICENSE               # Project license
```

[← Sender README](mobile_emisor/README.md) · [Receiver README →](receptor/README.md)
